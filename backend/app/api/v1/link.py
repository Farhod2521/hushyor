"""Bitta ilova, kod orqali ulash.

Har bir foydalanuvchi telefonida o'z ulanish kodi turadi: 6 belgi, katta harf
va raqamlar, har soatda yangilanadi. Ota-ona farzand telefonidagi kodni
kiritadi, shu telefon farzand qurilmasi sifatida ulanadi va ma'lumot
yubora boshlaydi.
"""

import json
import re
import secrets
from datetime import UTC, datetime, timedelta
from typing import Annotated, Any

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession
from uuid_utils import uuid7

from app.api.deps import CurrentUser
from app.api.v1.children import (
    AVATARS,
    BIRTH_YEAR_MAX,
    BIRTH_YEAR_MIN,
    ChildOut,
    _child_out,
)
from app.core.entitlements import EntitlementError, ensure_children_quota
from app.core.security import hash_token
from app.db.redis import get_redis
from app.db.session import get_session
from app.models.child import Child
from app.models.device import Device
from app.models.user import User

router = APIRouter(tags=["link"])

SESSION = Annotated[AsyncSession, Depends(get_session)]

# O/0 va I/1 bir-biriga o'xshaydi, shuning uchun ular yo'q.
ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
CODE_LEN = 6
CODE_TTL = 3600
TOKEN_TTL = 3600
TRY_LIMIT = 10
TRY_WINDOW = 600
CODE_RE = re.compile(rf"^[{ALPHABET}]{{{CODE_LEN}}}$")


def _code_key(code: str) -> str:
    return f"link:code:{code}"


def _user_key(user_id: str) -> str:
    return f"link:user:{user_id}"


def _token_key(user_id: str) -> str:
    return f"link:token:{user_id}"


def normalize_code(raw: str) -> str:
    """Bo'sh joy va chiziqchalar olib tashlanadi, katta harfga o'tkaziladi."""
    return re.sub(r"[\s\-]", "", raw).upper()


class DeviceInfo(BaseModel):
    manufacturer: str | None = Field(default=None, max_length=64)
    model: str | None = Field(default=None, max_length=64)
    os_version: int | None = None
    app_version: str | None = Field(default=None, max_length=32)


class LinkCodeOut(BaseModel):
    code: str
    expires_at: str


class LinkStatusOut(BaseModel):
    linked: bool
    device_id: str | None = None
    device_token: str | None = None
    child_name: str | None = None
    parent_name: str | None = None


@router.post("/me/link-code", response_model=LinkCodeOut)
async def my_link_code(body: DeviceInfo, user: CurrentUser) -> LinkCodeOut:
    """Joriy kod: bor bo'lsa o'shani, muddati o'tgan bo'lsa yangisini beradi."""
    redis = get_redis()
    info = body.model_dump()
    current = await redis.get(_user_key(user.id))
    if current:
        ttl = await redis.ttl(_code_key(current))
        if ttl > 5:
            payload = json.dumps({"user_id": user.id, **info})
            await redis.set(_code_key(current), payload, keepttl=True)
            return LinkCodeOut(
                code=current,
                expires_at=(datetime.now(UTC) + timedelta(seconds=ttl)).isoformat(),
            )
    payload = json.dumps({"user_id": user.id, **info})
    while True:
        code = "".join(secrets.choice(ALPHABET) for _ in range(CODE_LEN))
        if await redis.set(_code_key(code), payload, ex=CODE_TTL, nx=True):
            break
    await redis.set(_user_key(user.id), code, ex=CODE_TTL)
    return LinkCodeOut(
        code=code,
        expires_at=(datetime.now(UTC) + timedelta(seconds=CODE_TTL)).isoformat(),
    )


@router.get("/me/link-status", response_model=LinkStatusOut)
async def my_link_status(user: CurrentUser) -> LinkStatusOut:
    """Telefon kodni ko'rsatib turganda so'raydi: ota-ona ulab bo'ldimi."""
    raw = await get_redis().get(_token_key(user.id))
    if not raw:
        return LinkStatusOut(linked=False)
    data: dict[str, Any] = json.loads(raw)
    return LinkStatusOut(linked=True, **data)


@router.post("/me/link-status/ack", status_code=204)
async def ack_link(user: CurrentUser) -> None:
    """Telefon tokenni saqlab oldi: Redis'dagi nusxa o'chiriladi."""
    await get_redis().delete(_token_key(user.id))


class LinkIn(BaseModel):
    code: str = Field(min_length=CODE_LEN, max_length=16)
    child_id: str | None = None
    name: str | None = Field(default=None, min_length=1, max_length=64)
    birth_year: int | None = Field(default=None, ge=BIRTH_YEAR_MIN, le=BIRTH_YEAR_MAX)
    avatar: str | None = Field(default=None, max_length=16)


def _bad_code() -> HTTPException:
    return HTTPException(status_code=404, detail={
        "code": "CODE_INVALID", "message": "Kod noto'g'ri yoki muddati o'tgan",
    })


@router.post("/children/link", response_model=ChildOut)
async def link_child(body: LinkIn, user: CurrentUser, session: SESSION) -> ChildOut:
    """Ota-ona farzand telefonidagi kodni kiritadi."""
    redis = get_redis()
    tries_key = f"link:tries:{user.id}"
    tries = await redis.incr(tries_key)
    if tries == 1:
        await redis.expire(tries_key, TRY_WINDOW)
    if tries > TRY_LIMIT:
        raise HTTPException(status_code=429, detail={
            "code": "RATE_LIMITED", "message": "Ko'p urinish, 10 daqiqadan keyin qayta urining",
        })

    code = normalize_code(body.code)
    if not CODE_RE.match(code):
        raise _bad_code()
    raw = await redis.get(_code_key(code))
    if not raw:
        raise _bad_code()
    target: dict[str, Any] = json.loads(raw)
    if target["user_id"] == user.id:
        raise HTTPException(status_code=422, detail={
            "code": "OWN_CODE",
            "message": "Bu sizning kodingiz. Farzand telefonidagi kodni kiriting",
        })
    if body.avatar is not None and body.avatar not in AVATARS:
        raise HTTPException(status_code=422, detail={
            "code": "BAD_AVATAR", "message": f"Avatar {sorted(AVATARS)} dan biri bo'lsin",
        })

    if body.child_id:
        child = await session.get(Child, body.child_id)
        if child is None or child.parent_id != user.id or child.deleted_at is not None:
            raise HTTPException(status_code=404, detail={
                "code": "CHILD_NOT_FOUND", "message": "Farzand topilmadi",
            })
    else:
        count = await session.scalar(
            select(func.count())
            .select_from(Child)
            .where(Child.parent_id == user.id, Child.deleted_at.is_(None))
        )
        try:
            await ensure_children_quota(user.plan, int(count or 0))
        except EntitlementError as e:
            raise HTTPException(status_code=403, detail={
                "code": e.code, "message": e.message,
            }) from e
        owner = await session.get(User, target["user_id"])
        # Ism kiritilmasa, telefon egasining Telegram'dagi ism-familiyasi olinadi.
        owner_name = " ".join(
            p for p in ((owner.first_name, owner.last_name) if owner else ()) if p
        )
        name = body.name or owner_name or "Farzand"
        child = Child(
            id=str(uuid7()),
            parent_id=user.id,
            name=name.strip()[:64],
            birth_year=body.birth_year or BIRTH_YEAR_MAX - 8,
            avatar=body.avatar or "boy_1",
        )
        session.add(child)

    # Kod bir martalik: boshqa ota-ona ham kiritib qo'ymasin.
    if not await redis.delete(_code_key(code)):
        raise _bad_code()
    await redis.delete(_user_key(target["user_id"]))

    now = datetime.now(UTC)
    device_token = secrets.token_urlsafe(32)
    device = Device(
        id=str(uuid7()),
        child_id=child.id,
        token_hash=hash_token(device_token),
        manufacturer=target.get("manufacturer"),
        model=target.get("model"),
        os_version=target.get("os_version"),
        app_version=target.get("app_version"),
        last_seen_at=now,
    )
    session.add(device)
    child.policy_version = (child.policy_version or 1) + 1
    await session.commit()
    await session.refresh(child)

    await redis.set(
        _token_key(target["user_id"]),
        json.dumps({
            "device_id": device.id,
            "device_token": device_token,
            "child_name": child.name,
            "parent_name": user.first_name,
        }),
        ex=TOKEN_TTL,
    )
    await redis.delete(tries_key)
    return _child_out(child, 1, now)

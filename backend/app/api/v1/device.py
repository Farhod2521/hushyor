"""Device API — farzand qurilmaga token bilan (HUSHYOR.md §8.5, §8.6)."""

from datetime import UTC, datetime, timedelta
from typing import Annotated, Any

import secrets

from fastapi import APIRouter, Depends, HTTPException, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from uuid_utils import uuid7

from app.core.security import hash_token
from app.db.redis import get_redis
from app.db.session import get_session
from app.models.child import Child
from app.models.device import Device
from app.services.pairing_store import PairingStore

router = APIRouter(tags=["device"])

bearer = HTTPBearer(auto_error=False)
SESSION = Annotated[AsyncSession, Depends(get_session)]


async def current_device(
    creds: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer)],
    session: SESSION,
) -> Device:
    """Device Bearer tokeni → Device (§6.5)."""
    if creds is None:
        raise HTTPException(status_code=401, detail={
            "code": "UNAUTHORIZED", "message": "Token yo'q",
        })
    device = await session.scalar(
        select(Device).where(
            Device.token_hash == hash_token(creds.credentials),
            Device.status == "active",
        )
    )
    if device is None:
        raise HTTPException(status_code=401, detail={
            "code": "TOKEN_INVALID", "message": "Qurilma tokeni yaroqsiz",
        })
    return device


CurrentDevice = Annotated[Device, Depends(current_device)]


class PairRequest(BaseModel):
    code: str = Field(min_length=6, max_length=6, pattern="^[0-9]+$")
    manufacturer: str | None = Field(default=None, max_length=64)
    model: str | None = Field(default=None, max_length=64)
    os_version: int | None = None
    app_version: str | None = Field(default=None, max_length=32)


class PairResponse(BaseModel):
    device_id: str
    device_token: str
    child: dict[str, str]


@router.post("/devices/pair", response_model=PairResponse)
async def pair(
    body: PairRequest,
    request: Request,
    session: SESSION,
) -> PairResponse:
    """Tokensiz: kodni tekshiradi, qurilmani ro'yxatga oladi (§10)."""
    client_ip = request.client.host if request.client else "unknown"
    redis = get_redis()
    store = PairingStore(redis)

    if not await store.ip_allowed(client_ip):
        raise HTTPException(status_code=429, detail={
            "code": "RATE_LIMITED", "message": "Ko'p urinish, biroz kutib turing",
        })

    child_id = await store.consume(body.code)
    if child_id is None:
        await store.register_failed_attempt(body.code)
        raise HTTPException(status_code=404, detail={
            "code": "CODE_INVALID", "message": "Kod noto'g'ri yoki muddati o'tgan",
        })

    child = await session.get(Child, child_id)
    if child is None or child.deleted_at is not None:
        raise HTTPException(status_code=404, detail={
            "code": "CODE_INVALID", "message": "Kod noto'g'ri yoki muddati o'tgan",
        })

    device_token = secrets.token_urlsafe(32)
    device = Device(
        id=str(uuid7()),
        child_id=child.id,
        token_hash=hash_token(device_token),
        manufacturer=body.manufacturer,
        model=body.model,
        os_version=body.os_version,
        app_version=body.app_version,
        last_seen_at=datetime.now(UTC),
    )
    session.add(device)
    child.policy_version += 1
    await session.commit()

    return PairResponse(
        device_id=device.id,
        device_token=device_token,
        child={"id": child.id, "name": child.name},
    )

"""Auth API routeri — Telegram login oqimi (§8.1, §9)."""

from datetime import UTC, datetime, timedelta
from typing import Any

from fastapi import APIRouter
from pydantic import BaseModel, Field
from sqlalchemy import select, update
from uuid_utils import uuid7

from app.core.config import settings
from app.core.errors import AppError
from app.core.security import (
    create_access_token,
    generate_refresh_token,
    hash_token,
)
from app.db.redis import get_redis
from app.db.session import session_factory
from app.models.refresh_token import RefreshToken
from app.models.user import User
from app.services.login_store import LoginStore

router = APIRouter(prefix="/auth", tags=["auth"])


class TelegramStartRequest(BaseModel):
    client_nonce: str = Field(min_length=16, max_length=128)


class TelegramStartResponse(BaseModel):
    login_token: str
    bot_url: str
    expires_in: int


class TelegramStatusRequest(BaseModel):
    login_token: str = Field(min_length=16, max_length=64)
    client_nonce: str = Field(min_length=16, max_length=128)


class UserResponse(BaseModel):
    id: str
    telegram_id: int
    first_name: str | None
    language: str
    plan: str


class AuthTokensResponse(BaseModel):
    access_token: str
    refresh_token: str
    user: UserResponse


class StatusPendingResponse(BaseModel):
    status: str = "pending"


class StatusConfirmedResponse(BaseModel):
    status: str = "confirmed"
    access_token: str
    refresh_token: str
    user: UserResponse


@router.post("/telegram/start", response_model=TelegramStartResponse)
async def telegram_start(body: TelegramStartRequest) -> TelegramStartResponse:
    store = LoginStore(get_redis())
    login_token = await store.create_pending(body.client_nonce)
    bot_url = (
        f"https://t.me/{settings.telegram_bot_username}"
        f"?start=login_{login_token}"
    )
    return TelegramStartResponse(
        login_token=login_token, bot_url=bot_url, expires_in=300
    )


@router.post(
    "/telegram/status",
    response_model=StatusPendingResponse | StatusConfirmedResponse,
)
async def telegram_status(body: TelegramStatusRequest) -> dict[str, Any]:
    store = LoginStore(get_redis())
    data = await store.get_status(body.login_token, body.client_nonce)
    if data is None:
        raise AppError("LOGIN_TOKEN_INVALID", 404, "Login token topilmadi")
    if data["status"] != "confirmed":
        return {"status": "pending"}

    user_id = str(data["user_id"])
    # Token bir martalik: o'chiriladi (§9 oqimi).
    await store.delete(body.login_token)

    access = create_access_token(user_id)
    refresh = generate_refresh_token()
    async with session_factory() as session:
        user = await session.get(User, user_id)
        if user is None:
            raise AppError("USER_NOT_FOUND", 404, "Foydalanuvchi topilmadi")
        session.add(
            RefreshToken(
                id=str(uuid7()),
                user_id=user_id,
                token_hash=hash_token(refresh),
                expires_at=datetime.now(UTC)
                + timedelta(days=settings.jwt_refresh_ttl_days),
            )
        )
        await session.commit()

    return {
        "status": "confirmed",
        "access_token": access,
        "refresh_token": refresh,
        "user": {
            "id": user.id,
            "telegram_id": user.telegram_id,
            "first_name": user.first_name,
            "language": user.language,
            "plan": user.plan,
        },
    }


class RefreshRequest(BaseModel):
    refresh_token: str = Field(min_length=16, max_length=256)


def _user_dict(user: User) -> dict[str, Any]:
    return {
        "id": user.id,
        "telegram_id": user.telegram_id,
        "first_name": user.first_name,
        "language": user.language,
        "plan": user.plan,
    }


@router.post("/refresh", response_model=AuthTokensResponse)
async def refresh_tokens(body: RefreshRequest) -> dict[str, Any]:
    """Refresh token rotatsiyasi (§8.1): eski token bekor qilinadi, yangi juftlik beriladi.

    Har bir yangilanishda muddat qaytadan JWT_REFRESH_TTL_DAYS ga uzayadi —
    ilova ishlatilib turilsa, qayta login so'ralmaydi.
    """
    now = datetime.now(UTC)
    async with session_factory() as session:
        result = await session.execute(
            select(RefreshToken)
            .where(RefreshToken.token_hash == hash_token(body.refresh_token))
            .with_for_update()
        )
        old = result.scalar_one_or_none()
        if old is None or old.revoked_at is not None or old.expires_at <= now:
            raise AppError("REFRESH_TOKEN_INVALID", 401, "Sessiya tugagan")

        user = await session.get(User, old.user_id)
        if user is None or user.deleted_at is not None:
            raise AppError("REFRESH_TOKEN_INVALID", 401, "Sessiya tugagan")

        old.revoked_at = now
        refresh = generate_refresh_token()
        session.add(
            RefreshToken(
                id=str(uuid7()),
                user_id=user.id,
                token_hash=hash_token(refresh),
                user_agent=old.user_agent,
                expires_at=now + timedelta(days=settings.jwt_refresh_ttl_days),
            )
        )
        await session.commit()

    return {
        "access_token": create_access_token(user.id),
        "refresh_token": refresh,
        "user": _user_dict(user),
    }


@router.post("/logout", status_code=204)
async def logout(body: RefreshRequest) -> None:
    """Refresh tokenni bekor qiladi (§8.1)."""
    async with session_factory() as session:
        await session.execute(
            update(RefreshToken)
            .where(
                RefreshToken.token_hash == hash_token(body.refresh_token),
                RefreshToken.revoked_at.is_(None),
            )
            .values(revoked_at=datetime.now(UTC))
        )
        await session.commit()

"""Joriy foydalanuvchi profili API (ota-ona, HUSHYOR.md §8.2)."""

from datetime import UTC, datetime

from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import CurrentUser
from app.db.session import get_session

router = APIRouter(tags=["profile"])


class MeOut(BaseModel):
    id: str
    telegram_id: int
    first_name: str | None
    language: str
    plan: str


class MePatch(BaseModel):
    first_name: str | None = Field(default=None, min_length=1, max_length=64)
    language: str | None = Field(default=None, pattern="^(uz|ru)$")


@router.get("/me", response_model=MeOut)
async def get_me(user: CurrentUser) -> MeOut:
    return MeOut(
        id=user.id,
        telegram_id=user.telegram_id,
        first_name=user.first_name,
        language=user.language,
        plan=user.plan,
    )


@router.patch("/me", response_model=MeOut)
async def patch_me(
    body: MePatch,
    user: CurrentUser,
    session: Annotated[AsyncSession, Depends(get_session)],
) -> MeOut:
    if body.first_name is not None:
        user.first_name = body.first_name.strip()
    if body.language is not None:
        user.language = body.language
    await session.commit()
    return MeOut(
        id=user.id,
        telegram_id=user.telegram_id,
        first_name=user.first_name,
        language=user.language,
        plan=user.plan,
    )


@router.delete("/me", status_code=204)
async def delete_me(
    user: CurrentUser,
    session: Annotated[AsyncSession, Depends(get_session)],
) -> None:
    """Yumshoq o'chirish (§8.2): barcha qurilmalar uziladi."""
    user.deleted_at = datetime.now(UTC)
    await session.commit()


@router.put("/me/push-token", status_code=204)
async def put_push_token(
    body: dict[str, str],
    user: CurrentUser,
    session: Annotated[AsyncSession, Depends(get_session)],
) -> None:
    token = body.get("fcm_token", "").strip()
    if not token:
        raise HTTPException(status_code=422, detail={
            "code": "BAD_TOKEN", "message": "fcm_token kerak",
        })
    user.push_token = token
    await session.commit()

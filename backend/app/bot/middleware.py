"""Har bir xabar uchun: til, baza sessiyasi va foydalanuvchi."""

from collections.abc import Awaitable, Callable
from typing import Any

from aiogram import BaseMiddleware
from aiogram.types import TelegramObject
from aiogram.types import User as TgUser
from sqlalchemy import select

from app.bot.texts import LANGS, T
from app.db.redis import get_redis
from app.db.session import session_factory
from app.models.user import User


def _lang_key(telegram_id: int) -> str:
    return f"bot:lang:{telegram_id}"


async def set_lang(telegram_id: int, lang: str) -> None:
    await get_redis().set(_lang_key(telegram_id), lang)


async def texts_for(telegram_id: int, language_code: str | None = None) -> T:
    """Tanlangan til, tanlanmagan bo'lsa — Telegram tili."""
    lang = await get_redis().get(_lang_key(telegram_id))
    if lang not in LANGS:
        lang = "ru" if language_code == "ru" else "uz"
        if language_code:
            # Bildirishnoma yuborilganda language_code bo'lmaydi, shuning uchun eslab qolamiz.
            await get_redis().set(_lang_key(telegram_id), lang)
    return T(lang)


class ContextMiddleware(BaseMiddleware):
    async def __call__(
        self,
        handler: Callable[[TelegramObject, dict[str, Any]], Awaitable[Any]],
        event: TelegramObject,
        data: dict[str, Any],
    ) -> Any:
        tg: TgUser | None = data.get("event_from_user")
        if tg is None:
            return None
        data["t"] = await texts_for(tg.id, tg.language_code)
        async with session_factory() as session:
            data["session"] = session
            data["user"] = await session.scalar(
                select(User).where(User.telegram_id == tg.id, User.deleted_at.is_(None))
            )
            return await handler(event, data)

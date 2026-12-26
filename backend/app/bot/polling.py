"""Hushyor Telegram boti — aiogram 3 (§9).

Polling rejimida alohida jarayon bo'lib ishlaydi:
    python -m app.bot.polling
"""

import asyncio

from aiogram import Bot, Dispatcher
from aiogram.client.default import DefaultBotProperties
from aiogram.exceptions import TelegramAPIError
from aiogram.fsm.storage.redis import RedisStorage
from aiogram.types import BotCommand, ErrorEvent
from fastapi import HTTPException

from app.bot.handlers import admin, children, login, requests, support
from app.bot.middleware import ContextMiddleware, texts_for
from app.bot.texts import LANGS, T
from app.bot.ui import IconFallback
from app.core.config import settings
from app.core.logging import get_logger
from app.db import models  # noqa: F401 — FK'lar uchun barcha jadvallar kerak
from app.db.redis import get_redis

logger = get_logger(__name__)

COMMANDS = {
    "start": "menu",
    "children": "m_children",
    "stats": "m_stats",
    "requests": "m_requests",
    "support": "m_support",
    "lang": "m_lang",
    "help": "m_help",
}


async def on_error(event: ErrorEvent) -> bool:
    """API xatosi (HTTPException) tushunarli matn bo'lib chiqadi, boshqasi logga yoziladi."""
    e = event.exception
    code = "other"
    if isinstance(e, HTTPException) and isinstance(e.detail, dict):
        code = str(e.detail.get("code", code))
    else:
        logger.error("bot_handler_failed", exc_info=e)
    query, message = event.update.callback_query, event.update.message
    try:
        if query is not None:
            t = await texts_for(query.from_user.id, query.from_user.language_code)
            await query.answer(t.error(code), show_alert=True)
        elif message is not None and message.from_user is not None:
            t = await texts_for(message.from_user.id, message.from_user.language_code)
            await message.answer(t.error(code))
    except TelegramAPIError as send_error:
        logger.warning("bot_error_reply_failed", error=str(send_error))
    return True


def create_dispatcher() -> Dispatcher:
    dp = Dispatcher(storage=RedisStorage(get_redis()))
    # Guruhda ishlamaydi: farzand ma'lumoti boshqalarga ko'rinib qolmasin.
    dp.message.filter(lambda m: m.chat.type == "private")
    dp.message.outer_middleware(ContextMiddleware())
    dp.callback_query.outer_middleware(ContextMiddleware())
    dp.errors.register(on_error)
    # Tartib muhim: buyruqlar "adminga yozish" holatidan oldin ushlanadi.
    dp.include_routers(
        login.router,
        children.router,
        requests.router,
        admin.router,
        support.router,
        login.fallback,
    )
    return dp


async def _set_commands(bot: Bot) -> None:
    for lang in LANGS:
        t = T(lang)
        texts = {**{c: t(k) for c, k in COMMANDS.items()}, "start": "🏠 Menu"}
        await bot.set_my_commands(
            [BotCommand(command=c, description=d) for c, d in texts.items()],
            # Standart til — o'zbekcha.
            language_code=None if lang == "uz" else lang,
        )


async def main() -> None:
    if not settings.telegram_bot_token:
        raise SystemExit("TELEGRAM_BOT_TOKEN yo'q — .env ga yozing")
    if not settings.admin_ids:
        logger.warning("telegram_admin_ids_empty", hint="Adminga yozish ishlamaydi")

    bot = Bot(
        token=settings.telegram_bot_token,
        default=DefaultBotProperties(parse_mode="HTML", link_preview_is_disabled=True),
    )
    bot.session.middleware(IconFallback())
    dp = create_dispatcher()

    # Bot qayta ishga tushayotganda kelgan xabarlar yo'qolmasin.
    await bot.delete_webhook(drop_pending_updates=False)
    await _set_commands(bot)
    notifier = asyncio.create_task(requests.notify_loop(bot))
    logger.info("bot_polling_started", username=settings.telegram_bot_username)
    try:
        await dp.start_polling(bot)
    finally:
        notifier.cancel()


if __name__ == "__main__":
    asyncio.run(main())

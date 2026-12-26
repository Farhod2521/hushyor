"""Xabarni joyida yangilash va custom ikonkalar himoyasi."""

from typing import Any

from aiogram import Bot
from aiogram.client.session.middlewares.base import BaseRequestMiddleware, NextRequestMiddlewareType
from aiogram.exceptions import TelegramBadRequest
from aiogram.methods import Response, TelegramMethod
from aiogram.types import CallbackQuery, InlineKeyboardMarkup, Message

from app.core.logging import get_logger

logger = get_logger(__name__)


async def edit(query: CallbackQuery, text: str, markup: InlineKeyboardMarkup | None) -> None:
    """Shu xabarning o'zini yangilaydi, chat to'lib ketmaydi."""
    if not isinstance(query.message, Message):
        return
    try:
        await query.message.edit_text(text, reply_markup=markup)
    except TelegramBadRequest as e:
        # "Yangilash" bosilganda hech narsa o'zgarmagan bo'lishi mumkin.
        if "not modified" not in e.message:
            raise


def _without_icons(markup: InlineKeyboardMarkup) -> InlineKeyboardMarkup:
    return InlineKeyboardMarkup(
        inline_keyboard=[
            [b.model_copy(update={"icon_custom_emoji_id": None}) for b in row]
            for row in markup.inline_keyboard
        ]
    )


class IconFallback(BaseRequestMiddleware):
    """Custom ikonkaga ruxsat bot egasining tarifiga bog'liq. Telegram uni rad etsa,
    xabar ikonkasiz qayta yuboriladi: menyu hech qachon ishdan chiqmasin.
    """

    async def __call__(
        self,
        make_request: NextRequestMiddlewareType[Any],
        bot: Bot,
        method: TelegramMethod[Any],
    ) -> Response[Any]:
        try:
            return await make_request(bot, method)
        except TelegramBadRequest as e:
            markup = getattr(method, "reply_markup", None)
            if (
                "not modified" in e.message
                or not isinstance(markup, InlineKeyboardMarkup)
                or not any(b.icon_custom_emoji_id for row in markup.inline_keyboard for b in row)
            ):
                raise
            logger.warning("button_icons_rejected", error=e.message)
            plain = method.model_copy(update={"reply_markup": _without_icons(markup)})
            return await make_request(bot, plain)

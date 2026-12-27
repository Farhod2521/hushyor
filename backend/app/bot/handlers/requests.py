"""Farzandning "+vaqt" so'rovlari va signallar: darhol xabar, tasdiqlash, rad etish."""

import asyncio

from aiogram import Bot, F, Router
from aiogram.exceptions import TelegramAPIError
from aiogram.filters import Command
from aiogram.fsm.context import FSMContext
from aiogram.types import CallbackQuery, Message
from fastapi import HTTPException
from redis.exceptions import RedisError
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.controls import (
    ApproveIn,
    TimeRequestOut,
    approve_request,
    list_requests,
    reject_request,
)
from app.bot import keyboards as kb
from app.bot import views
from app.bot.handlers.login import ask_phone
from app.bot.middleware import texts_for
from app.bot.texts import T
from app.bot.ui import edit
from app.core.logging import get_logger
from app.db.redis import get_redis
from app.db.session import session_factory
from app.models.alert import Alert
from app.models.child import Child
from app.models.time_request import TimeRequest
from app.models.user import User
from app.services.bot_queue import ALERT_PREFIX, pop_item

logger = get_logger(__name__)
router = Router()
router.callback_query.filter(lambda _, user: user is not None)


def _text(t: T, r: TimeRequestOut) -> str:
    return t(
        "request_new",
        name=r.child_name,
        app=r.app_label or t("request_phone"),
        time=t.minutes(r.minutes),
    )


def _title(t: T, pending: list[TimeRequestOut]) -> str:
    return t("requests", n=len(pending)) if pending else t("no_requests")


async def _send_requests(message: Message, t: T, pending: list[TimeRequestOut]) -> None:
    """Har bir so'rov alohida xabar: o'zining tasdiqlash tugmalari bilan."""
    for r in pending[:10]:
        await message.answer(_text(t, r), reply_markup=kb.time_request(t, r.id, r.minutes))


@router.message(Command("requests"))
async def msg_requests(
    message: Message, state: FSMContext, t: T, user: User | None, session: AsyncSession
) -> None:
    await state.clear()
    if user is None:
        await ask_phone(message, t)
        return
    pending = await list_requests(user, session)
    await message.answer(_title(t, pending), reply_markup=kb.rows(kb.home(t)))
    await _send_requests(message, t, pending)


@router.callback_query(kb.Cb.filter(F.do == "reqs"))
async def cb_requests(
    query: CallbackQuery, state: FSMContext, t: T, user: User, session: AsyncSession
) -> None:
    await state.clear()
    pending = await list_requests(user, session)
    await edit(query, _title(t, pending), kb.rows(kb.home(t)))
    await query.answer()
    if isinstance(query.message, Message):
        await _send_requests(query.message, t, pending)


@router.callback_query(kb.Cb.filter(F.do.in_({"ok", "no"})))
async def cb_decide(
    query: CallbackQuery, callback_data: kb.Cb, t: T, user: User, session: AsyncSession
) -> None:
    try:
        if callback_data.do == "ok":
            body = ApproveIn(minutes=int(callback_data.x))
            r = await approve_request(callback_data.id, body, user, session)
            result = t("approved", time=t.minutes(r.approved_minutes or r.minutes))
        else:
            r = await reject_request(callback_data.id, user, session)
            result = t("rejected")
    except HTTPException:
        # Ilovada javob berilgan yoki eskirgan: endi keraksiz tugmalar olinadi,
        # sababini umumiy xato handler'i ko'rsatadi.
        if isinstance(query.message, Message) and query.message.reply_markup:
            await query.message.edit_reply_markup(reply_markup=None)
        raise
    await edit(query, f"{_text(t, r)}\n\n{result}", None)
    await query.answer()


async def notify_parent(bot: Bot, request_id: str) -> None:
    async with session_factory() as session:
        req = await session.get(TimeRequest, request_id)
        child = await session.get(Child, req.child_id) if req else None
        parent = await session.get(User, child.parent_id) if child else None
        if parent is None:
            return
        # Bot o'chiq turgan bo'lsa, so'rov eskirgan yoki hal qilingan bo'lishi mumkin.
        pending = await list_requests(parent, session)
        r = next((r for r in pending if r.id == request_id), None)
    if r is None:
        return
    t = await texts_for(parent.telegram_id)
    await bot.send_message(
        parent.telegram_id, _text(t, r), reply_markup=kb.time_request(t, r.id, r.minutes)
    )


async def notify_alert(bot: Bot, alert_id: str) -> None:
    async with session_factory() as session:
        alert = await session.get(Alert, alert_id)
        child = await session.get(Child, alert.child_id) if alert else None
        parent = await session.get(User, alert.parent_id) if alert else None
        if alert is None or child is None or parent is None or child.deleted_at is not None:
            return
    t = await texts_for(parent.telegram_id)
    await bot.send_message(
        parent.telegram_id,
        views.alert_text(t, alert, child.name),
        reply_markup=kb.rows([kb.btn(child.name, "child", child.id, style=kb.BLUE)]),
    )


async def notify_loop(bot: Bot) -> None:
    """API navbatga qo'ygan so'rov va signallarni ota-onaga yuborib turadi."""
    while True:
        try:
            item = await pop_item(get_redis())
            if item is None:
                continue
            if item.startswith(ALERT_PREFIX):
                await notify_alert(bot, item.removeprefix(ALERT_PREFIX))
            else:
                await notify_parent(bot, item)
        except TelegramAPIError as e:
            # Masalan, ota-ona botni to'xtatgan: so'rov ilovada baribir ko'rinadi.
            logger.warning("time_request_notify_failed", error=str(e))
        except (RedisError, OSError) as e:
            logger.warning("time_request_queue_error", error=str(e))
            await asyncio.sleep(3)
        except Exception:
            logger.exception("time_request_notify_error")
            await asyncio.sleep(1)

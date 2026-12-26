"""Admin panel: umumiy statistika va hammaga xabar. Faqat TELEGRAM_ADMIN_IDS uchun."""

import asyncio
from datetime import UTC, datetime, timedelta

from aiogram import Bot, F, Router
from aiogram.exceptions import TelegramAPIError, TelegramRetryAfter
from aiogram.filters import Command, StateFilter
from aiogram.fsm.context import FSMContext
from aiogram.fsm.state import State, StatesGroup
from aiogram.types import CallbackQuery, InlineKeyboardMarkup, Message
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.bot import keyboards as kb
from app.bot.texts import T
from app.bot.ui import edit
from app.core.config import settings
from app.core.logging import get_logger
from app.models.child import Child
from app.models.device import Device
from app.models.time_request import TimeRequest
from app.models.user import User
from app.services.controls import day_start, today_local

logger = get_logger(__name__)
router = Router()
router.message.filter(lambda m: m.from_user.id in settings.admin_ids)
router.callback_query.filter(lambda q: q.from_user.id in settings.admin_ids)

# Telegram soniyasiga 30 tagacha xabarga ruxsat beradi, zaxira qoldiramiz.
SEND_PAUSE = 0.05

_running: set[asyncio.Task[None]] = set()


class Broadcast(StatesGroup):
    writing = State()
    confirming = State()


async def _count(session: AsyncSession, column: object, *where: object) -> int:
    return int(await session.scalar(select(func.count(column)).where(*where)) or 0)  # type: ignore[arg-type]


async def _panel(t: T, session: AsyncSession) -> str:
    today = day_start(today_local())
    alive = User.deleted_at.is_(None)
    active = Device.status == "active"
    day_ago = datetime.now(UTC) - timedelta(days=1)
    return t(
        "admin",
        users=await _count(session, User.id, alive),
        users_today=await _count(session, User.id, alive, User.created_at >= today),
        users_week=await _count(
            session, User.id, alive, User.created_at >= today - timedelta(days=6)
        ),
        children=await _count(session, Child.id, Child.deleted_at.is_(None)),
        devices=await _count(session, Device.id, active),
        devices_day=await _count(session, Device.id, active, Device.last_seen_at >= day_ago),
        requests=await _count(session, TimeRequest.id, TimeRequest.created_at >= today),
    )


def _panel_buttons(t: T) -> InlineKeyboardMarkup:
    return kb.rows(
        [kb.btn(t("b_broadcast"), "bcast", style=kb.BLUE, icon="news")],
        [kb.btn(t("b_refresh"), "admin", icon="refresh")],
        kb.home(t),
    )


@router.message(Command("admin"))
async def msg_admin(message: Message, state: FSMContext, t: T, session: AsyncSession) -> None:
    await state.clear()
    await message.answer(await _panel(t, session), reply_markup=_panel_buttons(t))


@router.callback_query(kb.Cb.filter(F.do == "admin"))
async def cb_admin(
    query: CallbackQuery, state: FSMContext, t: T, session: AsyncSession
) -> None:
    await state.clear()
    await edit(query, await _panel(t, session), _panel_buttons(t))
    await query.answer()


# --- Hammaga xabar --------------------------------------------------------------


async def _recipients(session: AsyncSession) -> list[int]:
    result = await session.scalars(
        select(User.telegram_id).where(User.deleted_at.is_(None), User.telegram_id > 0)
    )
    return list(result)


@router.callback_query(kb.Cb.filter(F.do == "bcast"))
async def cb_broadcast(query: CallbackQuery, state: FSMContext, t: T) -> None:
    await state.set_state(Broadcast.writing)
    if isinstance(query.message, Message):
        cancel = kb.rows([kb.btn(t("b_cancel"), "bcancel")])
        await query.message.answer(t("broadcast_on"), reply_markup=cancel)
    await query.answer()


@router.message(StateFilter(Broadcast.writing))
async def on_broadcast_text(
    message: Message, state: FSMContext, t: T, session: AsyncSession
) -> None:
    await state.set_state(Broadcast.confirming)
    await state.update_data(message_id=message.message_id)
    buttons = kb.rows(
        [kb.btn(t("b_send"), "bsend", x=message.message_id, style=kb.GREEN, icon="news")],
        [kb.btn(t("b_cancel"), "bcancel", style=kb.RED)],
    )
    count = len(await _recipients(session))
    await message.reply(t("broadcast_check", n=count), reply_markup=buttons)


@router.callback_query(kb.Cb.filter(F.do == "bcancel"))
async def cb_cancel(query: CallbackQuery, state: FSMContext, t: T) -> None:
    await state.clear()
    await edit(query, t("canceled"), None)
    await query.answer()


@router.callback_query(kb.Cb.filter(F.do == "bsend"))
async def cb_send(
    query: CallbackQuery,
    callback_data: kb.Cb,
    state: FSMContext,
    t: T,
    session: AsyncSession,
    bot: Bot,
) -> None:
    data = await state.get_data()
    # Ikki marta bosilsa yoki eski tugma bosilsa, qayta yuborilmaydi.
    if str(data.get("message_id")) != callback_data.x:
        await query.answer(t("broadcast_old"), show_alert=True)
        return
    await state.clear()
    chat_id = query.from_user.id
    recipients = await _recipients(session)
    await edit(query, t("broadcast_started"), None)
    await query.answer()
    task = asyncio.create_task(_send_all(bot, t, chat_id, int(callback_data.x), recipients))
    _running.add(task)
    task.add_done_callback(_running.discard)


async def _send_all(
    bot: Bot, t: T, admin_id: int, message_id: int, recipients: list[int]
) -> None:
    ok = 0
    for telegram_id in recipients:
        for _ in range(3):
            try:
                await bot.copy_message(telegram_id, admin_id, message_id)
                ok += 1
            except TelegramRetryAfter as e:
                await asyncio.sleep(e.retry_after)
                continue
            except TelegramAPIError:
                pass  # botni to'xtatgan foydalanuvchi — hisobda "yetmadi" bo'ladi
            break
        await asyncio.sleep(SEND_PAUSE)
    logger.info("broadcast_done", ok=ok, total=len(recipients))
    await bot.send_message(admin_id, t("broadcast_done", ok=ok, fail=len(recipients) - ok))

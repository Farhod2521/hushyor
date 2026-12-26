"""Admin bilan yozishuv. Foydalanuvchi xabari adminlarga nusxalanadi, admin o'sha
xabarga reply qilsa, javobi foydalanuvchiga boradi.
"""

from html import escape

from aiogram import F, Router
from aiogram.exceptions import TelegramAPIError
from aiogram.filters import Command, StateFilter
from aiogram.fsm.context import FSMContext
from aiogram.fsm.state import State, StatesGroup
from aiogram.types import CallbackQuery, Message
from aiogram.types import User as TgUser
from sqlalchemy.ext.asyncio import AsyncSession

from app.bot import keyboards as kb
from app.bot.handlers.login import menu_screen
from app.bot.middleware import texts_for
from app.bot.texts import T
from app.bot.ui import edit
from app.core.config import settings
from app.core.logging import get_logger
from app.db.redis import get_redis
from app.models.user import User

logger = get_logger(__name__)
router = Router()

LINK_TTL = 60 * 60 * 24 * 30
MAX_PER_HOUR = 20


class Support(StatesGroup):
    writing = State()


def _link_key(admin_id: int, message_id: int) -> str:
    return f"bot:support:{admin_id}:{message_id}"


async def _is_admin_reply(message: Message) -> dict[str, int] | bool:
    """Admin foydalanuvchi xabariga reply qilgan bo'lsa, o'sha foydalanuvchini topadi."""
    if message.chat.id not in settings.admin_ids or message.reply_to_message is None:
        return False
    key = _link_key(message.chat.id, message.reply_to_message.message_id)
    target = await get_redis().get(key)
    return {"target": int(target)} if target else False


@router.message(_is_admin_reply)
async def admin_reply(message: Message, t: T, target: int) -> None:
    assert message.bot is not None
    user_t = await texts_for(target)
    finish = kb.rows([kb.btn(user_t("b_reply"), "support", style=kb.GREEN, icon="write")])
    try:
        await message.bot.send_message(target, user_t("support_reply"))
        await message.copy_to(target, reply_markup=finish)
    except TelegramAPIError as e:
        logger.warning("support_reply_failed", error=str(e))
        await message.reply(t("reply_fail"))
        return
    await message.reply(t("reply_sent"))


@router.message(Command("support"))
async def msg_support(message: Message, state: FSMContext, t: T) -> None:
    await state.set_state(Support.writing)
    finish = kb.rows([kb.btn(t("b_finish"), "supportend")])
    await message.answer(t("support_on"), reply_markup=finish)


@router.callback_query(kb.Cb.filter(F.do == "support"))
async def cb_support(query: CallbackQuery, state: FSMContext, t: T) -> None:
    if isinstance(query.message, Message):
        await msg_support(query.message, state, t)
    await query.answer()


@router.callback_query(kb.Cb.filter(F.do == "supportend"))
async def cb_finish(
    query: CallbackQuery, state: FSMContext, t: T, user: User | None, session: AsyncSession
) -> None:
    await state.clear()
    await edit(query, *await menu_screen(t, query.from_user, session, user))
    await query.answer(t("finished"))


async def _allowed(telegram_id: int) -> bool:
    redis = get_redis()
    key = f"bot:support_rate:{telegram_id}"
    count = await redis.incr(key)
    if count == 1:
        await redis.expire(key, 3600)
    return int(count) <= MAX_PER_HOUR


def _header(tg: TgUser, user: User | None) -> str:
    lines = ["✉️ <b>Foydalanuvchidan xabar</b>", f"👤 {escape(tg.full_name)}"]
    if tg.username:
        lines.append(f"🔗 @{escape(tg.username)}")
    if user is not None and user.phone:
        lines.append(f"📞 {escape(user.phone)}")
    return "\n".join([*lines, f"🆔 <code>{tg.id}</code>"])


@router.message(StateFilter(Support.writing))
async def on_support_message(message: Message, t: T, user: User | None) -> None:
    tg, bot = message.from_user, message.bot
    assert tg is not None and bot is not None
    if not await _allowed(tg.id):
        await message.answer(t("support_limit"))
        return
    delivered = 0
    for admin_id in settings.admin_ids:
        try:
            head = await bot.send_message(admin_id, _header(tg, user))
            copy = await message.copy_to(admin_id, reply_to_message_id=head.message_id)
        except TelegramAPIError as e:
            # Admin botda /start bosmagan bo'lsa, Telegram yozishga ruxsat bermaydi.
            logger.warning("support_delivery_failed", admin_id=admin_id, error=str(e))
            continue
        delivered += 1
        for message_id in (head.message_id, copy.message_id):
            await get_redis().set(_link_key(admin_id, message_id), tg.id, ex=LINK_TTL)
    finish = kb.rows([kb.btn(t("b_finish"), "supportend")])
    await message.answer(t("support_sent" if delivered else "support_fail"), reply_markup=finish)

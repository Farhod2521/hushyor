"""Kirish (§9), bosh menyu, til va yordam."""

from aiogram import F, Router
from aiogram.filters import Command, CommandObject, CommandStart
from aiogram.fsm.context import FSMContext
from aiogram.types import CallbackQuery, Message
from aiogram.types import User as TgUser
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from uuid_utils import uuid7

from app.bot import keyboards as kb
from app.bot.middleware import set_lang
from app.bot.texts import T, labels
from app.core.config import settings
from app.core.logging import get_logger
from app.db.redis import get_redis
from app.models.user import User
from app.services.login_store import LoginStore

logger = get_logger(__name__)
router = Router()

LOGIN_PREFIX = "login_"


async def upsert_user(session: AsyncSession, tg: TgUser, phone: str | None) -> User:
    user = await session.scalar(select(User).where(User.telegram_id == tg.id))
    if user is None:
        user = User(id=str(uuid7()), telegram_id=tg.id, plan="free")
        session.add(user)
    user.telegram_username = tg.username
    user.first_name = tg.first_name
    user.last_name = tg.last_name
    if phone:
        user.phone = phone
    await session.commit()
    return user


async def show_menu(message: Message, t: T, tg: TgUser, lead: str | None = None) -> None:
    text = t("menu", name=tg.first_name)
    await message.answer(
        f"{lead}\n\n{text}" if lead else text,
        reply_markup=kb.main_menu(t, tg.id in settings.admin_ids),
    )


@router.message(CommandStart())
async def cmd_start(
    message: Message,
    command: CommandObject,
    state: FSMContext,
    t: T,
    user: User | None,
    session: AsyncSession,
) -> None:
    tg = message.from_user
    assert tg is not None  # middleware foydalanuvchisiz xabarni o'tkazmaydi
    await state.clear()
    known = user is not None and user.phone is not None
    lead = None
    if command.args and command.args.startswith(LOGIN_PREFIX):
        store = LoginStore(get_redis())
        token = command.args.removeprefix(LOGIN_PREFIX)
        if not await store.mark_pending_token(token, tg.id):
            lead = t("login_expired")
        elif known:
            # Raqami bor foydalanuvchidan qayta so'ramaymiz: darhol tasdiqlaymiz.
            saved = await upsert_user(session, tg, None)
            await store.confirm(token, saved.id)
            logger.info("login_confirmed_known_user", telegram_id=tg.id)
            lead = t("done")
    if known:
        await show_menu(message, t, tg, lead)
    else:
        text = f"{lead}\n\n{t('start')}" if lead else t("start")
        await message.answer(text, reply_markup=kb.phone(t))


@router.message(F.contact)
async def on_contact(message: Message, t: T, session: AsyncSession) -> None:
    tg, contact = message.from_user, message.contact
    assert tg is not None and contact is not None
    if contact.user_id != tg.id:
        await message.answer(t("wrong_contact"), reply_markup=kb.phone(t))
        return
    user = await upsert_user(session, tg, contact.phone_number)
    confirmed = await LoginStore(get_redis()).confirm_pending_for(tg.id, user.id)
    logger.info("login_confirmed", telegram_id=tg.id, confirmed=confirmed)
    await show_menu(message, t, tg, t("done" if confirmed else "registered"))


@router.message(Command("help"))
@router.message(F.text.in_(labels("m_help")))
async def cmd_help(message: Message, state: FSMContext, t: T) -> None:
    await state.clear()
    await message.answer(t("help"))


@router.message(Command("lang"))
@router.message(F.text.in_(labels("m_lang")))
async def cmd_lang(message: Message, state: FSMContext, t: T) -> None:
    await state.clear()
    await message.answer(t("lang_pick"), reply_markup=kb.languages())


@router.callback_query(kb.Cb.filter(F.do == "lang"))
async def on_lang(query: CallbackQuery, callback_data: kb.Cb, user: User | None) -> None:
    t = T(callback_data.x)
    await set_lang(query.from_user.id, t.lang)
    await query.answer(t("lang_set"))
    if not isinstance(query.message, Message):
        return
    if user is not None and user.phone:
        await show_menu(query.message, t, query.from_user)
    else:
        await query.message.answer(t("start"), reply_markup=kb.phone(t))


async def ask_phone(message: Message, t: T) -> None:
    """Ro'yxatdan o'tmagan foydalanuvchi bo'limlarni ochsa."""
    await message.answer(t("start"), reply_markup=kb.phone(t))


fallback = Router()


@fallback.message(F.chat.type == "private")
async def on_other(message: Message, t: T, user: User | None) -> None:
    if user is None or not user.phone:
        await ask_phone(message, t)
        return
    assert message.from_user is not None
    admin = message.from_user.id in settings.admin_ids
    await message.answer(t("fallback"), reply_markup=kb.main_menu(t, admin))

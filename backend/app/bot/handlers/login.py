"""Kirish (§9), bosh menyu, til va yordam."""

from aiogram import F, Router
from aiogram.filters import Command, CommandObject, CommandStart
from aiogram.fsm.context import FSMContext
from aiogram.types import CallbackQuery, InlineKeyboardMarkup, Message, ReplyKeyboardRemove
from aiogram.types import User as TgUser
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from uuid_utils import uuid7

from app.bot import keyboards as kb
from app.bot.middleware import set_lang
from app.bot.texts import T
from app.bot.ui import edit
from app.bot.views import children_of
from app.core.config import settings
from app.core.logging import get_logger
from app.db.redis import get_redis
from app.models.user import User
from app.services.controls import pending_requests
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


async def menu_screen(
    t: T, tg: TgUser, session: AsyncSession, user: User | None
) -> tuple[str, InlineKeyboardMarkup]:
    pending = 0
    if user is not None:
        children = await children_of(session, user.id)
        pending = len(await pending_requests(session, [c.id for c in children]))
    markup = kb.main_menu(t, tg.id in settings.admin_ids, pending)
    return t("menu", name=tg.first_name), markup


async def show_menu(
    message: Message,
    t: T,
    tg: TgUser,
    session: AsyncSession,
    user: User | None,
    lead: str | None = None,
) -> None:
    """Menyu yangi xabar bo'lib chiqadi. Pastdagi klaviatura (raqam yuborish yoki
    botning eski menyusi) alohida xabar bilan olinadi: Telegram bitta xabarda
    inline tugma va klaviaturani olib tashlashni birga qabul qilmaydi.
    """
    first_time = await get_redis().set(f"bot:inline_menu:{tg.id}", 1, nx=True)
    if lead or first_time:
        await message.answer(lead or t("menu_moved"), reply_markup=ReplyKeyboardRemove())
    text, markup = await menu_screen(t, tg, session, user)
    await message.answer(text, reply_markup=markup)


@router.callback_query(kb.Cb.filter(F.do == "menu"))
async def cb_menu(
    query: CallbackQuery, state: FSMContext, t: T, user: User | None, session: AsyncSession
) -> None:
    await state.clear()
    await edit(query, *await menu_screen(t, query.from_user, session, user))
    await query.answer()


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
        await show_menu(message, t, tg, session, user, lead)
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
    await show_menu(message, t, tg, session, user, t("done" if confirmed else "registered"))


@router.message(Command("help"))
async def cmd_help(message: Message, state: FSMContext, t: T) -> None:
    await state.clear()
    await message.answer(t("help"), reply_markup=kb.rows(kb.home(t)))


@router.callback_query(kb.Cb.filter(F.do == "help"))
async def cb_help(query: CallbackQuery, state: FSMContext, t: T) -> None:
    await state.clear()
    await edit(query, t("help"), kb.rows(kb.home(t)))
    await query.answer()


@router.message(Command("lang"))
async def cmd_lang(message: Message, state: FSMContext, t: T) -> None:
    await state.clear()
    await message.answer(t("lang_pick"), reply_markup=kb.languages(t))


@router.callback_query(kb.Cb.filter(F.do == "langpick"))
async def cb_lang(query: CallbackQuery, state: FSMContext, t: T) -> None:
    await state.clear()
    await edit(query, t("lang_pick"), kb.languages(t))
    await query.answer()


@router.callback_query(kb.Cb.filter(F.do == "lang"))
async def on_lang(
    query: CallbackQuery, callback_data: kb.Cb, user: User | None, session: AsyncSession
) -> None:
    t = T(callback_data.x)
    await set_lang(query.from_user.id, t.lang)
    await query.answer(t("lang_set"))
    if user is not None and user.phone:
        await edit(query, *await menu_screen(t, query.from_user, session, user))
    elif isinstance(query.message, Message):
        await ask_phone(query.message, t)


async def ask_phone(message: Message, t: T) -> None:
    """Ro'yxatdan o'tmagan foydalanuvchi bo'limlarni ochsa."""
    await message.answer(t("start"), reply_markup=kb.phone(t))


fallback = Router()


@fallback.message(F.chat.type == "private")
async def on_other(
    message: Message, t: T, user: User | None, session: AsyncSession
) -> None:
    if user is None or not user.phone:
        await ask_phone(message, t)
        return
    assert message.from_user is not None
    await show_menu(message, t, message.from_user, session, user)


@fallback.callback_query()
async def on_other_button(query: CallbackQuery, t: T, user: User | None) -> None:
    """Eskirgan tugma yoki hali raqamini yubormagan foydalanuvchi."""
    if user is None and isinstance(query.message, Message):
        await ask_phone(query.message, t)
    await query.answer()

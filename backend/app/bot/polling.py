"""Telegram login boti — aiogram 3 (§9).

Dev muhitida polling rejimida ishlaydi (BOT_MODE=polling):
    python -m app.bot.polling
"""

from aiogram import Bot, Dispatcher, F
from aiogram.client.default import DefaultBotProperties
from aiogram.filters import CommandObject, CommandStart
from aiogram.types import (
    Contact,
    KeyboardButton,
    Message,
    ReplyKeyboardMarkup,
    ReplyKeyboardRemove,
)
from sqlalchemy import select
from uuid_utils import uuid7

from app.core.config import settings
from app.core.logging import get_logger
from app.db.session import session_factory
from app.models.user import User
from app.services.login_store import LoginStore

logger = get_logger(__name__)

LOGIN_PREFIX = "login_"

TEXTS = {
    "uz": {
        "start": (
            "👋 Assalomu alaykum! Hushyor — ota-ona nazorati ilovasiga "
            "kirish uchun raqamingizni yuboring."
        ),
        "ask_phone": "📱 Raqamni yuborish",
        "wrong_contact": "Iltimos, o'z raqamingizni yuboring.",
        "done": "✅ Tayyor! Hushyor ilovasiga qayting.",
        "help": "Hushyor — ota-ona nazorati ilovasi.\nYordam: @hushyor_support",
        "fallback": "Ilovadan kirishingiz mumkin. Yordam kerak bo'lsa /help yozing.",
    },
    "ru": {
        "start": (
            "👋 Здравствуйте! Чтобы войти в Hushyor — приложение "
            "родительского контроля, отправьте свой номер."
        ),
        "ask_phone": "📱 Отправить номер",
        "wrong_contact": "Пожалуйста, отправьте свой номер.",
        "done": "✅ Готово! Вернитесь в приложение Hushyor.",
        "help": "Hushyor — приложение родительского контроля.\nПоддержка: @hushyor_support",
        "fallback": "Войдите через приложение. Если нужна помощь — /help.",
    },
}


def _texts(language_code: str | None) -> dict[str, str]:
    return TEXTS["ru"] if language_code == "ru" else TEXTS["uz"]


async def upsert_user(
    telegram_id: int,
    username: str | None,
    first_name: str | None,
    last_name: str | None,
    phone: str | None,
) -> User:
    async with session_factory() as session:
        result = await session.execute(
            select(User).where(User.telegram_id == telegram_id)
        )
        user = result.scalar_one_or_none()
        if user is None:
            user = User(
                id=str(uuid7()),
                telegram_id=telegram_id,
                telegram_username=username,
                first_name=first_name,
                last_name=last_name,
                phone=phone,
                plan="free",
            )
            session.add(user)
        else:
            user.telegram_username = username
            user.first_name = first_name
            user.last_name = last_name
            if phone:
                user.phone = phone
        await session.commit()
        await session.refresh(user)
        return user


async def find_user_with_phone(telegram_id: int) -> User | None:
    """Raqami saqlangan (ilgari ro'yxatdan o'tgan) foydalanuvchini qaytaradi."""
    async with session_factory() as session:
        result = await session.execute(
            select(User).where(
                User.telegram_id == telegram_id,
                User.phone.is_not(None),
                User.deleted_at.is_(None),
            )
        )
        return result.scalar_one_or_none()


async def cmd_start(message: Message, command: CommandObject) -> None:
    t = _texts(message.from_user.language_code if message.from_user else None)
    if not command.args or not command.args.startswith(LOGIN_PREFIX):
        await message.answer(t["fallback"])
        return

    login_token = command.args.removeprefix(LOGIN_PREFIX)
    from app.db.redis import get_redis

    store = LoginStore(get_redis())
    telegram_id = message.from_user.id if message.from_user else 0
    marked = await store.mark_pending_token(login_token, telegram_id)
    if not marked:
        await message.answer(t["fallback"])
        return

    # Avval raqam yuborgan foydalanuvchidan qayta so'ramaymiz: darhol tasdiqlaymiz.
    existing = await find_user_with_phone(telegram_id)
    if existing is not None and message.from_user is not None:
        user = await upsert_user(
            telegram_id=telegram_id,
            username=message.from_user.username,
            first_name=message.from_user.first_name,
            last_name=message.from_user.last_name,
            phone=None,
        )
        await store.confirm(login_token, user.id)
        await message.answer(t["done"], reply_markup=ReplyKeyboardRemove())
        logger.info("login_confirmed_known_user", telegram_id=telegram_id)
        return

    button = KeyboardButton(text=t["ask_phone"], request_contact=True)
    keyboard = ReplyKeyboardMarkup(
        keyboard=[[button]], resize_keyboard=True, one_time_keyboard=True
    )
    await message.answer(t["start"], reply_markup=keyboard)


async def on_contact(message: Message) -> None:
    t = _texts(message.from_user.language_code if message.from_user else None)
    contact: Contact | None = message.contact
    if (
        contact is None
        or message.from_user is None
        or contact.user_id != message.from_user.id
    ):
        await message.answer(t["wrong_contact"], reply_markup=ReplyKeyboardRemove())
        return

    user = await upsert_user(
        telegram_id=contact.user_id,
        username=message.from_user.username,
        first_name=message.from_user.first_name,
        last_name=message.from_user.last_name,
        phone=contact.phone_number,
    )
    bot_any = message.bot
    if bot_any is None:
        return
    store = LoginStore(bot_any.redis)  # type: ignore[attr-defined]
    confirmed = await store.confirm_pending_for(
        message.from_user.id, user.id
    )
    await message.answer(t["done"], reply_markup=ReplyKeyboardRemove())
    logger.info(
        "login_confirmed",
        telegram_id=message.from_user.id,
        confirmed=confirmed,
    )


async def cmd_help(message: Message) -> None:
    t = _texts(message.from_user.language_code if message.from_user else None)
    await message.answer(t["help"])


def create_dispatcher() -> Dispatcher:
    dp = Dispatcher()
    dp.message.register(cmd_start, CommandStart())
    dp.message.register(on_contact, F.contact)
    dp.message.register(cmd_help, F.text == "/help")
    return dp


async def main() -> None:
    if not settings.telegram_bot_token:
        raise SystemExit("TELEGRAM_BOT_TOKEN yo'q — .env ga yozing")

    from app.db.redis import get_redis

    bot = Bot(
        token=settings.telegram_bot_token,
        default=DefaultBotProperties(parse_mode=None),
    )
    bot.redis = get_redis()  # type: ignore[attr-defined]
    dp = create_dispatcher()

    await bot.delete_webhook(drop_pending_updates=True)
    logger.info("bot_polling_started", username=settings.telegram_bot_username)
    await dp.start_polling(bot)


if __name__ == "__main__":
    import asyncio

    asyncio.run(main())

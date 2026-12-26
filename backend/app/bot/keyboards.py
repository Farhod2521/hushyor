"""Bot tugmalari. Ranglar (style) Bot API 9.4+: primary — ko'k, success — yashil,
danger — qizil; eski Telegram ilovalarida oddiy tugma bo'lib ko'rinadi.
"""

from aiogram.filters.callback_data import CallbackData
from aiogram.types import (
    InlineKeyboardButton,
    InlineKeyboardMarkup,
    KeyboardButton,
    ReplyKeyboardMarkup,
)

from app.bot.texts import T

BLUE, GREEN, RED = "primary", "success", "danger"
LOCK_MINUTES = (15, 30, 60, 120, 240, 480)
LIMIT_MINUTES = (15, 30, 60, 120, 180)


class Cb(CallbackData, prefix="c"):
    """Telegram 64 baytgacha ruxsat beradi: `id` — UUID, `x` — qisqa qo'shimcha."""

    do: str
    id: str = ""
    x: str = ""


def btn(
    text: str, do: str, id: str = "", x: str | int = "", style: str | None = None
) -> InlineKeyboardButton:
    data = Cb(do=do, id=id, x=str(x)).pack()
    return InlineKeyboardButton(text=text, callback_data=data, style=style)


def rows(*lines: list[InlineKeyboardButton]) -> InlineKeyboardMarkup:
    return InlineKeyboardMarkup(inline_keyboard=[line for line in lines if line])


def grid(buttons: list[InlineKeyboardButton], width: int) -> list[list[InlineKeyboardButton]]:
    return [buttons[i : i + width] for i in range(0, len(buttons), width)]


def main_menu(t: T, admin: bool) -> ReplyKeyboardMarkup:
    keyboard = [
        [KeyboardButton(text=t("m_children"), style=BLUE)],
        [KeyboardButton(text=t("m_stats")), KeyboardButton(text=t("m_requests"))],
        [KeyboardButton(text=t("m_support"), style=GREEN)],
        [KeyboardButton(text=t("m_lang")), KeyboardButton(text=t("m_help"))],
    ]
    if admin:
        keyboard.append([KeyboardButton(text=t("m_admin"), style=RED)])
    return ReplyKeyboardMarkup(keyboard=keyboard, resize_keyboard=True, is_persistent=True)


def phone(t: T) -> ReplyKeyboardMarkup:
    button = KeyboardButton(text=t("ask_phone"), request_contact=True, style=GREEN)
    return ReplyKeyboardMarkup(
        keyboard=[[button]], resize_keyboard=True, one_time_keyboard=True
    )


def languages() -> InlineKeyboardMarkup:
    return rows([btn("🇺🇿 O'zbekcha", "lang", x="uz"), btn("🇷🇺 Русский", "lang", x="ru")])


def child_card(t: T, child_id: str, locked: bool) -> InlineKeyboardMarkup:
    lock = (
        btn(t("b_unlock"), "unlock", child_id, style=GREEN)
        if locked
        else btn(t("b_lock"), "lockpick", child_id, style=RED)
    )
    return rows(
        [btn(t("b_stats"), "stats", child_id, "0", BLUE), btn(t("b_apps"), "apps", child_id, 0)],
        [btn(t("b_sites"), "sites", child_id), btn(t("b_schedule"), "sched", child_id)],
        [lock],
        [btn(t("b_all_children"), "children"), btn(t("b_refresh"), "child", child_id)],
    )


def stats(t: T, child_id: str, period: str) -> InlineKeyboardMarkup:
    periods = (("0", "day_today"), ("1", "day_yesterday"), ("7", "day_week"))
    return rows(
        [
            btn(t(key), "stats", child_id, x, BLUE if x == period else None)
            for x, key in periods
        ],
        [btn(t("b_back"), "child", child_id)],
    )


def lock_durations(t: T, child_id: str) -> InlineKeyboardMarkup:
    buttons = [btn(t.minutes(m), "lock", child_id, m, RED) for m in LOCK_MINUTES]
    return rows(*grid(buttons, 3), [btn(t("b_back"), "child", child_id)])


def app_rule(
    t: T, child_id: str, app_key: str, mode: str, limit: int | None
) -> InlineKeyboardMarkup:
    """[app_key] — paket nomining qisqa xeshi; `x` = "<xesh>.<daqiqa|b|a>"."""
    limits = [
        btn(
            t.minutes(m),
            "rule",
            child_id,
            f"{app_key}.{m}",
            BLUE if mode == "limited" and limit == m else None,
        )
        for m in LIMIT_MINUTES
    ]
    return rows(
        *grid(limits, 3),
        [
            btn(t("b_block"), "rule", child_id, f"{app_key}.b", RED),
            btn(t("b_allow"), "rule", child_id, f"{app_key}.a", GREEN),
        ],
        [btn(t("b_back"), "apps", child_id, 0)],
    )


def time_request(t: T, request_id: str, minutes: int) -> InlineKeyboardMarkup:
    others = [m for m in (15, 60) if m != minutes]
    return rows(
        [btn(t("b_approve", time=t.minutes(minutes)), "ok", request_id, minutes, GREEN)],
        [btn(t("b_approve", time=t.minutes(m)), "ok", request_id, m) for m in others],
        [btn(t("b_reject"), "no", request_id, style=RED)],
    )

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


# Telegram'ning ochiq to'plamidan (getForumTopicIconStickers) animatsion ikonkalar.
ICONS = {
    "children": "5386435923204382258",  # oila
    "stats": "5350305691942788490",  # o'sish grafigi
    "requests": "5309984423003823246",  # karnay
    "support": "5417915203100613993",  # suhbat
    "lang": "5370870893004203704",  # gapirayotgan odam
    "help": "5312536423851630001",  # lampochka
    "admin": "5357107601584693888",  # toj
    "home": "5312486108309757006",  # uy
    "apps": "5409357944619802453",  # telefon
    "sites": "5309965701241379366",  # lupa
    "schedule": "5433614043006903194",  # kalendar
    "lock": "5377494501373780436",  # qo'riqchi
    "ok": "5237699328843200968",  # yashil belgi
    "refresh": "5312016608254762256",  # chaqmoq
    "write": "5238156910363950406",  # yozayotgan qo'l
    "news": "5434144690511290129",  # gazeta
}


class Cb(CallbackData, prefix="c"):
    """Telegram 64 baytgacha ruxsat beradi: `id` — UUID, `x` — qisqa qo'shimcha."""

    do: str
    id: str = ""
    x: str = ""


def btn(
    text: str,
    do: str,
    id: str = "",
    x: str | int = "",
    style: str | None = None,
    icon: str | None = None,
) -> InlineKeyboardButton:
    return InlineKeyboardButton(
        text=text,
        callback_data=Cb(do=do, id=id, x=str(x)).pack(),
        style=style,
        icon_custom_emoji_id=ICONS[icon] if icon else None,
    )


def rows(*lines: list[InlineKeyboardButton]) -> InlineKeyboardMarkup:
    return InlineKeyboardMarkup(inline_keyboard=[line for line in lines if line])


def grid(buttons: list[InlineKeyboardButton], width: int) -> list[list[InlineKeyboardButton]]:
    return [buttons[i : i + width] for i in range(0, len(buttons), width)]


def home(t: T) -> list[InlineKeyboardButton]:
    return [btn(t("b_menu"), "menu", icon="home")]


def main_menu(t: T, admin: bool, pending: int = 0) -> InlineKeyboardMarkup:
    """[pending] — javob kutayotgan so'rovlar: bo'lsa, tugma qizarib sonini ko'rsatadi."""
    requests = t("m_requests") + (f" ({pending})" if pending else "")
    return rows(
        [btn(t("m_children"), "children", style=BLUE, icon="children")],
        [
            btn(t("m_stats"), "statsall", icon="stats"),
            btn(requests, "reqs", style=RED if pending else None, icon="requests"),
        ],
        [btn(t("m_support"), "support", style=GREEN, icon="support")],
        [btn(t("m_lang"), "langpick", icon="lang"), btn(t("m_help"), "help", icon="help")],
        [btn(t("m_admin"), "admin", icon="admin")] if admin else [],
    )


def phone(t: T) -> ReplyKeyboardMarkup:
    button = KeyboardButton(text=t("ask_phone"), request_contact=True, style=GREEN)
    return ReplyKeyboardMarkup(
        keyboard=[[button]], resize_keyboard=True, one_time_keyboard=True
    )


def languages(t: T) -> InlineKeyboardMarkup:
    return rows(
        [btn("🇺🇿 O'zbekcha", "lang", x="uz"), btn("🇷🇺 Русский", "lang", x="ru")],
        home(t),
    )


def child_card(t: T, child_id: str, locked: bool) -> InlineKeyboardMarkup:
    lock = (
        btn(t("b_unlock"), "unlock", child_id, style=GREEN, icon="ok")
        if locked
        else btn(t("b_lock"), "lockpick", child_id, style=RED, icon="lock")
    )
    return rows(
        [
            btn(t("b_stats"), "stats", child_id, "0", BLUE, "stats"),
            btn(t("b_apps"), "apps", child_id, 0, icon="apps"),
        ],
        [
            btn(t("b_sites"), "sites", child_id, icon="sites"),
            btn(t("b_schedule"), "sched", child_id, icon="schedule"),
        ],
        [btn(t("b_location"), "loc", child_id, icon="sites"), lock],
        [
            btn(t("b_all_children"), "children"),
            btn(t("b_refresh"), "child", child_id, icon="refresh"),
        ],
    )


def location(t: T, child_id: str, has_point: bool) -> InlineKeyboardMarkup:
    return rows(
        [btn(t("b_map"), "locmap", child_id, style=BLUE)] if has_point else [],
        [btn(t("b_back"), "child", child_id), btn(t("b_refresh"), "loc", child_id, icon="refresh")],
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
            btn(t("b_allow"), "rule", child_id, f"{app_key}.a", GREEN, "ok"),
        ],
        [btn(t("b_back"), "apps", child_id, 0)],
    )


def time_request(t: T, request_id: str, minutes: int) -> InlineKeyboardMarkup:
    others = [m for m in (15, 60) if m != minutes]
    return rows(
        [btn(t("b_approve", time=t.minutes(minutes)), "ok", request_id, minutes, GREEN, "ok")],
        [btn(t("b_approve", time=t.minutes(m)), "ok", request_id, m) for m in others],
        [btn(t("b_reject"), "no", request_id, style=RED)],
    )

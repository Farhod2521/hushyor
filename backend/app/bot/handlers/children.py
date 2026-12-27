"""Farzandlar, statistika, ilovalar, saytlar, kun tartibi va qulflash."""

from html import escape

from aiogram import F, Router
from aiogram.filters import Command
from aiogram.fsm.context import FSMContext
from aiogram.types import CallbackQuery, InlineKeyboardMarkup, Message
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.child_data import RuleIn, list_apps, list_sites, put_rule
from app.api.v1.children import get_child
from app.api.v1.controls import (
    CommandIn,
    SchedulePatch,
    list_schedules,
    patch_schedule,
    send_command,
)
from app.api.v1.locations import latest
from app.bot import keyboards as kb
from app.bot import views
from app.bot.handlers.login import ask_phone
from app.bot.texts import T
from app.bot.ui import edit
from app.models.schedule import Schedule
from app.models.user import User

router = Router()
# Tugmalar faqat ro'yxatdan o'tganlarda; egalikni get_child tekshiradi.
router.callback_query.filter(lambda _, user: user is not None)

APPS_PER_PAGE = 8
SITES_SHOWN = 20


# --- Ro'yxat va karta ----------------------------------------------------------


async def _children_screen(
    t: T, session: AsyncSession, user: User, title: str, do: str
) -> tuple[str, InlineKeyboardMarkup]:
    children = await views.children_of(session, user.id)
    if not children:
        return t("no_children"), kb.rows(kb.home(t))
    lines = [await views.child_line(t, session, c) for c in children]
    x = "0" if do == "stats" else ""
    buttons = [
        kb.btn(f"{views.face(c)} {c.name}", do, c.id, x, kb.BLUE) for c in children
    ]
    return "\n\n".join([t(title), *lines]), kb.rows(*kb.grid(buttons, 2), kb.home(t))


@router.message(Command("children"))
async def msg_children(
    message: Message, state: FSMContext, t: T, user: User | None, session: AsyncSession
) -> None:
    await state.clear()
    if user is None:
        await ask_phone(message, t)
        return
    text, markup = await _children_screen(t, session, user, "children", "child")
    await message.answer(text, reply_markup=markup)


@router.message(Command("stats"))
async def msg_stats(
    message: Message, state: FSMContext, t: T, user: User | None, session: AsyncSession
) -> None:
    await state.clear()
    if user is None:
        await ask_phone(message, t)
        return
    text, markup = await _children_screen(t, session, user, "stats_pick", "stats")
    await message.answer(text, reply_markup=markup)


@router.callback_query(kb.Cb.filter(F.do == "children"))
async def cb_children(
    query: CallbackQuery, state: FSMContext, t: T, user: User, session: AsyncSession
) -> None:
    await state.clear()
    await edit(query, *await _children_screen(t, session, user, "children", "child"))
    await query.answer()


@router.callback_query(kb.Cb.filter(F.do == "statsall"))
async def cb_stats_all(
    query: CallbackQuery, state: FSMContext, t: T, user: User, session: AsyncSession
) -> None:
    await state.clear()
    await edit(query, *await _children_screen(t, session, user, "stats_pick", "stats"))
    await query.answer()


async def _show_card(
    query: CallbackQuery, t: T, session: AsyncSession, user: User, child_id: str
) -> None:
    child = await get_child(child_id, user, session)
    text, locked = await views.child_card(t, session, child)
    await edit(query, text, kb.child_card(t, child.id, locked))


@router.callback_query(kb.Cb.filter(F.do == "child"))
async def cb_child(
    query: CallbackQuery, callback_data: kb.Cb, t: T, user: User, session: AsyncSession
) -> None:
    await _show_card(query, t, session, user, callback_data.id)
    await query.answer()


@router.callback_query(kb.Cb.filter(F.do == "stats"))
async def cb_stats(
    query: CallbackQuery, callback_data: kb.Cb, t: T, user: User, session: AsyncSession
) -> None:
    child = await get_child(callback_data.id, user, session)
    period = callback_data.x if callback_data.x in ("0", "1", "7") else "0"
    if period == "7":
        text = await views.week_stats(t, session, child)
    else:
        text = await views.day_stats(t, session, child, int(period))
    await edit(query, text, kb.stats(t, child.id, period))
    await query.answer()


# --- Qulflash -------------------------------------------------------------------


@router.callback_query(kb.Cb.filter(F.do == "lockpick"))
async def cb_lock_pick(
    query: CallbackQuery, callback_data: kb.Cb, t: T, user: User, session: AsyncSession
) -> None:
    child = await get_child(callback_data.id, user, session)
    await edit(query, t("lock_pick", name=child.name), kb.lock_durations(t, child.id))
    await query.answer()


@router.callback_query(kb.Cb.filter(F.do.in_({"lock", "unlock"})))
async def cb_lock(
    query: CallbackQuery, callback_data: kb.Cb, t: T, user: User, session: AsyncSession
) -> None:
    child = await get_child(callback_data.id, user, session)
    if callback_data.do == "lock":
        body = CommandIn(type="lock_now", minutes=int(callback_data.x))
    else:
        body = CommandIn(type="unlock")
    await send_command(body, child, user, session)
    await query.answer(t("locked_ok" if callback_data.do == "lock" else "unlocked_ok"))
    await _show_card(query, t, session, user, child.id)


# --- Ilovalar va qoidalar -------------------------------------------------------


@router.callback_query(kb.Cb.filter(F.do == "apps"))
async def cb_apps(
    query: CallbackQuery, callback_data: kb.Cb, t: T, user: User, session: AsyncSession
) -> None:
    child = await get_child(callback_data.id, user, session)
    apps = (await list_apps(child, session)).apps
    back = [kb.btn(t("b_back"), "child", child.id)]
    if not apps:
        await edit(query, t("no_apps"), kb.rows(back))
        await query.answer()
        return
    last = (len(apps) - 1) // APPS_PER_PAGE
    page = min(max(int(callback_data.x or 0), 0), last)
    marks = {"blocked": "⛔️ ", "limited": "⏱ "}
    buttons = []
    for a in apps[page * APPS_PER_PAGE : (page + 1) * APPS_PER_PAGE]:
        text = marks.get(a.mode, "") + a.label[:24]
        if a.seconds_today >= 60:
            text += f" · {t.seconds(a.seconds_today)}"
        buttons.append(kb.btn(text, "app", child.id, views.app_key(a.package_name)))
    pager = []
    if page > 0:
        pager.append(kb.btn("◀️", "apps", child.id, page - 1))
    if last > 0:
        pager.append(kb.btn(f"{page + 1}/{last + 1}", "noop"))
    if page < last:
        pager.append(kb.btn("▶️", "apps", child.id, page + 1))
    await edit(
        query,
        t("apps_title", name=child.name, n=len(apps)),
        kb.rows(*kb.grid(buttons, 1), pager, back),
    )
    await query.answer()


@router.callback_query(kb.Cb.filter(F.do.in_({"app", "rule"})))
async def cb_app(
    query: CallbackQuery, callback_data: kb.Cb, t: T, user: User, session: AsyncSession
) -> None:
    child = await get_child(callback_data.id, user, session)
    key, _, rule = callback_data.x.partition(".")
    app = await views.find_app(session, child, key)
    if app is None:
        await query.answer(t.error("APP_NOT_FOUND"), show_alert=True)
        return
    if callback_data.do == "rule":
        if rule.isdigit():
            body = RuleIn(mode="limited", daily_limit_minutes=int(rule))
        else:
            body = RuleIn(mode="blocked" if rule == "b" else "allowed")
        app = await put_rule(app.package_name, body, child, session)
    text = t(
        "app_title",
        app=app.label,
        name=child.name,
        time=t.seconds(app.seconds_today),
        rule=views.rule_text(t, app),
    )
    await edit(query, text, kb.app_rule(t, child.id, key, app.mode, app.daily_limit_minutes))
    await query.answer(t("saved") if callback_data.do == "rule" else None)


# --- Saytlar --------------------------------------------------------------------


@router.callback_query(kb.Cb.filter(F.do == "sites"))
async def cb_sites(
    query: CallbackQuery, callback_data: kb.Cb, t: T, user: User, session: AsyncSession
) -> None:
    child = await get_child(callback_data.id, user, session)
    sites = (await list_sites(child, session, None)).sites
    lines = [t("sites_title", name=child.name), ""]
    # <code>: havola bo'lib qolmaydi, ota-ona tasodifan ochib yubormaydi.
    lines += [
        f"• <code>{escape(s.domain)}</code> — {t.seconds(s.seconds)}"
        for s in sites[:SITES_SHOWN]
    ]
    if not sites:
        lines.append(t("no_sites"))
    if len(sites) > SITES_SHOWN:
        lines.append(t("and_more", n=len(sites) - SITES_SHOWN))
    await edit(query, "\n".join(lines), kb.rows([kb.btn(t("b_back"), "child", child.id)]))
    await query.answer()


# --- Joylashuv ------------------------------------------------------------------


@router.callback_query(kb.Cb.filter(F.do == "loc"))
async def cb_location(
    query: CallbackQuery, callback_data: kb.Cb, t: T, user: User, session: AsyncSession
) -> None:
    child = await get_child(callback_data.id, user, session)
    text, has_point = await views.location(t, session, user, child)
    await edit(query, text, kb.location(t, child.id, has_point))
    await query.answer()


@router.callback_query(kb.Cb.filter(F.do == "locmap"))
async def cb_location_map(
    query: CallbackQuery, callback_data: kb.Cb, t: T, user: User, session: AsyncSession
) -> None:
    child = await get_child(callback_data.id, user, session)
    point = (await latest(child, session)).point
    if point is None:
        await query.answer(t("loc_none"), show_alert=True)
        return
    if isinstance(query.message, Message):
        await query.message.answer_location(
            latitude=point.lat,
            longitude=point.lon,
            # Telegram 1500 metrgacha qabul qiladi.
            horizontal_accuracy=min(point.accuracy_m or 0, 1500) or None,
        )
    await query.answer()


# --- Kun tartibi ----------------------------------------------------------------


async def _show_schedules(
    query: CallbackQuery, t: T, session: AsyncSession, user: User, child_id: str
) -> None:
    child = await get_child(child_id, user, session)
    items = await list_schedules(child, session)
    buttons = [
        kb.btn(
            f"{'✅' if s.enabled else '⬜️'} {s.title[:24]} · {s.start}–{s.end}",
            "schedset",
            s.id,
            "0" if s.enabled else "1",
            kb.GREEN if s.enabled else None,
        )
        for s in items
    ]
    await edit(
        query,
        t("schedule_title" if items else "no_schedules", name=child.name),
        kb.rows(*kb.grid(buttons, 1), [kb.btn(t("b_back"), "child", child.id)]),
    )


@router.callback_query(kb.Cb.filter(F.do == "sched"))
async def cb_schedules(
    query: CallbackQuery, callback_data: kb.Cb, t: T, user: User, session: AsyncSession
) -> None:
    await _show_schedules(query, t, session, user, callback_data.id)
    await query.answer()


@router.callback_query(kb.Cb.filter(F.do == "schedset"))
async def cb_schedule_set(
    query: CallbackQuery, callback_data: kb.Cb, t: T, user: User, session: AsyncSession
) -> None:
    row = await session.get(Schedule, callback_data.id)
    if row is None:
        await query.answer(t.error("SCHEDULE_NOT_FOUND"), show_alert=True)
        return
    child = await get_child(row.child_id, user, session)
    await patch_schedule(
        SchedulePatch(enabled=callback_data.x == "1"), row, child, user, session
    )
    await _show_schedules(query, t, session, user, child.id)
    await query.answer(t("saved"))


@router.callback_query(kb.Cb.filter(F.do == "noop"))
async def cb_noop(query: CallbackQuery) -> None:
    await query.answer()

"""Ekran matnlari. Ma'lumot ilova ishlatadigan API funksiyalaridan olinadi,
shuning uchun bot va ilova doim bir xil raqamni ko'rsatadi.
"""

import hashlib
from datetime import UTC, datetime, timedelta
from html import escape

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.child_data import (
    CATEGORIES,
    ChildAppOut,
    DashboardOut,
    DeviceStateOut,
    dashboard,
    list_apps,
)
from app.api.v1.locations import latest, visits
from app.bot.texts import T
from app.models.alert import Alert
from app.models.child import Child
from app.models.device import Device
from app.models.usage_daily import UsageDaily
from app.models.user import User
from app.services.controls import TASHKENT, today_local

ONLINE = timedelta(minutes=5)
BAR = 10


def app_key(package: str) -> str:
    """Paket nomi callback'ga sig'maydi (64 bayt), o'rniga qisqa xesh."""
    return hashlib.sha1(package.encode(), usedforsecurity=False).hexdigest()[:10]


def bar(value: int, top: int) -> str:
    filled = round(value / top * BAR) if top else 0
    if value > 0:
        filled = max(1, filled)
    return "▰" * filled + "▱" * (BAR - filled)


def face(child: Child) -> str:
    return "👧" if child.avatar.startswith("girl") else "👦"


def _change(percent: int | None) -> str:
    if not percent:
        return ""
    return f"  📈 +{percent}%" if percent > 0 else f"  📉 −{-percent}%"


def _seen(t: T, last_seen: datetime | None) -> str:
    if last_seen is None:
        return t("never_seen")
    if datetime.now(UTC) - last_seen < ONLINE:
        return t("online")
    return t("seen", ago=t.ago(last_seen))


def _device_lines(t: T, device: DeviceStateOut | None) -> list[str]:
    if device is None:
        return [t("no_device")]
    seen = datetime.fromisoformat(device.last_seen_at) if device.last_seen_at else None
    first = _seen(t, seen)
    if device.battery_level is not None:
        first += "  ·  " + t("battery", level=device.battery_level)
    lines = [first]
    model = " ".join(p for p in (device.manufacturer, device.model) if p)
    if model:
        lines.append(f"📱 {escape(model)}")
    if not device.accessibility:
        lines.append(t("guard_off"))
    if not device.usage_permission:
        lines.append(t("usage_off"))
    return lines


def _top_apps(t: T, d: DashboardOut) -> list[str]:
    if not d.top_apps:
        return ["", t("no_usage")]
    top = d.top_apps[0].seconds
    out = ["", t("top_apps")]
    for a in d.top_apps:
        out.append(f"{bar(a.seconds, top)}  {escape(a.label)} — <b>{t.seconds(a.seconds)}</b>")
    return out


async def children_of(session: AsyncSession, user_id: str) -> list[Child]:
    result = await session.scalars(
        select(Child)
        .where(Child.parent_id == user_id, Child.deleted_at.is_(None))
        .order_by(Child.created_at)
    )
    return list(result)


async def child_line(t: T, session: AsyncSession, child: Child) -> str:
    """Ro'yxatdagi bitta farzand: ism, aloqa va bugungi vaqt."""
    d = await dashboard(child, session, None)
    if d.device is None:
        return f"{face(child)} <b>{escape(child.name)}</b>\n{t('no_device')}"
    seen = d.device.last_seen_at
    status = _seen(t, datetime.fromisoformat(seen) if seen else None)
    if d.locked_until:
        status = t("locked_until", clock=d.locked_until.astimezone(TASHKENT).strftime("%H:%M"))
    total = t("today_total", time=t.seconds(d.screen_time_seconds), change="")
    return f"{face(child)} <b>{escape(child.name)}</b>  {status}\n{total}"


async def child_card(t: T, session: AsyncSession, child: Child) -> tuple[str, bool]:
    """Farzand kartasi va telefon hozir qulflanganmi."""
    d = await dashboard(child, session, None)
    lines = [f"{face(child)} <b>{escape(child.name)}</b>", "", *_device_lines(t, d.device)]
    if d.locked_until:
        clock = d.locked_until.astimezone(TASHKENT).strftime("%H:%M")
        lines += ["", t("locked_until", clock=clock)]
    if d.device is not None:
        change = _change(d.change_percent)
        time = t.seconds(d.screen_time_seconds)
        lines += ["", t("today_total", time=time, change=change), *_top_apps(t, d)]
    return "\n".join(lines), d.locked_until is not None


async def day_stats(t: T, session: AsyncSession, child: Child, days_ago: int) -> str:
    d = await dashboard(child, session, today_local() - timedelta(days=days_ago))
    period = t("day_yesterday" if days_ago else "day_today")
    lines = [
        t("stats_title", name=child.name, period=period),
        "",
        t("total", time=t.seconds(d.screen_time_seconds), change=_change(d.change_percent)),
        t("launches", n=d.launches),
    ]
    totals = {c: sum(getattr(h, c) for h in d.hours) for c in CATEGORIES}
    used = sorted(((s, c) for c, s in totals.items() if s >= 60), reverse=True)
    if used:
        lines += ["", t("by_category")]
        lines += [f"{t(f'cat_{c}')} — <b>{t.seconds(s)}</b>" for s, c in used]
    return "\n".join(lines + _top_apps(t, d))


async def week_stats(t: T, session: AsyncSession, child: Child) -> str:
    today = today_local()
    days = [today - timedelta(days=i) for i in range(6, -1, -1)]
    result = await session.execute(
        select(UsageDaily.day, func.sum(UsageDaily.foreground_seconds))
        .join(Device, Device.id == UsageDaily.device_id)
        .where(
            Device.child_id == child.id,
            Device.status == "active",
            UsageDaily.day.between(days[0], today),
        )
        .group_by(UsageDaily.day)
    )
    totals = {day: int(seconds or 0) for day, seconds in result}
    lines = [t("stats_title", name=child.name, period=t("day_week")), ""]
    if not any(totals.values()):
        return "\n".join([*lines, t("no_usage")])
    names = t("days").split(",")
    top = max(totals.values())
    for day in days:
        seconds = totals.get(day, 0)
        lines.append(
            f"<code>{names[day.weekday()]} {day:%d.%m}</code> {bar(seconds, top)} "
            f"<b>{t.seconds(seconds)}</b>"
        )
    # O'rtacha faqat ma'lumot kelgan kunlar bo'yicha: telefon yangi ulangan bo'lishi mumkin.
    used = [s for s in totals.values() if s > 0]
    lines += [
        "",
        t("total", time=t.seconds(sum(used)), change=""),
        t("average", time=t.seconds(sum(used) // len(used))),
    ]
    return "\n".join(lines)


async def find_app(session: AsyncSession, child: Child, key: str) -> ChildAppOut | None:
    apps = (await list_apps(child, session)).apps
    return next((a for a in apps if app_key(a.package_name) == key), None)


def rule_text(t: T, app: ChildAppOut) -> str:
    if app.mode == "limited" and app.daily_limit_minutes:
        return t("rule_limited", time=t.minutes(app.daily_limit_minutes))
    return t("rule_blocked" if app.mode == "blocked" else "rule_allowed")


def _clock(at: datetime) -> str:
    return at.astimezone(TASHKENT).strftime("%H:%M")


async def location(t: T, session: AsyncSession, user: User, child: Child) -> tuple[str, bool]:
    """Hozirgi joy va bugungi tashriflar; ikkinchi qiymat — nuqta bormi."""
    now = await latest(child, session)
    lines = [t("loc_title", name=child.name), ""]
    if not now.paired:
        return "\n".join([*lines, t("no_device")]), False
    if now.point is None:
        lines.append(t("loc_none"))
    else:
        lines.append(t("loc_at", place=now.place.name) if now.place else t("loc_unknown"))
        lines.append(t("loc_seen", ago=t.ago(now.point.recorded_at)))
    if not now.permission:
        lines += ["", t("loc_off")]
    today = await visits(child, user, session, None)
    if today:
        lines += ["", t("loc_visits")]
        lines += [
            f"• {_clock(v.arrived_at)}–{_clock(v.left_at) if v.left_at else '…'}  "
            f"{escape(v.place_name) if v.place_name else t('loc_other')} · {t.minutes(v.minutes)}"
            for v in today[-10:]
        ]
    return "\n".join(lines), now.point is not None


def alert_text(t: T, alert: Alert, child_name: str) -> str:
    p = alert.payload
    at = alert.occurred_at
    if alert.type == "device_offline":
        at = datetime.fromisoformat(p["last_seen_at"])
    component = p.get("component")
    return t(
        f"al_{alert.type}",
        name=child_name,
        clock=_clock(at),
        place=p.get("place", ""),
        component=t(f"pr_{component}") if component else "",
    )

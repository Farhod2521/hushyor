"""Ota-ona uchun farzand ma'lumotlari: bosh sahifa, ilovalar, ilova qoidasi
(HUSHYOR.md §8.3). Ma'lumot farzandning barcha faol qurilmalaridan yig'iladi.
"""

from datetime import UTC, date, datetime, timedelta
from typing import Annotated, Literal

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, Field, model_validator
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession
from uuid_utils import uuid7

from app.api.v1.children import ChildDep
from app.db.session import get_session
from app.models.app_rule import AppRule
from app.models.device import Device
from app.models.installed_app import InstalledApp
from app.models.site_visit import SiteVisit
from app.models.usage_daily import UsageDaily, UsageHourly
from app.services.alerts import unread_count
from app.services.app_catalog import categorize
from app.services.controls import active_lock, lock_child, today_local

router = APIRouter(prefix="/children", tags=["child-data"])

SESSION = Annotated[AsyncSession, Depends(get_session)]

CATEGORIES = ("social", "games", "video", "education", "other")


async def _device_ids(session: AsyncSession, child_id: str) -> list[str]:
    rows = await session.scalars(
        select(Device.id).where(Device.child_id == child_id, Device.status == "active")
    )
    return list(rows)


async def _apps_meta(
    session: AsyncSession, device_ids: list[str]
) -> dict[str, InstalledApp]:
    """package → ilova (eng so'nggi ko'ringan nusxa)."""
    if not device_ids:
        return {}
    rows = await session.scalars(
        select(InstalledApp)
        .where(InstalledApp.device_id.in_(device_ids))
        .order_by(InstalledApp.last_seen_at)
    )
    return {a.package_name: a for a in rows}


async def _daily_seconds(
    session: AsyncSession, device_ids: list[str], day: date
) -> dict[str, tuple[int, int]]:
    """package → (sekund, ochilishlar soni)."""
    if not device_ids:
        return {}
    rows = await session.execute(
        select(
            UsageDaily.package_name,
            func.sum(UsageDaily.foreground_seconds),
            func.sum(UsageDaily.launches),
        )
        .where(UsageDaily.device_id.in_(device_ids), UsageDaily.day == day)
        .group_by(UsageDaily.package_name)
    )
    return {pkg: (int(sec or 0), int(launches or 0)) for pkg, sec, launches in rows}


# --- Bosh sahifa --------------------------------------------------------------


class HourOut(BaseModel):
    hour: int
    social: int = 0
    games: int = 0
    video: int = 0
    education: int = 0
    other: int = 0


class TopAppOut(BaseModel):
    package_name: str
    label: str
    category: str
    seconds: int
    launches: int = 0
    # Ota-ona qo'ygan qoida: "blocked" | "limited" | None (ruxsat).
    rule_mode: str | None = None
    rule_limit_minutes: int | None = None
    icon_base64: str | None


class DeviceStateOut(BaseModel):
    last_seen_at: str | None
    battery_level: int | None
    usage_permission: bool
    # "Hushyor himoyasi" (maxsus imkoniyatlar): bloklash va saytlar uchun.
    accessibility: bool = False
    battery_unrestricted: bool = False
    manufacturer: str | None = None
    model: str | None = None
    os_version: int | None = None


class DashboardOut(BaseModel):
    day: str
    screen_time_seconds: int
    limit_minutes: int | None
    change_percent: int | None
    # Bugun ilovalar necha marta ochilgani va birinchi ishlatilgan soat.
    launches: int = 0
    first_use_hour: int | None = None
    hours: list[HourOut]
    top_apps: list[TopAppOut]
    new_alerts: int
    device: DeviceStateOut | None
    # "Hozir qulflash" faol bo'lsa, qachongacha.
    locked_until: datetime | None = None


@router.get("/{child_id}/dashboard", response_model=DashboardOut)
async def dashboard(
    child: ChildDep,
    session: SESSION,
    day: Annotated[date | None, Query()] = None,
) -> DashboardOut:
    day = day or today_local()
    device_ids = await _device_ids(session, child.id)
    meta = await _apps_meta(session, device_ids)

    def category(pkg: str) -> str:
        app = meta.get(pkg)
        return app.category if app else categorize(pkg, None)

    hours = [HourOut(hour=h) for h in range(24)]
    if device_ids:
        rows = await session.execute(
            select(UsageHourly.hour, UsageHourly.package_name, func.sum(UsageHourly.seconds))
            .where(UsageHourly.device_id.in_(device_ids), UsageHourly.day == day)
            .group_by(UsageHourly.hour, UsageHourly.package_name)
        )
        for hour, pkg, seconds in rows:
            slot = hours[hour]
            cat = category(pkg)
            setattr(slot, cat, getattr(slot, cat) + int(seconds or 0))

    daily = await _daily_seconds(session, device_ids, day)
    total = sum(sec for sec, _ in daily.values())
    yesterday = await _daily_seconds(session, device_ids, day - timedelta(days=1))
    total_y = sum(sec for sec, _ in yesterday.values())
    change = round((total - total_y) / total_y * 100) if total_y >= 300 else None

    top = sorted(daily.items(), key=lambda kv: kv[1][0], reverse=True)[:5]
    rules = {
        r.package_name: r
        for r in await session.scalars(
            select(AppRule).where(
                AppRule.child_id == child.id,
                AppRule.package_name.in_([pkg for pkg, _ in top]),
            )
        )
    }

    def rule_mode(pkg: str) -> str | None:
        r = rules.get(pkg)
        return r.mode if r and r.mode != "allowed" else None

    top_apps = [
        TopAppOut(
            package_name=pkg,
            label=meta[pkg].label if pkg in meta else pkg.rsplit(".", 1)[-1],
            category=category(pkg),
            seconds=sec,
            launches=launches,
            rule_mode=rule_mode(pkg),
            rule_limit_minutes=rules[pkg].daily_limit_minutes if rule_mode(pkg) else None,
            icon_base64=meta[pkg].icon_base64 if pkg in meta else None,
        )
        for pkg, (sec, launches) in top
        if sec >= 60
    ]
    used_hours = [h.hour for h in hours if h.social + h.games + h.video + h.education + h.other]

    device_state = None
    if device_ids:
        devices = list(
            await session.scalars(select(Device).where(Device.id.in_(device_ids)))
        )
        latest = max(
            devices,
            key=lambda d: d.last_seen_at or datetime.min.replace(tzinfo=UTC),
        )
        device_state = DeviceStateOut(
            last_seen_at=latest.last_seen_at.isoformat() if latest.last_seen_at else None,
            battery_level=latest.battery_level,
            usage_permission=bool(latest.protection.get("usage")),
            accessibility=bool(latest.protection.get("accessibility")),
            battery_unrestricted=bool(latest.protection.get("battery_unrestricted")),
            manufacturer=latest.manufacturer,
            model=latest.model,
            os_version=latest.os_version,
        )

    lock = await active_lock(session, child.id)
    return DashboardOut(
        locked_until=lock.ends_at if lock else None,
        day=day.isoformat(),
        screen_time_seconds=total,
        limit_minutes=None,
        change_percent=change,
        launches=sum(n for _, n in daily.values()),
        first_use_hour=used_hours[0] if used_hours else None,
        hours=hours,
        top_apps=top_apps,
        new_alerts=await unread_count(session, child.id),
        device=device_state,
    )


# --- Statistika (hafta, oy) ----------------------------------------------------

MAX_USAGE_DAYS = 31
TOP_USAGE_APPS = 10


class UsageDayOut(BaseModel):
    day: date
    social: int = 0
    games: int = 0
    video: int = 0
    education: int = 0
    other: int = 0


class UsageAppOut(BaseModel):
    package_name: str
    label: str
    category: str
    seconds: int
    icon_base64: str | None


class UsageOut(BaseModel):
    days: list[UsageDayOut]
    total_seconds: int
    # Shu davrdan oldingi, xuddi shuncha kunlik davr jami.
    previous_seconds: int
    apps: list[UsageAppOut]


@router.get("/{child_id}/usage", response_model=UsageOut)
async def usage(
    child: ChildDep,
    session: SESSION,
    from_: Annotated[date, Query(alias="from")],
    to: Annotated[date, Query()],
) -> UsageOut:
    """Kunlik statistika, ikkala chegara ham kiradi."""
    length = (to - from_).days + 1
    if not 1 <= length <= MAX_USAGE_DAYS:
        raise HTTPException(status_code=422, detail={
            "code": "BAD_RANGE", "message": f"1 kundan {MAX_USAGE_DAYS} kungacha",
        })
    device_ids = await _device_ids(session, child.id)
    days = [UsageDayOut(day=from_ + timedelta(days=i)) for i in range(length)]
    out = UsageOut(days=days, total_seconds=0, previous_seconds=0, apps=[])
    if not device_ids:
        return out
    meta = await _apps_meta(session, device_ids)
    rows = await session.execute(
        select(UsageDaily.day, UsageDaily.package_name, func.sum(UsageDaily.foreground_seconds))
        .where(UsageDaily.device_id.in_(device_ids), UsageDaily.day.between(from_, to))
        .group_by(UsageDaily.day, UsageDaily.package_name)
    )
    by_app: dict[str, int] = {}
    for day, pkg, value in rows:
        seconds = int(value or 0)
        by_app[pkg] = by_app.get(pkg, 0) + seconds
        slot = days[(day - from_).days]
        cat = meta[pkg].category if pkg in meta else categorize(pkg, None)
        setattr(slot, cat, getattr(slot, cat) + seconds)
    out.total_seconds = sum(by_app.values())
    out.previous_seconds = int(
        await session.scalar(
            select(func.sum(UsageDaily.foreground_seconds)).where(
                UsageDaily.device_id.in_(device_ids),
                UsageDaily.day.between(
                    from_ - timedelta(days=length), from_ - timedelta(days=1)
                ),
            )
        )
        or 0
    )
    top = sorted(by_app.items(), key=lambda kv: -kv[1])[:TOP_USAGE_APPS]
    out.apps = [
        UsageAppOut(
            package_name=pkg,
            label=meta[pkg].label if pkg in meta else pkg.rsplit(".", 1)[-1],
            category=meta[pkg].category if pkg in meta else categorize(pkg, None),
            seconds=sec,
            icon_base64=meta[pkg].icon_base64 if pkg in meta else None,
        )
        for pkg, sec in top
        if sec >= 60
    ]
    return out


# --- Ilovalar -----------------------------------------------------------------


class ChildAppOut(BaseModel):
    package_name: str
    label: str
    category: str
    is_gambling: bool
    icon_base64: str | None
    seconds_today: int
    launches_today: int
    mode: str
    daily_limit_minutes: int | None


class ChildAppsOut(BaseModel):
    apps: list[ChildAppOut]
    blocked_attempts: int


@router.get("/{child_id}/apps", response_model=ChildAppsOut)
async def list_apps(child: ChildDep, session: SESSION) -> ChildAppsOut:
    device_ids = await _device_ids(session, child.id)
    meta = await _apps_meta(session, device_ids)
    daily = await _daily_seconds(session, device_ids, today_local())
    rules = {
        r.package_name: r
        for r in await session.scalars(select(AppRule).where(AppRule.child_id == child.id))
    }
    apps = [
        ChildAppOut(
            package_name=a.package_name,
            label=a.label,
            category=a.category,
            is_gambling=a.is_gambling,
            icon_base64=a.icon_base64,
            seconds_today=daily.get(a.package_name, (0, 0))[0],
            launches_today=daily.get(a.package_name, (0, 0))[1],
            mode=rules[a.package_name].mode if a.package_name in rules else "allowed",
            daily_limit_minutes=(
                rules[a.package_name].daily_limit_minutes
                if a.package_name in rules
                else None
            ),
        )
        for a in meta.values()
        if a.removed_at is None
    ]
    apps.sort(key=lambda a: (-a.seconds_today, a.label.lower()))
    return ChildAppsOut(apps=apps, blocked_attempts=0)


class SiteOut(BaseModel):
    domain: str
    visits: int
    seconds: int
    browser: str | None = None
    browser_label: str | None = None
    last_at: datetime | None = None


class ChildSitesOut(BaseModel):
    day: date
    sites: list[SiteOut]


@router.get("/{child_id}/sites", response_model=ChildSitesOut)
async def list_sites(
    child: ChildDep,
    session: SESSION,
    day: Annotated[date | None, Query()] = None,
) -> ChildSitesOut:
    """Farzand shu kuni ochgan saytlar (barcha qurilmalari bo'yicha)."""
    the_day = day or today_local()
    device_ids = await _device_ids(session, child.id)
    if not device_ids:
        return ChildSitesOut(day=the_day, sites=[])
    rows = await session.scalars(
        select(SiteVisit).where(
            SiteVisit.device_id.in_(device_ids), SiteVisit.day == the_day
        )
    )
    meta = await _apps_meta(session, device_ids)
    merged: dict[str, SiteOut] = {}
    for r in rows:
        cur = merged.get(r.domain)
        if cur is None:
            label = meta[r.browser].label if r.browser in meta else None
            merged[r.domain] = SiteOut(
                domain=r.domain,
                visits=r.visits,
                seconds=r.seconds,
                browser=r.browser,
                browser_label=label,
                last_at=r.last_at,
            )
        else:
            cur.visits += r.visits
            cur.seconds += r.seconds
            if r.last_at and (cur.last_at is None or r.last_at > cur.last_at):
                cur.last_at = r.last_at
    sites = sorted(
        merged.values(),
        key=lambda s: (-(s.last_at.timestamp() if s.last_at else 0), s.domain),
    )
    return ChildSitesOut(day=the_day, sites=sites)


class RuleIn(BaseModel):
    mode: Literal["allowed", "blocked", "limited"]
    daily_limit_minutes: int | None = Field(default=None, ge=1, le=1440)
    days: int = Field(default=127, ge=1, le=127)

    @model_validator(mode="after")
    def _limit_required(self) -> "RuleIn":
        if self.mode == "limited" and self.daily_limit_minutes is None:
            raise ValueError("limited rejimida daily_limit_minutes kerak")
        return self


@router.put("/{child_id}/apps/{package_name}/rule", response_model=ChildAppOut)
async def put_rule(
    package_name: str,
    body: RuleIn,
    child: ChildDep,
    session: SESSION,
) -> ChildAppOut:
    device_ids = await _device_ids(session, child.id)
    meta = await _apps_meta(session, device_ids)
    app = meta.get(package_name)
    if app is None:
        raise HTTPException(status_code=404, detail={
            "code": "APP_NOT_FOUND", "message": "Bu ilova farzand qurilmasida yo'q",
        })
    await lock_child(session, child)
    rule = await session.scalar(
        select(AppRule).where(
            AppRule.child_id == child.id, AppRule.package_name == package_name
        )
    )
    if rule is None:
        rule = AppRule(id=str(uuid7()), child_id=child.id, package_name=package_name)
        session.add(rule)
    rule.mode = body.mode
    rule.daily_limit_minutes = body.daily_limit_minutes if body.mode != "allowed" else None
    rule.days = body.days
    child.policy_version += 1
    await session.commit()

    daily = await _daily_seconds(session, device_ids, today_local())
    return ChildAppOut(
        package_name=app.package_name,
        label=app.label,
        category=app.category,
        is_gambling=app.is_gambling,
        icon_base64=app.icon_base64,
        seconds_today=daily.get(package_name, (0, 0))[0],
        launches_today=daily.get(package_name, (0, 0))[1],
        mode=rule.mode,
        daily_limit_minutes=rule.daily_limit_minutes,
    )

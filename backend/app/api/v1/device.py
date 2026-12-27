"""Device API — farzand qurilmaga token bilan (HUSHYOR.md §8.5, §8.6)."""

import secrets
from datetime import UTC, date, datetime, timedelta
from typing import Annotated, Literal

from fastapi import APIRouter, Depends, Header, HTTPException, Request, Response
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pydantic import AwareDatetime, BaseModel, Field
from sqlalchemy import delete, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession
from uuid_utils import uuid7

from app.core.config import settings
from app.core.security import hash_token
from app.db.redis import get_redis
from app.db.session import get_session
from app.models.app_rule import AppRule
from app.models.child import Child
from app.models.device import Device
from app.models.installed_app import InstalledApp
from app.models.schedule import Schedule
from app.models.site_visit import SiteVisit
from app.models.time_request import TimeRequest
from app.models.usage_daily import UsageDaily, UsageHourly
from app.services import alerts, controls
from app.services.app_catalog import categorize, looks_like_gambling
from app.services.bot_queue import push_time_request
from app.services.locations import save_points
from app.services.pairing_store import PairingStore

router = APIRouter(tags=["device"])

bearer = HTTPBearer(auto_error=False)
SESSION = Annotated[AsyncSession, Depends(get_session)]


async def current_device(
    creds: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer)],
    session: SESSION,
) -> Device:
    """Device Bearer tokeni → Device (§6.5)."""
    if creds is None:
        raise HTTPException(status_code=401, detail={
            "code": "UNAUTHORIZED", "message": "Token yo'q",
        })
    device = await session.scalar(
        select(Device).where(
            Device.token_hash == hash_token(creds.credentials),
            Device.status == "active",
        )
    )
    if device is None:
        raise HTTPException(status_code=401, detail={
            "code": "TOKEN_INVALID", "message": "Qurilma tokeni yaroqsiz",
        })
    return device


CurrentDevice = Annotated[Device, Depends(current_device)]


class PairRequest(BaseModel):
    code: str = Field(min_length=6, max_length=6, pattern="^[0-9]+$")
    manufacturer: str | None = Field(default=None, max_length=64)
    model: str | None = Field(default=None, max_length=64)
    os_version: int | None = None
    app_version: str | None = Field(default=None, max_length=32)


class PairResponse(BaseModel):
    device_id: str
    device_token: str
    child: dict[str, str]


@router.post("/devices/pair", response_model=PairResponse)
async def pair(
    body: PairRequest,
    request: Request,
    session: SESSION,
) -> PairResponse:
    """Tokensiz: kodni tekshiradi, qurilmani ro'yxatga oladi (§10)."""
    client_ip = request.client.host if request.client else "unknown"
    redis = get_redis()
    store = PairingStore(redis)

    if not await store.ip_allowed(client_ip):
        raise HTTPException(status_code=429, detail={
            "code": "RATE_LIMITED", "message": "Ko'p urinish, biroz kutib turing",
        })

    child_id = await store.consume(body.code)
    if child_id is None:
        await store.register_failed_attempt(body.code)
        raise HTTPException(status_code=404, detail={
            "code": "CODE_INVALID", "message": "Kod noto'g'ri yoki muddati o'tgan",
        })

    child = await session.get(Child, child_id)
    if child is None or child.deleted_at is not None:
        raise HTTPException(status_code=404, detail={
            "code": "CODE_INVALID", "message": "Kod noto'g'ri yoki muddati o'tgan",
        })

    device_token = secrets.token_urlsafe(32)
    device = Device(
        id=str(uuid7()),
        child_id=child.id,
        token_hash=hash_token(device_token),
        manufacturer=body.manufacturer,
        model=body.model,
        os_version=body.os_version,
        app_version=body.app_version,
        last_seen_at=datetime.now(UTC),
    )
    session.add(device)
    child.policy_version += 1
    await session.commit()

    return PairResponse(
        device_id=device.id,
        device_token=device_token,
        child={"id": child.id, "name": child.name},
    )


# --- Qurilma ma'lumotlari (§8.5) -------------------------------------------

MAX_APPS = 600
MAX_ICON_CHARS = 24_000  # ~16 KB PNG


class HeartbeatIn(BaseModel):
    battery_level: int | None = Field(default=None, ge=0, le=100)
    is_charging: bool | None = None
    protection: dict[str, bool] | None = None
    app_version: str | None = Field(default=None, max_length=32)


class HeartbeatOut(BaseModel):
    server_time: str
    policy_version: int


@router.post("/device/heartbeat", response_model=HeartbeatOut)
async def heartbeat(
    body: HeartbeatIn,
    device: CurrentDevice,
    session: SESSION,
) -> HeartbeatOut:
    device.last_seen_at = datetime.now(UTC)
    if body.battery_level is not None:
        device.battery_level = body.battery_level
    if body.is_charging is not None:
        device.is_charging = body.is_charging
    if body.app_version:
        device.app_version = body.app_version
    child = await session.get(Child, device.child_id)
    created: list[tuple[str, str | None]] = []
    if body.protection is not None:
        before = device.protection
        device.protection = {**before, **body.protection}
        for component in alerts.WATCHED_PROTECTION:
            if child and before.get(component) and not device.protection.get(component):
                created.append((
                    "protection_disabled",
                    await alerts.create_alert(
                        session, child, "protection_disabled", {"component": component}
                    ),
                ))
    await session.commit()
    await alerts.deliver(created)
    return HeartbeatOut(
        server_time=datetime.now(UTC).isoformat(),
        policy_version=child.policy_version if child else 1,
    )


async def lock_device(session: AsyncSession, device: Device) -> None:
    """Bir qurilmadan bir vaqtda kelgan sinxronlashlarni navbatga qo'yadi."""
    await session.execute(
        select(Device.id).where(Device.id == device.id).with_for_update()
    )


class AppIn(BaseModel):
    package_name: str = Field(min_length=1, max_length=128)
    label: str = Field(min_length=1, max_length=128)
    android_category: int | None = None
    icon_base64: str | None = Field(default=None, max_length=MAX_ICON_CHARS)


class AppsIn(BaseModel):
    apps: list[AppIn] = Field(max_length=MAX_APPS)


@router.put("/device/apps", status_code=204)
async def put_apps(body: AppsIn, device: CurrentDevice, session: SESSION) -> None:
    """O'rnatilgan ilovalarning to'liq ro'yxati: yo'qlari `removed_at` oladi."""
    await lock_device(session, device)
    now = datetime.now(UTC)
    existing = {
        a.package_name: a
        for a in (
            await session.scalars(
                select(InstalledApp).where(InstalledApp.device_id == device.id)
            )
        )
    }
    seen: set[str] = set()
    for item in body.apps:
        if item.package_name in seen:
            continue
        seen.add(item.package_name)
        app = existing.get(item.package_name)
        if app is None:
            app = InstalledApp(device_id=device.id, package_name=item.package_name)
            session.add(app)
        app.label = item.label.strip()
        app.category = categorize(item.package_name, item.android_category)
        app.is_gambling = looks_like_gambling(item.package_name, item.label)
        app.last_seen_at = now
        app.removed_at = None
        if item.icon_base64:
            app.icon_base64 = item.icon_base64
    for pkg, app in existing.items():
        if pkg not in seen and app.removed_at is None:
            app.removed_at = now
    device.last_seen_at = now
    await session.commit()


class UsageItem(BaseModel):
    package_name: str = Field(min_length=1, max_length=128)
    foreground_seconds: int = Field(ge=0, le=86_400)
    launches: int = Field(default=0, ge=0, le=100_000)


class HourItem(BaseModel):
    hour: int = Field(ge=0, le=23)
    package_name: str = Field(min_length=1, max_length=128)
    seconds: int = Field(ge=0, le=3_600)


class UsageIn(BaseModel):
    day: date
    items: list[UsageItem] = Field(max_length=MAX_APPS)
    hours: list[HourItem] = Field(default_factory=list, max_length=MAX_APPS * 24)


@router.post("/device/usage", status_code=204)
async def post_usage(body: UsageIn, device: CurrentDevice, session: SESSION) -> None:
    """Kunning to'liq yig'indisi: shu kun uchun eski qiymatlar almashtiriladi."""
    today = datetime.now(UTC).date()
    if abs((body.day - today).days) > 2:
        raise HTTPException(status_code=422, detail={
            "code": "BAD_DAY", "message": "Faqat oxirgi kunlar uchun yuboriladi",
        })
    await lock_device(session, device)
    items = [i for i in body.items if i.foreground_seconds > 0]
    if items:
        stmt = insert(UsageDaily).values([
            {
                "device_id": device.id,
                "day": body.day,
                "package_name": i.package_name,
                "foreground_seconds": i.foreground_seconds,
                "launches": i.launches,
            }
            for i in items
        ])
        await session.execute(
            stmt.on_conflict_do_update(
                index_elements=["device_id", "day", "package_name"],
                set_={
                    "foreground_seconds": stmt.excluded.foreground_seconds,
                    "launches": stmt.excluded.launches,
                    "updated_at": datetime.now(UTC),
                },
            )
        )
    # Soatlik ma'lumot kichik: shu kunnikini o'chirib, qayta yozamiz.
    await session.execute(
        delete(UsageHourly).where(
            UsageHourly.device_id == device.id, UsageHourly.day == body.day
        )
    )
    hours = [h for h in body.hours if h.seconds > 0]
    if hours:
        await session.execute(
            insert(UsageHourly).values([
                {
                    "device_id": device.id,
                    "day": body.day,
                    "hour": h.hour,
                    "package_name": h.package_name,
                    "seconds": h.seconds,
                }
                for h in hours
            ]).on_conflict_do_nothing()
        )
    device.last_seen_at = datetime.now(UTC)
    await session.commit()


# --- Saytlar ---------------------------------------------------------------------

MAX_SITES = 500
DOMAIN_RE = r"^[a-z0-9.-]{1,253}$"


class SiteItem(BaseModel):
    domain: str = Field(pattern=DOMAIN_RE)
    visits: int = Field(default=0, ge=0, le=100_000)
    seconds: int = Field(default=0, ge=0, le=86_400)
    browser: str | None = Field(default=None, max_length=128)
    first_at: datetime | None = None
    last_at: datetime | None = None


class SitesIn(BaseModel):
    day: date
    items: list[SiteItem] = Field(max_length=MAX_SITES)


@router.post("/device/sites", status_code=204)
async def post_sites(body: SitesIn, device: CurrentDevice, session: SESSION) -> None:
    """Brauzerda ochilgan saytlar: kunning to'liq ro'yxati (upsert)."""
    today = datetime.now(UTC).date()
    if abs((body.day - today).days) > 2:
        raise HTTPException(status_code=422, detail={
            "code": "BAD_DAY", "message": "Faqat oxirgi kunlar uchun yuboriladi",
        })
    await lock_device(session, device)
    if body.items:
        stmt = insert(SiteVisit).values([
            {
                "device_id": device.id,
                "day": body.day,
                "domain": i.domain,
                "visits": i.visits,
                "seconds": i.seconds,
                "browser": i.browser,
                "first_at": i.first_at,
                "last_at": i.last_at,
            }
            for i in body.items
        ])
        await session.execute(
            stmt.on_conflict_do_update(
                index_elements=["device_id", "day", "domain"],
                set_={
                    "visits": stmt.excluded.visits,
                    "seconds": stmt.excluded.seconds,
                    "browser": stmt.excluded.browser,
                    "first_at": stmt.excluded.first_at,
                    "last_at": stmt.excluded.last_at,
                    "updated_at": datetime.now(UTC),
                },
            )
        )
    device.last_seen_at = datetime.now(UTC)
    await session.commit()


# --- Joylashuv va hodisalar --------------------------------------------------------


class LocationPoint(BaseModel):
    recorded_at: AwareDatetime
    lat: float = Field(ge=-90, le=90)
    lon: float = Field(ge=-180, le=180)
    accuracy_m: float | None = Field(default=None, ge=0, le=100_000)
    speed_mps: float | None = Field(default=None, ge=0, le=1_000)
    battery: int | None = Field(default=None, ge=0, le=100)


class LocationsIn(BaseModel):
    points: list[LocationPoint] = Field(min_length=1, max_length=500)


@router.post("/device/locations", status_code=204)
async def post_locations(body: LocationsIn, device: CurrentDevice, session: SESSION) -> None:
    now = datetime.now(UTC)
    oldest = now - timedelta(days=settings.location_retention_days)
    # Soati noto'g'ri telefonning kelajakdagi nuqtasi "oxirgi joy"ni buzmasin.
    points = [p for p in body.points if oldest < p.recorded_at < now + timedelta(minutes=5)]
    child = await session.get(Child, device.child_id)
    if child is None or not points:
        return
    await lock_device(session, device)
    device.last_seen_at = now
    await save_points(session, device, child, points)


class EventIn(BaseModel):
    type: Literal["limit_reached"]
    occurred_at: AwareDatetime
    package_name: str = Field(min_length=1, max_length=128)


class EventsIn(BaseModel):
    events: list[EventIn] = Field(max_length=200)


@router.post("/device/events", status_code=204)
async def post_events(body: EventsIn, device: CurrentDevice, session: SESSION) -> None:
    """Limit tugashi: har ilova uchun kuniga bitta signal."""
    child = await session.get(Child, device.child_id)
    if child is None:
        return
    now = datetime.now(UTC)
    for e in body.events:
        if abs(now - e.occurred_at) > timedelta(days=2):
            continue
        label = await session.scalar(
            select(InstalledApp.label).where(
                InstalledApp.device_id == device.id,
                InstalledApp.package_name == e.package_name,
            )
        )
        day = e.occurred_at.astimezone(controls.TASHKENT).date()
        await alerts.create_alert(
            session,
            child,
            e.type,
            {"package": e.package_name, "label": label or e.package_name},
            occurred_at=e.occurred_at,
            dedupe_key=f"limit:{child.id}:{day}:{e.package_name}",
        )
    await session.commit()


# --- Qoidalar (§8.6) ------------------------------------------------------------


class PolicyApp(BaseModel):
    package: str
    mode: str
    daily_limit_minutes: int | None = None
    days: int = 127


class PolicyChild(BaseModel):
    name: str
    avatar: str


class PolicySchedule(BaseModel):
    kind: str
    title: str
    start: str
    end: str
    days: int
    allowed_packages: list[str]


class PolicyOverride(BaseModel):
    kind: str
    package: str | None = None
    minutes: int | None = None
    starts_at: datetime
    ends_at: datetime


class PolicyOut(BaseModel):
    version: int
    timezone: str = "Asia/Tashkent"
    # Farzand telefonidagi bosh sahifa uchun: ota-ona qo'ygan ism va avatar.
    child: PolicyChild | None = None
    apps: list[PolicyApp]
    schedules: list[PolicySchedule] = []
    # Tasdiqlangan qo'shimcha vaqt va "hozir qulflash". Muddati tugaganini
    # qurilma `ends_at` bo'yicha o'zi aniqlaydi (internet bo'lmasa ham).
    overrides: list[PolicyOverride] = []


@router.get("/device/policy", response_model=PolicyOut)
async def get_policy(
    device: CurrentDevice,
    session: SESSION,
    response: Response,
    if_none_match: Annotated[str | None, Header()] = None,
) -> PolicyOut | Response:
    """Qurilmaga qo'llanadigan qoidalar. Versiya o'zgarmagan bo'lsa 304."""
    child = await session.get(Child, device.child_id)
    if child is None:
        raise HTTPException(status_code=404, detail={
            "code": "CHILD_NOT_FOUND", "message": "Farzand topilmadi",
        })
    # "d" — javobga jadval va override'lar qo'shilgan; eski nusxalar qayta olinadi.
    etag = f'"d{child.policy_version}"'
    if if_none_match == etag:
        return Response(status_code=304, headers={"ETag": etag})
    rules = await session.scalars(
        select(AppRule).where(AppRule.child_id == child.id, AppRule.mode != "allowed")
    )
    schedules = await session.scalars(
        select(Schedule).where(Schedule.child_id == child.id, Schedule.enabled.is_(True))
    )
    overrides = await controls.active_overrides(session, child.id)
    response.headers["ETag"] = etag
    return PolicyOut(
        version=child.policy_version,
        child=PolicyChild(name=child.name, avatar=child.avatar),
        apps=[
            PolicyApp(
                package=r.package_name,
                mode=r.mode,
                daily_limit_minutes=r.daily_limit_minutes,
                days=r.days,
            )
            for r in rules
        ],
        schedules=[
            PolicySchedule(
                kind=s.kind,
                title=s.title,
                start=s.start_local.strftime("%H:%M"),
                end=s.end_local.strftime("%H:%M"),
                days=s.days,
                allowed_packages=s.allowed_packages,
            )
            for s in schedules
        ],
        overrides=[
            PolicyOverride(
                kind=o.kind,
                package=o.package_name,
                minutes=o.minutes,
                starts_at=o.starts_at,
                ends_at=o.ends_at,
            )
            for o in overrides
        ],
    )


# --- Qo'shimcha vaqt so'rovi (§8.5) -----------------------------------------------


class TimeRequestIn(BaseModel):
    package_name: str | None = Field(default=None, min_length=1, max_length=128)
    minutes: int = Field(ge=5, le=120)


class DeviceTimeRequestOut(BaseModel):
    id: str
    package_name: str | None
    minutes: int
    status: str
    approved_minutes: int | None
    created_at: datetime


def _request_out(r: TimeRequest) -> DeviceTimeRequestOut:
    return DeviceTimeRequestOut(
        id=r.id,
        package_name=r.package_name,
        minutes=r.minutes,
        status=controls.effective_status(r),
        approved_minutes=r.approved_minutes,
        created_at=r.created_at,
    )


@router.post("/device/time-requests", response_model=DeviceTimeRequestOut, status_code=201)
async def create_time_request(
    body: TimeRequestIn, device: CurrentDevice, session: SESSION
) -> DeviceTimeRequestOut:
    """"+vaqt" so'rovi. Shu ilova uchun kutilayotgan so'rov bo'lsa, o'sha qaytadi."""
    child = await session.get(Child, device.child_id, with_for_update=True)
    if child is None or child.deleted_at is not None:
        raise HTTPException(status_code=404, detail={
            "code": "CHILD_NOT_FOUND", "message": "Farzand topilmadi",
        })
    if body.package_name is not None:
        app = await session.scalar(
            select(InstalledApp.id).where(
                InstalledApp.device_id == device.id,
                InstalledApp.package_name == body.package_name,
            )
        )
        if app is None:
            raise HTTPException(status_code=404, detail={
                "code": "APP_NOT_FOUND", "message": "Bu ilova qurilmada yo'q",
            })
        mode = await session.scalar(
            select(AppRule.mode).where(
                AppRule.child_id == child.id, AppRule.package_name == body.package_name
            )
        )
        if mode == "blocked":
            raise HTTPException(status_code=409, detail={
                "code": "APP_BLOCKED", "message": "Bu ilova butunlay bloklangan",
            })
    pending = await controls.pending_requests(session, [child.id])
    for existing in pending:
        if existing.package_name == body.package_name:
            return _request_out(existing)
    req = TimeRequest(
        id=str(uuid7()),
        child_id=child.id,
        device_id=device.id,
        package_name=body.package_name,
        minutes=body.minutes,
        status="pending",
        created_at=datetime.now(UTC),
    )
    session.add(req)
    await session.commit()
    await push_time_request(get_redis(), req.id)
    return _request_out(req)


@router.get("/device/time-requests", response_model=list[DeviceTimeRequestOut])
async def list_time_requests(
    device: CurrentDevice, session: SESSION
) -> list[DeviceTimeRequestOut]:
    """Shu farzandning bugungi so'rovlari, yangisi birinchi."""
    rows = await session.scalars(
        select(TimeRequest)
        .where(
            TimeRequest.child_id == device.child_id,
            TimeRequest.created_at >= controls.day_start(controls.today_local()),
        )
        .order_by(TimeRequest.created_at.desc())
        .limit(20)
    )
    return [_request_out(r) for r in rows]

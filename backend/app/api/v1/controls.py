"""Ota-ona boshqaruvi: kun tartibi, "hozir qulflash" va vaqt so'rovlari
(HUSHYOR.md §8.3, §8.4).
"""

from datetime import UTC, datetime, time
from typing import Annotated, Literal

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, Field, StringConstraints
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession
from uuid_utils import uuid7

from app.api.deps import CurrentUser
from app.api.v1.children import ChildDep
from app.core.entitlements import limits_for
from app.db.session import get_session
from app.models.child import Child
from app.models.device import Device
from app.models.installed_app import InstalledApp
from app.models.schedule import Schedule
from app.models.time_request import TimeRequest
from app.services import controls

router = APIRouter(tags=["controls"])

SESSION = Annotated[AsyncSession, Depends(get_session)]

MAX_SCHEDULES = 20
DEFAULT_LOCK_MINUTES = 60


def _error(status: int, code: str, message: str) -> HTTPException:
    return HTTPException(status_code=status, detail={"code": code, "message": message})


# --- Kun tartibi ----------------------------------------------------------------

HHMM = Annotated[str, StringConstraints(pattern=r"^([01]\d|2[0-3]):[0-5]\d$")]
Title = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=64)]
Package = Annotated[str, StringConstraints(min_length=1, max_length=128)]
Kind = Literal["sleep", "school", "family", "custom"]


class ScheduleIn(BaseModel):
    kind: Kind
    title: Title
    start: HHMM
    # start'dan kichik bo'lsa, vaqt yarim tundan o'tadi (22:00–07:00).
    end: HHMM
    days: int = Field(default=127, ge=1, le=127)
    enabled: bool = True
    allowed_packages: list[Package] = Field(default_factory=list, max_length=100)


class SchedulePatch(BaseModel):
    title: Title | None = None
    start: HHMM | None = None
    end: HHMM | None = None
    days: int | None = Field(default=None, ge=1, le=127)
    enabled: bool | None = None
    allowed_packages: list[Package] | None = Field(default=None, max_length=100)


class ScheduleOut(BaseModel):
    id: str
    kind: str
    title: str
    start: str
    end: str
    days: int
    enabled: bool
    allowed_packages: list[str]


def _schedule_out(s: Schedule) -> ScheduleOut:
    return ScheduleOut(
        id=s.id,
        kind=s.kind,
        title=s.title,
        start=s.start_local.strftime("%H:%M"),
        end=s.end_local.strftime("%H:%M"),
        days=s.days,
        enabled=s.enabled,
        allowed_packages=s.allowed_packages,
    )


def _check_range(start: time, end: time) -> None:
    if start == end:
        raise _error(422, "BAD_TIME_RANGE", "Boshlanish va tugash vaqti bir xil")


def _check_plan(user: CurrentUser) -> None:
    if not limits_for(user.plan).schedules:
        raise _error(403, "PREMIUM_REQUIRED", "Kun tartibi Premium tarifda")


async def _get_schedule(schedule_id: str, child: ChildDep, session: SESSION) -> Schedule:
    row = await session.get(Schedule, schedule_id)
    if row is None or row.child_id != child.id:
        raise _error(404, "SCHEDULE_NOT_FOUND", "Jadval topilmadi")
    return row


ScheduleDep = Annotated[Schedule, Depends(_get_schedule)]


@router.get("/children/{child_id}/schedules", response_model=list[ScheduleOut])
async def list_schedules(child: ChildDep, session: SESSION) -> list[ScheduleOut]:
    rows = await session.scalars(
        select(Schedule)
        .where(Schedule.child_id == child.id)
        .order_by(Schedule.start_local, Schedule.id)
    )
    return [_schedule_out(s) for s in rows]


@router.post("/children/{child_id}/schedules", response_model=ScheduleOut, status_code=201)
async def create_schedule(
    body: ScheduleIn, child: ChildDep, user: CurrentUser, session: SESSION
) -> ScheduleOut:
    _check_plan(user)
    start, end = time.fromisoformat(body.start), time.fromisoformat(body.end)
    _check_range(start, end)
    await controls.lock_child(session, child)
    count = await session.scalar(
        select(func.count()).select_from(Schedule).where(Schedule.child_id == child.id)
    )
    if (count or 0) >= MAX_SCHEDULES:
        raise _error(409, "SCHEDULES_LIMIT_REACHED", f"Ko'pi bilan {MAX_SCHEDULES} ta jadval")
    row = Schedule(
        id=str(uuid7()),
        child_id=child.id,
        kind=body.kind,
        title=body.title,
        start_local=start,
        end_local=end,
        days=body.days,
        enabled=body.enabled,
        allowed_packages=body.allowed_packages,
    )
    session.add(row)
    child.policy_version += 1
    await session.commit()
    return _schedule_out(row)


@router.patch("/children/{child_id}/schedules/{schedule_id}", response_model=ScheduleOut)
async def patch_schedule(
    body: SchedulePatch, row: ScheduleDep, child: ChildDep, user: CurrentUser, session: SESSION
) -> ScheduleOut:
    _check_plan(user)
    await controls.lock_child(session, child)
    if body.title is not None:
        row.title = body.title
    if body.start is not None:
        row.start_local = time.fromisoformat(body.start)
    if body.end is not None:
        row.end_local = time.fromisoformat(body.end)
    _check_range(row.start_local, row.end_local)
    if body.days is not None:
        row.days = body.days
    if body.enabled is not None:
        row.enabled = body.enabled
    if body.allowed_packages is not None:
        row.allowed_packages = body.allowed_packages
    child.policy_version += 1
    out = _schedule_out(row)
    await session.commit()
    return out


@router.delete("/children/{child_id}/schedules/{schedule_id}", status_code=204)
async def delete_schedule(row: ScheduleDep, child: ChildDep, session: SESSION) -> None:
    await controls.lock_child(session, child)
    await session.delete(row)
    child.policy_version += 1
    await session.commit()


# --- Hozir qulflash ---------------------------------------------------------------


class CommandIn(BaseModel):
    type: Literal["lock_now", "unlock"]
    # Faqat lock_now uchun; berilmasa — 60 daqiqa.
    minutes: int | None = Field(default=None, ge=1, le=1440)


class CommandOut(BaseModel):
    locked_until: datetime | None


@router.post("/children/{child_id}/commands", response_model=CommandOut)
async def send_command(
    body: CommandIn, child: ChildDep, user: CurrentUser, session: SESSION
) -> CommandOut:
    """Qulf policy orqali yetib boradi: qurilma uni keyingi yangilanishda oladi."""
    minutes = None
    if body.type == "lock_now":
        device = await session.scalar(
            select(Device.id)
            .where(Device.child_id == child.id, Device.status == "active")
            .limit(1)
        )
        if device is None:
            raise _error(409, "NO_DEVICE", "Farzandga telefon ulanmagan")
        minutes = body.minutes or DEFAULT_LOCK_MINUTES
    return CommandOut(locked_until=await controls.set_lock(session, child, user.id, minutes))


# --- Vaqt so'rovlari ----------------------------------------------------------------


class TimeRequestOut(BaseModel):
    id: str
    child_id: str
    child_name: str
    package_name: str | None
    app_label: str | None
    icon_base64: str | None
    minutes: int
    status: str
    approved_minutes: int | None
    created_at: datetime


class ApproveIn(BaseModel):
    # Berilmasa — farzand so'ragan daqiqa.
    minutes: int | None = Field(default=None, ge=5, le=240)


async def _requests_out(
    session: AsyncSession, requests: list[TimeRequest], children: dict[str, Child]
) -> list[TimeRequestOut]:
    packages = {r.package_name for r in requests if r.package_name}
    apps: dict[tuple[str, str], InstalledApp] = {}
    if packages:
        rows = await session.execute(
            select(Device.child_id, InstalledApp)
            .join(Device, Device.id == InstalledApp.device_id)
            .where(Device.child_id.in_(children), InstalledApp.package_name.in_(packages))
            .order_by(InstalledApp.last_seen_at)
        )
        apps = {(child_id, app.package_name): app for child_id, app in rows}
    out = []
    for r in requests:
        app = apps.get((r.child_id, r.package_name)) if r.package_name else None
        out.append(
            TimeRequestOut(
                id=r.id,
                child_id=r.child_id,
                child_name=children[r.child_id].name,
                package_name=r.package_name,
                app_label=app.label if app else r.package_name,
                icon_base64=app.icon_base64 if app else None,
                minutes=r.minutes,
                status=controls.effective_status(r),
                approved_minutes=r.approved_minutes,
                created_at=r.created_at,
            )
        )
    return out


@router.get("/time-requests", response_model=list[TimeRequestOut])
async def list_requests(
    user: CurrentUser,
    session: SESSION,
    status: Annotated[Literal["pending"], Query()] = "pending",
) -> list[TimeRequestOut]:
    """Barcha farzandlarning javob kutayotgan so'rovlari."""
    rows = await session.scalars(
        select(Child).where(Child.parent_id == user.id, Child.deleted_at.is_(None))
    )
    children = {c.id: c for c in rows}
    requests = await controls.pending_requests(session, list(children))
    return await _requests_out(session, requests, children)


async def _decide(
    request_id: str, user: CurrentUser, session: AsyncSession
) -> tuple[TimeRequest, Child]:
    """Egalikni tekshiradi, farzandni band qiladi va so'rov hali ochiqligini aniqlaydi."""
    req = await session.get(TimeRequest, request_id)
    child = await session.get(Child, req.child_id) if req else None
    if (
        req is None
        or child is None
        or child.parent_id != user.id
        or child.deleted_at is not None
    ):
        raise _error(404, "REQUEST_NOT_FOUND", "So'rov topilmadi")
    await controls.lock_child(session, child)
    await session.refresh(req)
    status = controls.effective_status(req)
    if status == "expired":
        raise _error(409, "REQUEST_EXPIRED", "So'rov muddati o'tgan")
    if status != "pending":
        raise _error(409, "REQUEST_DECIDED", "So'rovga javob berilgan")
    req.decided_at = datetime.now(UTC)
    return req, child


@router.post("/time-requests/{request_id}/approve", response_model=TimeRequestOut)
async def approve_request(
    request_id: str, body: ApproveIn, user: CurrentUser, session: SESSION
) -> TimeRequestOut:
    req, child = await _decide(request_id, user, session)
    req.status = "approved"
    req.approved_minutes = body.minutes or req.minutes
    controls.grant_extra_time(session, child, user.id, req.package_name, req.approved_minutes)
    await session.commit()
    return (await _requests_out(session, [req], {child.id: child}))[0]


@router.post("/time-requests/{request_id}/reject", response_model=TimeRequestOut)
async def reject_request(
    request_id: str, user: CurrentUser, session: SESSION
) -> TimeRequestOut:
    req, child = await _decide(request_id, user, session)
    req.status = "rejected"
    await session.commit()
    return (await _requests_out(session, [req], {child.id: child}))[0]

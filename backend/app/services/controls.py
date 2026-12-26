"""Cheklovlar mantig'i: vaqt so'rovlari, qo'shimcha vaqt va qulflash (§7, §8.4)."""

from collections.abc import Sequence
from datetime import UTC, date, datetime, time, timedelta, timezone

from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession
from uuid_utils import uuid7

from app.models.child import Child
from app.models.time_request import Override, TimeRequest

# O'zbekiston: UTC+5, yozgi vaqt yo'q.
TASHKENT = timezone(timedelta(hours=5))

# Ota-ona shu vaqt ichida javob bermasa, so'rov eskiradi (§6.7).
REQUEST_TTL = timedelta(minutes=30)


def today_local() -> date:
    return datetime.now(TASHKENT).date()


def day_start(day: date) -> datetime:
    """Toshkent bo'yicha kun boshi."""
    return datetime.combine(day, time.min, tzinfo=TASHKENT)


async def lock_child(session: AsyncSession, child: Child) -> None:
    """Farzand qatorini tranzaksiya oxirigacha band qiladi.

    `policy_version` bir vaqtdagi ikki o'zgarishda ham aniq oshadi, bitta so'rov
    esa ikki marta tasdiqlanmaydi.
    """
    await session.refresh(child, with_for_update=True)


async def active_overrides(session: AsyncSession, child_id: str) -> list[Override]:
    rows = await session.scalars(
        select(Override)
        .where(Override.child_id == child_id, Override.ends_at > datetime.now(UTC))
        .order_by(Override.starts_at)
    )
    return list(rows)


async def active_lock(session: AsyncSession, child_id: str) -> Override | None:
    locks = [o for o in await active_overrides(session, child_id) if o.kind == "lock"]
    return max(locks, key=lambda o: o.ends_at, default=None)


async def set_lock(
    session: AsyncSession, child: Child, user_id: str, minutes: int | None
) -> datetime | None:
    """Oldingi qulfni bekor qiladi; [minutes] berilsa, yangisini qo'yadi."""
    await lock_child(session, child)
    now = datetime.now(UTC)
    await session.execute(
        update(Override)
        .where(Override.child_id == child.id, Override.kind == "lock", Override.ends_at > now)
        .values(ends_at=now)
    )
    ends_at = None
    if minutes is not None:
        ends_at = now + timedelta(minutes=minutes)
        session.add(
            Override(
                id=str(uuid7()),
                child_id=child.id,
                kind="lock",
                minutes=minutes,
                starts_at=now,
                ends_at=ends_at,
                created_by_user_id=user_id,
            )
        )
    child.policy_version += 1
    await session.commit()
    return ends_at


def grant_extra_time(
    session: AsyncSession, child: Child, user_id: str, package: str | None, minutes: int
) -> None:
    """Qo'shimcha vaqt: bugungi limitga qo'shiladi va shu daqiqalar davomida
    kun tartibi ham to'smaydi. Shuning uchun ikkalasidan kechrog'igacha saqlanadi.
    """
    now = datetime.now(UTC)
    midnight = day_start(today_local() + timedelta(days=1))
    session.add(
        Override(
            id=str(uuid7()),
            child_id=child.id,
            kind="extra_time",
            package_name=package,
            minutes=minutes,
            starts_at=now,
            ends_at=max(midnight, now + timedelta(minutes=minutes)),
            created_by_user_id=user_id,
        )
    )
    child.policy_version += 1


def effective_status(req: TimeRequest) -> str:
    """Eskirgan, lekin fon vazifasi hali belgilamagan so'rov ham `expired`."""
    if req.status == "pending" and req.created_at <= datetime.now(UTC) - REQUEST_TTL:
        return "expired"
    return req.status


async def pending_requests(
    session: AsyncSession, child_ids: Sequence[str]
) -> list[TimeRequest]:
    if not child_ids:
        return []
    rows = await session.scalars(
        select(TimeRequest)
        .where(
            TimeRequest.child_id.in_(child_ids),
            TimeRequest.status == "pending",
            TimeRequest.created_at > datetime.now(UTC) - REQUEST_TTL,
        )
        .order_by(TimeRequest.created_at.desc())
    )
    return list(rows)


async def expire_requests(session: AsyncSession) -> int:
    now = datetime.now(UTC)
    ids = await session.scalars(
        update(TimeRequest)
        .where(TimeRequest.status == "pending", TimeRequest.created_at <= now - REQUEST_TTL)
        .values(status="expired", decided_at=now)
        .returning(TimeRequest.id)
    )
    count = len(ids.all())
    await session.commit()
    return count

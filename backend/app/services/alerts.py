"""Signallar: yaratish va bot orqali ota-onaga yetkazish (HUSHYOR.md §8.7)."""

from datetime import UTC, datetime, timedelta
from typing import Any

from sqlalchemy import func, or_, select, update
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession
from uuid_utils import uuid7

from app.core.config import settings
from app.db.redis import get_redis
from app.models.alert import Alert
from app.models.child import Child
from app.models.device import Device
from app.services.bot_queue import push_alert

SEVERITY = {
    "place_enter": "info",
    "place_exit": "info",
    "limit_reached": "info",
    "device_offline": "important",
    "protection_disabled": "urgent",
}
# Limit tugashi kunda ko'p bo'ladi: faqat ilovadagi ro'yxatda ko'rinadi.
_NO_PUSH = {"limit_reached"}

# O'chsa ota-onaga xabar beriladigan ruxsatlar.
WATCHED_PROTECTION = ("accessibility", "usage", "location")

# Bundan oldin yo'qolgan telefonlar uchun endi signal berilmaydi.
OFFLINE_MAX = timedelta(days=1)


async def create_alert(
    session: AsyncSession,
    child: Child,
    type_: str,
    payload: dict[str, Any] | None = None,
    occurred_at: datetime | None = None,
    dedupe_key: str | None = None,
) -> str | None:
    """Signal id'si; takror bo'lsa None. Commit va `deliver` — chaqiruvchida."""
    return await session.scalar(
        insert(Alert)
        .values(
            id=str(uuid7()),
            parent_id=child.parent_id,
            child_id=child.id,
            type=type_,
            severity=SEVERITY[type_],
            payload=payload or {},
            occurred_at=occurred_at or datetime.now(UTC),
            dedupe_key=dedupe_key,
        )
        .on_conflict_do_nothing(index_elements=["dedupe_key"])
        .returning(Alert.id)
    )


async def deliver(alerts: list[tuple[str, str | None]]) -> None:
    """[(tur, id)] — commit'dan keyin chaqiriladi, aks holda bot signalni topmaydi."""
    for type_, alert_id in alerts:
        if alert_id and type_ not in _NO_PUSH:
            await push_alert(get_redis(), alert_id)


async def unread_count(session: AsyncSession, child_id: str) -> int:
    n = await session.scalar(
        select(func.count())
        .select_from(Alert)
        .where(Alert.child_id == child_id, Alert.read_at.is_(None))
    )
    return n or 0


async def check_offline(session: AsyncSession) -> int:
    """Uzoq aloqaga chiqmagan telefonlar: har uzilishga bitta signal."""
    now = datetime.now(UTC)
    limit = now - timedelta(minutes=settings.device_offline_minutes)
    devices = await session.scalars(
        update(Device)
        .where(
            Device.status == "active",
            Device.last_seen_at < limit,
            Device.last_seen_at > now - OFFLINE_MAX,
            or_(
                Device.offline_alerted_at.is_(None),
                Device.offline_alerted_at < Device.last_seen_at,
            ),
        )
        .values(offline_alerted_at=now)
        .returning(Device)
    )
    created: list[tuple[str, str | None]] = []
    for device in devices.all():
        child = await session.get(Child, device.child_id)
        if child is None or child.deleted_at is not None or device.last_seen_at is None:
            continue
        payload = {"last_seen_at": device.last_seen_at.isoformat()}
        created.append(
            ("device_offline", await create_alert(session, child, "device_offline", payload))
        )
    await session.commit()
    await deliver(created)
    return len(created)

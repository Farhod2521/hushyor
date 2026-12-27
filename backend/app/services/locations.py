"""Joylashuv nuqtalarini saqlash va joylarga kirish-chiqishni aniqlash (§11.7)."""

from collections.abc import Sequence
from datetime import UTC, datetime, timedelta

from sqlalchemy import delete, func, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.child import Child
from app.models.device import Device
from app.models.location import Location
from app.models.place import Place, PlacePresence
from app.services import alerts
from app.services.geo import Point, distance_m, is_precise

# Chegarada turganda "keldi/ketdi" xabarlari takrorlanmasin.
EXIT_MARGIN_M = 50
# Joy qo'shilganda farzand shu yerdaligi faqat yangi nuqtadan olinadi.
FRESH = timedelta(minutes=30)


async def latest_location(session: AsyncSession, device_ids: Sequence[str]) -> Location | None:
    if not device_ids:
        return None
    return await session.scalar(
        select(Location)
        .where(Location.device_id.in_(device_ids))
        .order_by(Location.recorded_at.desc())
        .limit(1)
    )


async def save_points(
    session: AsyncSession, device: Device, child: Child, points: Sequence[Point]
) -> None:
    """Nuqtalarni yozadi, joylarni tekshiradi, commit qiladi va signallarni yuboradi.

    Qurilma qatori chaqiruvchi tomonidan band qilingan bo'lishi kerak.
    """
    previous = await session.scalar(
        select(func.max(Location.recorded_at)).where(Location.device_id == device.id)
    )
    await session.execute(
        insert(Location)
        .values([
            {
                "device_id": device.id,
                "recorded_at": p.recorded_at,
                "lat": p.lat,
                "lon": p.lon,
                "accuracy_m": p.accuracy_m,
                "speed_mps": getattr(p, "speed_mps", None),
                "battery": getattr(p, "battery", None),
            }
            for p in points
        ])
        .on_conflict_do_nothing(index_elements=["device_id", "recorded_at"])
    )
    # Kech kelgan eski nuqta hozirgi holatni orqaga qaytarmaydi.
    fresh = sorted(
        (p for p in points if previous is None or p.recorded_at > previous),
        key=lambda p: p.recorded_at,
    )
    created = await _check_places(session, device, child, fresh)
    await session.commit()
    await alerts.deliver(created)


async def _check_places(
    session: AsyncSession, device: Device, child: Child, points: Sequence[Point]
) -> list[tuple[str, str | None]]:
    places = list(await session.scalars(select(Place).where(Place.child_id == child.id)))
    if not places or not points:
        return []
    presence = list(
        await session.scalars(
            select(PlacePresence).where(PlacePresence.place_id.in_([p.id for p in places]))
        )
    )
    inside = {p.place_id: p for p in presence if p.device_id == device.id}
    # Farzandning boshqa telefoni ham shu joyda bo'lsa, xabar takrorlanmaydi.
    others = {p.place_id for p in presence if p.device_id != device.id}
    created: list[tuple[str, str | None]] = []
    for point in points:
        if not is_precise(point):
            continue
        for place in places:
            d = distance_m(place.lat, place.lon, point.lat, point.lon)
            row = inside.get(place.id)
            if row is None and d <= place.radius_m:
                row = PlacePresence(
                    place_id=place.id, device_id=device.id, entered_at=point.recorded_at
                )
                session.add(row)
                inside[place.id] = row
                type_, wanted = "place_enter", place.notify_enter
            elif row is not None and d > place.radius_m + EXIT_MARGIN_M:
                del inside[place.id]
                await session.flush()
                await session.delete(row)
                await session.flush()
                type_, wanted = "place_exit", place.notify_exit
            else:
                continue
            if wanted and place.id not in others:
                alert_id = await alerts.create_alert(
                    session,
                    child,
                    type_,
                    {"place": place.name, "kind": place.kind},
                    occurred_at=point.recorded_at,
                )
                created.append((type_, alert_id))
    return created


async def reset_presence(session: AsyncSession, place: Place, device_ids: Sequence[str]) -> None:
    """Joy qo'shildi yoki surildi: farzand allaqachon shu yerda bo'lsa, xabarsiz
    belgilanadi — aks holda keyingi nuqtada yolg'on "keldi" xabari ketadi.
    """
    await session.execute(delete(PlacePresence).where(PlacePresence.place_id == place.id))
    for device_id in device_ids:
        last = await latest_location(session, [device_id])
        if (
            last is not None
            and last.recorded_at > datetime.now(UTC) - FRESH
            and distance_m(place.lat, place.lon, last.lat, last.lon) <= place.radius_m
        ):
            session.add(
                PlacePresence(place_id=place.id, device_id=device_id, entered_at=last.recorded_at)
            )

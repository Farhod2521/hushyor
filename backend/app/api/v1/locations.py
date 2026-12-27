"""Ota-ona uchun joylashuv: hozirgi joy, kun treki, tashriflar, joylar (§8.3)."""

from datetime import UTC, date, datetime, timedelta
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
from app.models.device import Device
from app.models.location import Location
from app.models.place import Place, PlacePresence
from app.services import controls, geo
from app.services.locations import latest_location, reset_presence

router = APIRouter(prefix="/children/{child_id}", tags=["locations"])

SESSION = Annotated[AsyncSession, Depends(get_session)]
DAY = Annotated[date | None, Query()]

MAX_TRACK = 500
MAX_PLACES = 20
# Oxirgi nuqta shundan yangi bo'lsa, farzand hali o'sha joyda deb olinadi.
STILL_HERE = timedelta(minutes=30)


def _error(status: int, code: str, message: str) -> HTTPException:
    return HTTPException(status_code=status, detail={"code": code, "message": message})


async def _devices(session: AsyncSession, child_id: str) -> list[Device]:
    rows = await session.scalars(
        select(Device).where(Device.child_id == child_id, Device.status == "active")
    )
    return list(rows)


async def _places(session: AsyncSession, child_id: str) -> list[Place]:
    rows = await session.scalars(
        select(Place).where(Place.child_id == child_id).order_by(Place.id)
    )
    return list(rows)


def _match(places: list[Place], lat: float, lon: float) -> Place | None:
    """Shu nuqta tegishli bo'lgan eng yaqin joy."""
    near = [
        (d, p) for p in places if (d := geo.distance_m(p.lat, p.lon, lat, lon)) <= p.radius_m
    ]
    return min(near, key=lambda x: x[0])[1] if near else None


# --- Hozirgi joy ------------------------------------------------------------------


class PointOut(BaseModel):
    recorded_at: datetime
    lat: float
    lon: float
    accuracy_m: float | None


class CurrentPlace(BaseModel):
    id: str
    name: str
    kind: str
    since: datetime | None


class LatestOut(BaseModel):
    paired: bool
    # Farzand telefonida joylashuvga "har doim" ruxsat berilganmi.
    permission: bool
    battery: int | None = None
    point: PointOut | None = None
    place: CurrentPlace | None = None


@router.get("/location/latest", response_model=LatestOut)
async def latest(child: ChildDep, session: SESSION) -> LatestOut:
    devices = await _devices(session, child.id)
    row = await latest_location(session, [d.id for d in devices])
    out = LatestOut(
        paired=bool(devices),
        permission=any(d.protection.get("location") for d in devices),
    )
    if row is None:
        return out
    out.battery = row.battery
    out.point = PointOut(
        recorded_at=row.recorded_at, lat=row.lat, lon=row.lon, accuracy_m=row.accuracy_m
    )
    place = _match(await _places(session, child.id), row.lat, row.lon)
    if place is not None:
        presence = await session.get(PlacePresence, (place.id, row.device_id))
        out.place = CurrentPlace(
            id=place.id,
            name=place.name,
            kind=place.kind,
            since=presence.entered_at if presence else None,
        )
    return out


# --- Tarix ------------------------------------------------------------------------


class TrackOut(BaseModel):
    day: date
    points: list[PointOut]


class VisitOut(BaseModel):
    lat: float
    lon: float
    arrived_at: datetime
    # null — hali shu yerda.
    left_at: datetime | None
    minutes: int
    place_id: str | None
    place_name: str | None
    place_kind: str | None


async def _day_points(
    session: AsyncSession, user: CurrentUser, child_id: str, day: date
) -> list[Location]:
    """Shu kungi nuqtalar. Farzandda bir nechta telefon bo'lsa, nuqtasi ko'pi
    olinadi: ikki telefon treki aralashsa, xaritada chalkash chiziq chiqadi.
    """
    oldest = controls.today_local() - timedelta(days=limits_for(user.plan).location_history_days)
    if day < oldest:
        raise _error(403, "HISTORY_LIMIT", "Bu kun uchun tarix saqlanmagan")
    start = controls.day_start(day)
    in_day = (Location.recorded_at >= start, Location.recorded_at < start + timedelta(days=1))
    ids = [d.id for d in await _devices(session, child_id)]
    device_id = await session.scalar(
        select(Location.device_id)
        .where(Location.device_id.in_(ids), *in_day)
        .group_by(Location.device_id)
        .order_by(func.count().desc())
        .limit(1)
    )
    if device_id is None:
        return []
    rows = await session.scalars(
        select(Location)
        .where(Location.device_id == device_id, *in_day)
        .order_by(Location.recorded_at)
    )
    return list(rows)


@router.get("/locations", response_model=TrackOut)
async def track(
    child: ChildDep, user: CurrentUser, session: SESSION, day: DAY = None
) -> TrackOut:
    the_day = day or controls.today_local()
    rows = await _day_points(session, user, child.id, the_day)
    precise = [r for r in rows if geo.is_precise(r)]
    return TrackOut(
        day=the_day,
        points=[
            PointOut(recorded_at=r.recorded_at, lat=r.lat, lon=r.lon, accuracy_m=r.accuracy_m)
            for r in geo.thin(precise, MAX_TRACK)
        ],
    )


@router.get("/visits", response_model=list[VisitOut])
async def visits(
    child: ChildDep, user: CurrentUser, session: SESSION, day: DAY = None
) -> list[VisitOut]:
    """"Borgan joylari", vaqt tartibida."""
    rows = await _day_points(session, user, child.id, day or controls.today_local())
    places = await _places(session, child.id)
    now = datetime.now(UTC)
    last = max((r.recorded_at for r in rows if geo.is_precise(r)), default=None)
    out = []
    for v in geo.build_visits(rows):
        place = _match(places, v.lat, v.lon)
        still = v.left_at == last and now - v.left_at < STILL_HERE
        end = now if still else v.left_at
        out.append(
            VisitOut(
                lat=v.lat,
                lon=v.lon,
                arrived_at=v.arrived_at,
                left_at=None if still else v.left_at,
                minutes=int((end - v.arrived_at).total_seconds() // 60),
                place_id=place.id if place else None,
                place_name=place.name if place else None,
                place_kind=place.kind if place else None,
            )
        )
    return out


# --- Joylar (geofence) --------------------------------------------------------------

Name = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=64)]
Kind = Literal["home", "school", "other"]


class PlaceIn(BaseModel):
    name: Name
    kind: Kind = "other"
    lat: float = Field(ge=-90, le=90)
    lon: float = Field(ge=-180, le=180)
    radius_m: int = Field(default=150, ge=50, le=1000)
    notify_enter: bool = True
    notify_exit: bool = False


class PlacePatch(BaseModel):
    name: Name | None = None
    kind: Kind | None = None
    lat: float | None = Field(default=None, ge=-90, le=90)
    lon: float | None = Field(default=None, ge=-180, le=180)
    radius_m: int | None = Field(default=None, ge=50, le=1000)
    notify_enter: bool | None = None
    notify_exit: bool | None = None


class PlaceOut(PlaceIn):
    id: str


def _place_out(p: Place) -> PlaceOut:
    return PlaceOut.model_validate(p, from_attributes=True)


async def _get_place(place_id: str, child: ChildDep, session: SESSION) -> Place:
    row = await session.get(Place, place_id)
    if row is None or row.child_id != child.id:
        raise _error(404, "PLACE_NOT_FOUND", "Joy topilmadi")
    return row


PlaceDep = Annotated[Place, Depends(_get_place)]


@router.get("/places", response_model=list[PlaceOut])
async def list_places(child: ChildDep, session: SESSION) -> list[PlaceOut]:
    return [_place_out(p) for p in await _places(session, child.id)]


@router.post("/places", response_model=PlaceOut, status_code=201)
async def create_place(body: PlaceIn, child: ChildDep, session: SESSION) -> PlaceOut:
    await controls.lock_child(session, child)
    if len(await _places(session, child.id)) >= MAX_PLACES:
        raise _error(409, "PLACES_LIMIT_REACHED", f"Ko'pi bilan {MAX_PLACES} ta joy")
    place = Place(id=str(uuid7()), child_id=child.id, **body.model_dump())
    session.add(place)
    await session.flush()
    await reset_presence(session, place, [d.id for d in await _devices(session, child.id)])
    await session.commit()
    return _place_out(place)


@router.patch("/places/{place_id}", response_model=PlaceOut)
async def patch_place(
    body: PlacePatch, place: PlaceDep, child: ChildDep, session: SESSION
) -> PlaceOut:
    changes = body.model_dump(exclude_none=True)
    moved = any(getattr(place, k) != v for k, v in changes.items() if k in _GEOMETRY)
    for key, value in changes.items():
        setattr(place, key, value)
    if moved:
        await reset_presence(session, place, [d.id for d in await _devices(session, child.id)])
    await session.commit()
    return _place_out(place)


_GEOMETRY = {"lat", "lon", "radius_m"}


@router.delete("/places/{place_id}", status_code=204)
async def delete_place(place: PlaceDep, session: SESSION) -> None:
    await session.delete(place)
    await session.commit()

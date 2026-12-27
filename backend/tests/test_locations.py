"""M5: joylashuv, tashriflar, joylar, signallar; M3: statistika va limit signali."""

from datetime import UTC, datetime, timedelta
from types import SimpleNamespace

import pytest
from httpx import AsyncClient
from sqlalchemy import func, select, update

from app.core.config import settings
from app.db.redis import get_redis
from app.db.session import session_factory
from app.models.device import Device
from app.models.location import Location
from app.services import alerts, geo
from app.services.controls import today_local
from app.workers.tasks import purge_old_data
from tests.test_usage_flow import BASE, _paired_device

SCHOOL = (41.3111, 69.2797)
HOME = (41.3300, 69.3000)
QUEUE = "bot:time_requests"


@pytest.fixture(autouse=True)
async def _empty_queue() -> None:
    await get_redis().delete(QUEUE)


def _pt(at: datetime, pos: tuple[float, float], **extra: object) -> dict:
    return {
        "recorded_at": at.isoformat(), "lat": pos[0], "lon": pos[1], "accuracy_m": 15, **extra,
    }


async def _send(client: AsyncClient, dev: dict, *points: dict) -> None:
    r = await client.post(f"{BASE}/device/locations", json={"points": points}, headers=dev)
    assert r.status_code == 204, r.text


async def _alerts(client: AsyncClient, auth: dict, **params: str) -> list[dict]:
    r = await client.get(f"{BASE}/alerts", params=params, headers=auth)
    assert r.status_code == 200, r.text
    return r.json()["items"]


def _p(minute: int, pos: tuple[float, float], acc: float = 10) -> SimpleNamespace:
    at = datetime(2026, 1, 5, 8, tzinfo=UTC) + timedelta(minutes=minute)
    return SimpleNamespace(recorded_at=at, lat=pos[0], lon=pos[1], accuracy_m=acc)


def test_distance() -> None:
    assert geo.distance_m(*SCHOOL, *SCHOOL) == 0
    assert 111_000 < geo.distance_m(41, 69, 42, 69) < 111_400


def test_build_visits() -> None:
    road = (41.3200, 69.2900)
    pts = [
        *[_p(m, HOME) for m in (0, 15, 30)],
        _p(35, road),
        *[_p(m, SCHOOL) for m in (40, 55, 70)],
        _p(75, HOME),  # GPS sakradi
        *[_p(m, SCHOOL) for m in (80, 95)],
        _p(100, HOME, acc=900),  # noaniq nuqta hisobga olinmaydi
    ]
    got = geo.build_visits(pts)
    assert [(v.arrived_at.minute, (v.left_at - v.arrived_at).seconds // 60) for v in got] == [
        (0, 30), (40, 55),
    ]


def test_thin_keeps_ends() -> None:
    assert geo.thin(range(1000), 500)[0] == 0
    assert geo.thin(range(1000), 500)[-1] == 999
    assert len(geo.thin(range(1000), 500)) == 500
    assert geo.thin([1, 2], 500) == [1, 2]


async def test_track_visits_and_latest(client: AsyncClient, auth: dict) -> None:
    cid, dev = await _paired_device(client, auth)
    url = f"{BASE}/children/{cid}"
    r = (await client.get(f"{url}/location/latest", headers=auth)).json()
    assert (r["paired"], r["permission"], r["point"]) == (True, False, None)

    yesterday = datetime.combine(
        today_local() - timedelta(days=1), datetime.min.time(), tzinfo=UTC
    ) + timedelta(hours=3)
    old = [_pt(yesterday + timedelta(minutes=10 * i), SCHOOL) for i in range(4)]
    await _send(client, dev, *old)
    await _send(client, dev, *old)  # qayta yuborish takror yozmaydi
    day = (today_local() - timedelta(days=1)).isoformat()
    track = (await client.get(f"{url}/locations?day={day}", headers=auth)).json()
    assert len(track["points"]) == 4
    visit, = (await client.get(f"{url}/visits?day={day}", headers=auth)).json()
    assert visit["minutes"] == 30
    assert visit["left_at"] is not None
    assert visit["place_name"] is None

    await _send(client, dev, _pt(datetime.now(UTC), HOME, battery=55))
    r = (await client.get(f"{url}/location/latest", headers=auth)).json()
    assert r["point"]["lat"] == HOME[0]
    assert r["battery"] == 55

    # Kelajakdagi nuqta tashlab yuboriladi.
    await _send(client, dev, _pt(datetime.now(UTC) + timedelta(hours=3), SCHOOL))
    r = (await client.get(f"{url}/location/latest", headers=auth)).json()
    assert r["point"]["lat"] == HOME[0]

    ancient = (today_local() - timedelta(days=60)).isoformat()
    assert (await client.get(f"{url}/visits?day={ancient}", headers=auth)).status_code == 403


async def test_geofence_alerts(client: AsyncClient, auth: dict) -> None:
    cid, dev = await _paired_device(client, auth)
    now = datetime.now(UTC)
    url = f"{BASE}/children/{cid}/places"
    await _send(client, dev, _pt(now - timedelta(minutes=20), HOME))
    body = {"name": "Uy", "kind": "home", "lat": HOME[0], "lon": HOME[1], "notify_exit": True}
    assert (await client.post(url, json=body, headers=auth)).status_code == 201
    body = {"name": "Maktab", "kind": "school", "lat": SCHOOL[0], "lon": SCHOOL[1]}
    school = (await client.post(url, json=body, headers=auth)).json()
    assert school["radius_m"] == 150

    # Farzand uyda edi: "keldi" xabari yo'q.
    await _send(client, dev, _pt(now - timedelta(minutes=15), HOME))
    assert await _alerts(client, auth) == []

    # Chegaradan sal chiqish — hali ketgani emas (~170 m).
    edge = (HOME[0] + 0.00153, HOME[1])
    await _send(client, dev, _pt(now - timedelta(minutes=12), edge))
    assert await _alerts(client, auth) == []

    await _send(
        client,
        dev,
        _pt(now - timedelta(minutes=2), SCHOOL),
        _pt(now - timedelta(minutes=9), SCHOOL),
    )
    got = await _alerts(client, auth, child_id=cid)
    assert [(a["type"], a["payload"]["place"]) for a in got] == [
        ("place_enter", "Maktab"), ("place_exit", "Uy"),
    ]
    assert datetime.fromisoformat(got[0]["occurred_at"]) == now - timedelta(minutes=9)
    assert await get_redis().llen(QUEUE) == 2

    latest = (await client.get(f"{BASE}/children/{cid}/location/latest", headers=auth)).json()
    assert latest["place"]["name"] == "Maktab"
    assert latest["place"]["since"] is not None

    # Kech kelgan eski nuqta holatni orqaga qaytarmaydi.
    await _send(client, dev, _pt(now - timedelta(minutes=30), HOME))
    assert len(await _alerts(client, auth)) == 2

    # Ketganda xabar o'chirilgan joy (Maktab): signal yo'q.
    await _send(client, dev, _pt(now, (41.0, 69.0)))
    assert len(await _alerts(client, auth)) == 2

    # O'qilgan deb belgilash.
    dash = f"{BASE}/children/{cid}/dashboard"
    assert (await client.get(dash, headers=auth)).json()["new_alerts"] == 2
    r = await client.post(f"{BASE}/alerts/{got[0]['id']}/read", headers=auth)
    assert r.status_code == 204
    r = await client.get(f"{BASE}/alerts/unread-count", headers=auth)
    assert r.json() == {"count": 1}
    assert (await client.post(f"{BASE}/alerts/read-all", headers=auth)).status_code == 204
    assert (await client.get(dash, headers=auth)).json()["new_alerts"] == 0


async def test_places_crud_and_ownership(
    client: AsyncClient, auth: dict, auth_other: dict
) -> None:
    cid, _ = await _paired_device(client, auth)
    url = f"{BASE}/children/{cid}/places"
    good = {"name": "Uy", "lat": 41.3, "lon": 69.2}
    for bad in ({"lat": 91}, {"radius_m": 10}, {"name": "  "}, {"kind": "x"}):
        r = await client.post(url, json={**good, **bad}, headers=auth)
        assert r.status_code == 422, bad
    pid = (await client.post(url, json=good, headers=auth)).json()["id"]
    r = await client.patch(
        f"{url}/{pid}", json={"radius_m": 300, "notify_enter": False}, headers=auth
    )
    assert (r.json()["radius_m"], r.json()["notify_enter"], r.json()["name"]) == (300, False, "Uy")

    for method, path in (
        ("GET", url), ("PATCH", f"{url}/{pid}"), ("DELETE", f"{url}/{pid}"),
        ("GET", f"{BASE}/children/{cid}/location/latest"),
        ("GET", f"{BASE}/children/{cid}/locations"), ("GET", f"{BASE}/children/{cid}/visits"),
    ):
        kw = {"json": {}} if method == "PATCH" else {}
        r = await client.request(method, path, headers=auth_other, **kw)
        assert r.status_code == 404, (method, path)

    assert (await client.delete(f"{url}/{pid}", headers=auth)).status_code == 204
    assert (await client.get(url, headers=auth)).json() == []


async def test_alerts_are_private(client: AsyncClient, auth: dict, auth_other: dict) -> None:
    _, dev = await _paired_device(client, auth)
    beat = f"{BASE}/device/heartbeat"
    for on in (True, False, False):
        r = await client.post(beat, json={"protection": {"location": on}}, headers=dev)
        assert r.status_code == 200
    alert, = await _alerts(client, auth, severity="urgent")
    assert (alert["type"], alert["payload"]) == ("protection_disabled", {"component": "location"})
    assert await _alerts(client, auth_other) == []
    r = await client.post(f"{BASE}/alerts/{alert['id']}/read", headers=auth_other)
    assert r.status_code == 404


async def test_limit_alert_once_a_day(client: AsyncClient, auth: dict) -> None:
    _, dev = await _paired_device(client, auth)
    pkg = "com.example.game"
    await client.put(
        f"{BASE}/device/apps", json={"apps": [{"package_name": pkg, "label": "Game"}]}, headers=dev
    )
    event = {
        "type": "limit_reached", "package_name": pkg,
        "occurred_at": datetime.now(UTC).isoformat(),
    }
    for _ in range(2):
        r = await client.post(f"{BASE}/device/events", json={"events": [event]}, headers=dev)
        assert r.status_code == 204, r.text
    alert, = await _alerts(client, auth)
    assert alert["payload"]["label"] == "Game"
    assert await get_redis().llen(QUEUE) == 0


async def test_offline_alert_once_per_outage(client: AsyncClient, auth: dict) -> None:
    cid, dev = await _paired_device(client, auth)

    async def silent_for(delta: timedelta) -> None:
        async with session_factory() as s:
            await s.execute(
                update(Device)
                .where(Device.child_id == cid)
                .values(last_seen_at=datetime.now(UTC) - delta)
            )
            await s.commit()
            await alerts.check_offline(s)
            await alerts.check_offline(s)

    await silent_for(timedelta(days=5))
    await silent_for(timedelta(minutes=30))
    assert await _alerts(client, auth) == []
    await silent_for(timedelta(hours=2))
    assert [a["type"] for a in await _alerts(client, auth)] == ["device_offline"]
    assert (await client.post(f"{BASE}/device/heartbeat", json={}, headers=dev)).status_code == 200


async def test_purge_removes_only_old(client: AsyncClient, auth: dict) -> None:
    cid, dev = await _paired_device(client, auth)
    await _send(client, dev, _pt(datetime.now(UTC), HOME))
    async with session_factory() as s:
        device_id = await s.scalar(select(Device.id).where(Device.child_id == cid))
        old = datetime.now(UTC) - timedelta(days=settings.location_retention_days + 1)
        s.add(Location(device_id=device_id, recorded_at=old, lat=1, lon=1))
        await s.commit()
        await purge_old_data({})
        n = await s.scalar(
            select(func.count()).select_from(Location).where(Location.device_id == device_id)
        )
    assert n == 1


async def test_usage_range(client: AsyncClient, auth: dict) -> None:
    cid, dev = await _paired_device(client, auth)
    today = today_local()
    insta = "com.instagram.android"
    for ago, sec in ((0, 600), (1, 1200)):
        await client.post(
            f"{BASE}/device/usage",
            json={
                "day": (today - timedelta(days=ago)).isoformat(),
                "items": [{"package_name": insta, "foreground_seconds": sec}],
            },
            headers=dev,
        )
    url = f"{BASE}/children/{cid}/usage"
    r = await client.get(
        url, params={"from": str(today - timedelta(days=6)), "to": str(today)}, headers=auth
    )
    assert r.status_code == 200, r.text
    d = r.json()
    assert (len(d["days"]), d["total_seconds"], d["previous_seconds"]) == (7, 1800, 0)
    assert [x["social"] for x in d["days"][-2:]] == [1200, 600]
    assert d["apps"][0]["seconds"] == 1800
    r = await client.get(url, params={"from": str(today), "to": str(today)}, headers=auth)
    assert (r.json()["total_seconds"], r.json()["previous_seconds"]) == (600, 1200)
    for bad in (-1, 31):
        r = await client.get(
            url, params={"from": str(today - timedelta(days=bad)), "to": str(today)}, headers=auth
        )
        assert r.status_code == 422

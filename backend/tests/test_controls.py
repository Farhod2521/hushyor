"""M3: kun tartibi, "hozir qulflash", vaqt so'rovlari (HUSHYOR.md §8.3–§8.6)."""

import asyncio
from datetime import UTC, datetime, timedelta

from httpx import AsyncClient
from sqlalchemy import update

from app.models.time_request import TimeRequest
from app.services import controls
from tests.test_usage_flow import BASE, _paired_device

PKG = "com.google.android.youtube"
SLEEP = {"kind": "sleep", "title": "Uyqu vaqti", "start": "22:00", "end": "07:00"}


async def _setup(client: AsyncClient, auth: dict[str, str]) -> tuple[str, dict]:
    cid, dev = await _paired_device(client, auth)
    r = await client.put(
        f"{BASE}/device/apps",
        json={"apps": [{"package_name": PKG, "label": "YouTube"}]},
        headers=dev,
    )
    assert r.status_code == 204
    return cid, dev


async def _policy(client: AsyncClient, dev: dict[str, str]) -> dict:
    r = await client.get(f"{BASE}/device/policy", headers=dev)
    assert r.status_code == 200, r.text
    return r.json()


async def _ask(client: AsyncClient, dev: dict[str, str], minutes: int = 30) -> dict:
    r = await client.post(
        f"{BASE}/device/time-requests",
        json={"package_name": PKG, "minutes": minutes},
        headers=dev,
    )
    assert r.status_code == 201, r.text
    return r.json()


async def test_schedule_crud_reaches_device(client: AsyncClient, auth: dict[str, str]) -> None:
    cid, dev = await _setup(client, auth)
    url = f"{BASE}/children/{cid}/schedules"
    before = await _policy(client, dev)
    assert before["schedules"] == []

    r = await client.post(url, json=SLEEP, headers=auth)
    assert r.status_code == 201, r.text
    sid = r.json()["id"]
    policy = await _policy(client, dev)
    assert policy["version"] > before["version"]
    assert policy["schedules"] == [
        {**SLEEP, "days": 127, "allowed_packages": []},
    ]

    r = await client.patch(
        f"{url}/{sid}", json={"start": "21:30", "days": 31, "allowed_packages": [PKG]}, headers=auth
    )
    assert r.status_code == 200, r.text
    assert (r.json()["start"], r.json()["end"], r.json()["days"]) == ("21:30", "07:00", 31)
    assert (await _policy(client, dev))["schedules"][0]["allowed_packages"] == [PKG]

    # O'chirib qo'yilgan jadval qurilmaga bormaydi, lekin ro'yxatda qoladi.
    r = await client.patch(f"{url}/{sid}", json={"enabled": False}, headers=auth)
    assert r.status_code == 200
    assert (await _policy(client, dev))["schedules"] == []
    assert len((await client.get(url, headers=auth)).json()) == 1

    assert (await client.delete(f"{url}/{sid}", headers=auth)).status_code == 204
    assert (await client.get(url, headers=auth)).json() == []


async def test_schedule_validation(client: AsyncClient, auth: dict[str, str]) -> None:
    cid, _ = await _setup(client, auth)
    url = f"{BASE}/children/{cid}/schedules"
    for bad in (
        {"end": "22:00"}, {"start": "24:00"}, {"start": "7:00"},
        {"days": 0}, {"days": 128}, {"title": "  "}, {"kind": "x"},
    ):
        r = await client.post(url, json={**SLEEP, **bad}, headers=auth)
        assert r.status_code == 422, bad
    sid = (await client.post(url, json=SLEEP, headers=auth)).json()["id"]
    r = await client.patch(f"{url}/{sid}", json={"end": "22:00"}, headers=auth)
    assert r.status_code == 422
    assert (await client.get(url, headers=auth)).json()[0]["end"] == "07:00"


async def test_lock_and_unlock(client: AsyncClient, auth: dict[str, str]) -> None:
    cid, dev = await _setup(client, auth)
    url = f"{BASE}/children/{cid}/commands"
    r = await client.post(url, json={"type": "lock_now", "minutes": 120}, headers=auth)
    assert r.status_code == 200, r.text
    # Yangi qulf eskisini almashtiradi.
    r = await client.post(url, json={"type": "lock_now", "minutes": 30}, headers=auth)
    until = datetime.fromisoformat(r.json()["locked_until"])
    assert timedelta(minutes=29) < until - datetime.now(UTC) <= timedelta(minutes=30)
    overrides = (await _policy(client, dev))["overrides"]
    assert [o["kind"] for o in overrides] == ["lock"]
    dash = (await client.get(f"{BASE}/children/{cid}/dashboard", headers=auth)).json()
    assert datetime.fromisoformat(dash["locked_until"]) == until

    r = await client.post(url, json={"type": "unlock"}, headers=auth)
    assert r.json() == {"locked_until": None}
    assert (await _policy(client, dev))["overrides"] == []
    dash = (await client.get(f"{BASE}/children/{cid}/dashboard", headers=auth)).json()
    assert dash["locked_until"] is None


async def test_lock_needs_device(client: AsyncClient, auth: dict[str, str]) -> None:
    r = await client.post(
        f"{BASE}/children",
        json={"name": "Vali", "birth_year": 2014, "avatar": "boy_1"},
        headers=auth,
    )
    r = await client.post(
        f"{BASE}/children/{r.json()['id']}/commands", json={"type": "lock_now"}, headers=auth
    )
    assert r.status_code == 409


async def test_request_approved_gives_time(client: AsyncClient, auth: dict[str, str]) -> None:
    _, dev = await _setup(client, auth)
    req = await _ask(client, dev)
    # Takroriy so'rov yangisini yaratmaydi.
    assert (await _ask(client, dev, 60))["id"] == req["id"]

    pending = (await client.get(f"{BASE}/time-requests?status=pending", headers=auth)).json()
    assert [(p["id"], p["app_label"], p["child_name"], p["minutes"]) for p in pending] == [
        (req["id"], "YouTube", "Ali", 30)
    ]

    url = f"{BASE}/time-requests/{req['id']}/approve"
    # Ikki marta bosilsa ham vaqt bir marta qo'shiladi.
    first, second = await asyncio.gather(
        client.post(url, json={"minutes": 15}, headers=auth),
        client.post(url, json={"minutes": 15}, headers=auth),
    )
    assert sorted([first.status_code, second.status_code]) == [200, 409]

    (extra,) = (await _policy(client, dev))["overrides"]
    assert (extra["kind"], extra["package"], extra["minutes"]) == ("extra_time", PKG, 15)
    # Bugungi limitga qo'shiladi: kamida kun oxirigacha saqlanadi.
    midnight = controls.day_start(controls.today_local() + timedelta(days=1))
    assert datetime.fromisoformat(extra["ends_at"]) >= midnight
    assert (await client.get(f"{BASE}/time-requests", headers=auth)).json() == []
    mine = (await client.get(f"{BASE}/device/time-requests", headers=dev)).json()
    assert [(m["status"], m["approved_minutes"]) for m in mine] == [("approved", 15)]


async def test_request_rejected(client: AsyncClient, auth: dict[str, str]) -> None:
    _, dev = await _setup(client, auth)
    req = await _ask(client, dev)
    r = await client.post(f"{BASE}/time-requests/{req['id']}/reject", headers=auth)
    assert r.status_code == 200, r.text
    assert (await _policy(client, dev))["overrides"] == []
    r = await client.post(f"{BASE}/time-requests/{req['id']}/approve", json={}, headers=auth)
    assert r.status_code == 409
    # Rad etilgandan keyin yana so'rash mumkin.
    assert (await _ask(client, dev))["id"] != req["id"]


async def test_request_expires(client: AsyncClient, auth: dict[str, str], db) -> None:
    _, dev = await _setup(client, auth)
    req = await _ask(client, dev)
    await db.execute(
        update(TimeRequest)
        .where(TimeRequest.id == req["id"])
        .values(created_at=datetime.now(UTC) - timedelta(minutes=31))
    )
    await db.commit()
    assert (await client.get(f"{BASE}/time-requests", headers=auth)).json() == []
    r = await client.post(f"{BASE}/time-requests/{req['id']}/approve", json={}, headers=auth)
    assert r.status_code == 409

    assert await controls.expire_requests(db) >= 1
    row = await db.get(TimeRequest, req["id"], populate_existing=True)
    assert row.status == "expired"


async def test_request_for_blocked_app_refused(client: AsyncClient, auth: dict[str, str]) -> None:
    cid, dev = await _setup(client, auth)
    r = await client.put(
        f"{BASE}/children/{cid}/apps/{PKG}/rule", json={"mode": "blocked"}, headers=auth
    )
    assert r.status_code == 200
    body = {"package_name": PKG, "minutes": 30}
    r = await client.post(f"{BASE}/device/time-requests", json=body, headers=dev)
    assert r.status_code == 409
    body = {"package_name": "com.not.installed", "minutes": 30}
    r = await client.post(f"{BASE}/device/time-requests", json=body, headers=dev)
    assert r.status_code == 404


async def test_other_parent_has_no_access(
    client: AsyncClient, auth: dict[str, str], auth_other: dict[str, str]
) -> None:
    cid, dev = await _setup(client, auth)
    child = f"{BASE}/children/{cid}"
    sid = (await client.post(f"{child}/schedules", json=SLEEP, headers=auth)).json()["id"]
    req = await _ask(client, dev)
    assert (await client.get(f"{BASE}/time-requests", headers=auth_other)).json() == []
    for method, url, body in (
        ("GET", f"{child}/schedules", None),
        ("POST", f"{child}/schedules", SLEEP),
        ("PATCH", f"{child}/schedules/{sid}", {"enabled": False}),
        ("DELETE", f"{child}/schedules/{sid}", None),
        ("POST", f"{child}/commands", {"type": "lock_now"}),
        ("POST", f"{BASE}/time-requests/{req['id']}/approve", {}),
        ("POST", f"{BASE}/time-requests/{req['id']}/reject", None),
    ):
        r = await client.request(method, url, json=body, headers=auth_other)
        assert r.status_code == 404, (method, url)

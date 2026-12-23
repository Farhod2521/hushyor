"""To'liq zanjir: ulash → qurilma ilovalar/usage yuboradi → ota-ona ko'radi."""

from datetime import timedelta

from httpx import AsyncClient

from app.api.v1.child_data import today_local
from app.db.redis import get_redis

BASE = "/api/v1"


async def _paired_device(client: AsyncClient, auth: dict[str, str]) -> tuple[str, dict]:
    r = await client.post(
        f"{BASE}/children",
        json={"name": "Ali", "birth_year": 2014, "avatar": "boy_1"},
        headers=auth,
    )
    cid = r.json()["id"]
    r = await client.post(f"{BASE}/children/{cid}/pairing-code", headers=auth)
    assert r.status_code == 200, r.text
    code = r.json()["code"]
    # Ulash IP bo'yicha daqiqasiga 5 ta; testlar bitta IP'dan keladi.
    redis = get_redis()
    async for key in redis.scan_iter(match="pair_ip:*"):
        await redis.delete(key)
    r = await client.post(
        f"{BASE}/devices/pair",
        json={"code": code, "manufacturer": "Google", "model": "Pixel 7"},
    )
    assert r.status_code == 200, r.text
    return cid, {"Authorization": f"Bearer {r.json()['device_token']}"}


async def test_usage_reaches_parent(client: AsyncClient, auth: dict[str, str]) -> None:
    cid, dev = await _paired_device(client, auth)

    r = await client.put(
        f"{BASE}/device/apps",
        json={"apps": [
            {"package_name": "com.instagram.android", "label": "Instagram"},
            {"package_name": "com.example.game", "label": "Game", "android_category": 0},
            {"package_name": "org.example.notes", "label": "Notes", "icon_base64": "AAAA"},
        ]},
        headers=dev,
    )
    assert r.status_code == 204, r.text

    day = today_local()
    insta, game = "com.instagram.android", "com.example.game"
    payload = {
        "day": day.isoformat(),
        "items": [
            {"package_name": insta, "foreground_seconds": 3300, "launches": 9},
            {"package_name": game, "foreground_seconds": 600, "launches": 2},
        ],
        "hours": [
            {"hour": 15, "package_name": insta, "seconds": 1800},
            {"hour": 16, "package_name": insta, "seconds": 1500},
            {"hour": 16, "package_name": game, "seconds": 600},
        ],
    }
    r = await client.post(
        f"{BASE}/device/usage",
        json=payload,
        headers=dev,
    )
    assert r.status_code == 204, r.text
    # Takroriy yuborish natijani ikki baravar qilmaydi.
    r = await client.post(
        f"{BASE}/device/usage",
        json=payload,
        headers=dev,
    )
    assert r.status_code == 204

    r = await client.post(
        f"{BASE}/device/heartbeat",
        json={"battery_level": 76, "protection": {"usage": True}},
        headers=dev,
    )
    assert r.status_code == 200, r.text

    r = await client.get(f"{BASE}/children/{cid}/dashboard", headers=auth)
    assert r.status_code == 200, r.text
    d = r.json()
    assert d["screen_time_seconds"] == 3900
    assert d["hours"][15]["social"] == 1800
    assert d["hours"][16]["social"] == 1500
    assert d["hours"][16]["games"] == 600
    assert d["top_apps"][0]["label"] == "Instagram"
    assert d["device"]["battery_level"] == 76
    assert d["device"]["usage_permission"] is True

    r = await client.get(f"{BASE}/children", headers=auth)
    child = next(c for c in r.json() if c["id"] == cid)
    assert child["device_count"] == 1
    assert child["last_seen_at"] is not None

    r = await client.get(f"{BASE}/children/{cid}/apps", headers=auth)
    assert r.status_code == 200
    apps = r.json()["apps"]
    assert [a["label"] for a in apps] == ["Instagram", "Game", "Notes"]
    assert apps[0]["seconds_today"] == 3300
    assert apps[0]["mode"] == "allowed"
    assert apps[2]["icon_base64"] == "AAAA"

    r = await client.put(
        f"{BASE}/children/{cid}/apps/com.instagram.android/rule",
        json={"mode": "blocked"},
        headers=auth,
    )
    assert r.status_code == 200, r.text
    assert r.json()["mode"] == "blocked"
    r = await client.get(f"{BASE}/children/{cid}", headers=auth)
    assert r.json()["policy_version"] >= 2


async def test_removed_apps_hidden(client: AsyncClient, auth: dict[str, str]) -> None:
    cid, dev = await _paired_device(client, auth)
    await client.put(
        f"{BASE}/device/apps",
        json={"apps": [
            {"package_name": "a.one", "label": "One"},
            {"package_name": "a.two", "label": "Two"},
        ]},
        headers=dev,
    )
    await client.put(
        f"{BASE}/device/apps",
        json={"apps": [{"package_name": "a.one", "label": "One"}]},
        headers=dev,
    )
    r = await client.get(f"{BASE}/children/{cid}/apps", headers=auth)
    assert [a["package_name"] for a in r.json()["apps"]] == ["a.one"]


async def test_device_endpoints_need_device_token(
    client: AsyncClient, auth: dict[str, str]
) -> None:
    r = await client.post(f"{BASE}/device/heartbeat", json={})
    assert r.status_code == 401
    # Ota-ona JWT'si qurilma endpointiga yaramaydi.
    r = await client.post(f"{BASE}/device/heartbeat", json={}, headers=auth)
    assert r.status_code == 401


async def test_old_day_rejected(client: AsyncClient, auth: dict[str, str]) -> None:
    _, dev = await _paired_device(client, auth)
    old = today_local() - timedelta(days=10)
    r = await client.post(
        f"{BASE}/device/usage",
        json={"day": old.isoformat(), "items": []},
        headers=dev,
    )
    assert r.status_code == 422


async def test_policy_reaches_device(client: AsyncClient, auth: dict[str, str]) -> None:
    cid, dev = await _paired_device(client, auth)
    pkg = "com.instagram.android"
    r = await client.put(
        f"{BASE}/device/apps",
        json={"apps": [{"package_name": pkg, "label": "Instagram"}]},
        headers=dev,
    )
    assert r.status_code == 204

    r = await client.get(f"{BASE}/device/policy", headers=dev)
    assert r.status_code == 200, r.text
    assert r.json()["apps"] == []
    etag = r.headers["etag"]
    r = await client.get(f"{BASE}/device/policy", headers={**dev, "If-None-Match": etag})
    assert r.status_code == 304

    r = await client.put(
        f"{BASE}/children/{cid}/apps/{pkg}/rule",
        json={"mode": "blocked"},
        headers=auth,
    )
    assert r.status_code == 200, r.text
    r = await client.get(f"{BASE}/device/policy", headers={**dev, "If-None-Match": etag})
    assert r.status_code == 200
    assert r.json()["apps"] == [
        {"package": pkg, "mode": "blocked", "daily_limit_minutes": None, "days": 127}
    ]

async def test_sites_reach_parent(client: AsyncClient, auth: dict[str, str]) -> None:
    cid, dev = await _paired_device(client, auth)
    day = today_local().isoformat()
    payload = {
        "day": day,
        "items": [
            {
                "domain": "youtube.com",
                "visits": 4,
                "seconds": 900,
                "browser": "com.android.chrome",
                "last_at": f"{day}T10:15:00+05:00",
            },
            {
                "domain": "wikipedia.org",
                "visits": 1,
                "seconds": 60,
                "last_at": f"{day}T11:00:00+05:00",
            },
        ],
    }
    for _ in range(2):  # takroriy yuborish ikki baravar qilmaydi
        r = await client.post(f"{BASE}/device/sites", json=payload, headers=dev)
        assert r.status_code == 204, r.text

    r = await client.get(f"{BASE}/children/{cid}/sites", headers=auth)
    assert r.status_code == 200, r.text
    sites = r.json()["sites"]
    assert [s["domain"] for s in sites] == ["wikipedia.org", "youtube.com"]
    assert sites[1]["visits"] == 4
    assert sites[1]["seconds"] == 900

    r = await client.post(
        f"{BASE}/device/sites",
        json={"day": day, "items": [{"domain": "Bad Domain!"}]},
        headers=dev,
    )
    assert r.status_code == 422

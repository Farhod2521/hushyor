"""Bitta ilova: farzand telefonidagi soatlik kod bilan ulash."""

from httpx import AsyncClient

from app.api.v1.link import ALPHABET, CODE_LEN
from app.db.redis import get_redis

BASE = "/api/v1"
PHONE = {"manufacturer": "Samsung", "model": "Galaxy A15", "os_version": 34}


async def _clear_tries() -> None:
    redis = get_redis()
    async for key in redis.scan_iter(match="link:tries:*"):
        await redis.delete(key)


async def test_code_format_and_stable_within_hour(
    client: AsyncClient, auth_other: dict[str, str]
) -> None:
    r1 = await client.post(f"{BASE}/me/link-code", json=PHONE, headers=auth_other)
    assert r1.status_code == 200, r1.text
    code = r1.json()["code"]
    assert len(code) == CODE_LEN
    assert all(ch in ALPHABET for ch in code)
    r2 = await client.post(f"{BASE}/me/link-code", json=PHONE, headers=auth_other)
    assert r2.json()["code"] == code


async def test_parent_links_child_phone(
    client: AsyncClient, auth: dict[str, str], auth_other: dict[str, str]
) -> None:
    await _clear_tries()
    # auth_other — farzand telefoni, auth — ota-ona.
    r = await client.post(f"{BASE}/me/link-code", json=PHONE, headers=auth_other)
    code = r.json()["code"]

    r = await client.get(f"{BASE}/me/link-status", headers=auth_other)
    assert r.json()["linked"] is False

    # Kichik harf va bo'sh joy bilan kiritilsa ham qabul qilinadi.
    messy = f"{code[:3].lower()} {code[3:]}"
    r = await client.post(
        f"{BASE}/children/link", json={"code": messy, "name": "Ali"}, headers=auth
    )
    assert r.status_code == 200, r.text
    child = r.json()
    assert child["name"] == "Ali"
    assert child["device_count"] == 1

    r = await client.get(f"{BASE}/me/link-status", headers=auth_other)
    status = r.json()
    assert status["linked"] is True
    assert status["child_name"] == "Ali"
    dev = {"Authorization": f"Bearer {status['device_token']}"}

    # Olingan token bilan qurilma ma'lumot yubora oladi.
    r = await client.post(
        f"{BASE}/device/heartbeat", json={"battery_level": 50}, headers=dev
    )
    assert r.status_code == 200, r.text

    r = await client.get(f"{BASE}/children/{child['id']}/devices", headers=auth)
    assert [d["model"] for d in r.json()] == ["Galaxy A15"]

    # Kod bir martalik.
    r = await client.post(f"{BASE}/children/link", json={"code": code}, headers=auth)
    assert r.status_code == 404

    r = await client.post(f"{BASE}/me/link-status/ack", headers=auth_other)
    assert r.status_code == 204
    r = await client.get(f"{BASE}/me/link-status", headers=auth_other)
    assert r.json()["linked"] is False


async def test_link_to_existing_child(
    client: AsyncClient, auth: dict[str, str], auth_other: dict[str, str]
) -> None:
    await _clear_tries()
    r = await client.post(
        f"{BASE}/children",
        json={"name": "Malika", "birth_year": 2013, "avatar": "girl_1"},
        headers=auth,
    )
    cid = r.json()["id"]
    code = (
        await client.post(f"{BASE}/me/link-code", json=PHONE, headers=auth_other)
    ).json()["code"]
    r = await client.post(
        f"{BASE}/children/link", json={"code": code, "child_id": cid}, headers=auth
    )
    assert r.status_code == 200, r.text
    assert r.json()["id"] == cid


async def test_own_code_and_bad_code_rejected(
    client: AsyncClient, auth: dict[str, str]
) -> None:
    await _clear_tries()
    own = (await client.post(f"{BASE}/me/link-code", json={}, headers=auth)).json()
    r = await client.post(
        f"{BASE}/children/link", json={"code": own["code"]}, headers=auth
    )
    assert r.status_code == 422
    assert r.json()["detail"]["code"] == "OWN_CODE"

    r = await client.post(f"{BASE}/children/link", json={"code": "ZZZZZZ"}, headers=auth)
    assert r.status_code == 404

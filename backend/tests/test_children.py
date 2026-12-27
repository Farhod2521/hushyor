"""Farzandlar CRUD testlari (HUSHYOR.md §8.3, M1)."""

import pytest
from httpx import AsyncClient

from app.core.config import settings
from app.models.user import User

YEAR = 2014
BASE = "/api/v1/children"


async def test_requires_auth(client: AsyncClient) -> None:
    resp = await client.get(BASE)
    assert resp.status_code == 401


async def test_create_and_list(client: AsyncClient, auth: dict[str, str]) -> None:
    r = await client.post(
        BASE,
        json={"name": "Ali", "birth_year": YEAR, "avatar": "boy_1"},
        headers=auth,
    )
    assert r.status_code == 201, r.text
    body = r.json()
    assert body["name"] == "Ali"
    assert body["policy_version"] == 1

    r = await client.get(BASE, headers=auth)
    assert r.status_code == 200
    items = r.json()
    assert len(items) == 1
    assert items[0]["name"] == "Ali"


async def test_bad_avatar_rejected(client: AsyncClient, auth: dict[str, str]) -> None:
    r = await client.post(
        BASE,
        json={"name": "Ali", "birth_year": YEAR, "avatar": "hacker"},
        headers=auth,
    )
    assert r.status_code == 422


async def test_patch_bumps_policy_version(
    client: AsyncClient,
    auth: dict[str, str],
) -> None:
    r = await client.post(
        BASE, json={"name": "Ali", "birth_year": YEAR, "avatar": "boy_1"}, headers=auth
    )
    cid = r.json()["id"]

    r = await client.patch(f"{BASE}/{cid}", json={"name": "Alibek"}, headers=auth)
    assert r.status_code == 200, r.text
    assert r.json()["name"] == "Alibek"
    assert r.json()["policy_version"] == 2


async def test_soft_delete_hides_from_list(
    client: AsyncClient,
    auth: dict[str, str],
) -> None:
    r = await client.post(
        BASE, json={"name": "Ali", "birth_year": YEAR, "avatar": "boy_1"}, headers=auth
    )
    cid = r.json()["id"]
    r = await client.delete(f"{BASE}/{cid}", headers=auth)
    assert r.status_code == 204

    r = await client.get(BASE, headers=auth)
    assert r.json() == []
    r = await client.get(f"{BASE}/{cid}", headers=auth)
    assert r.status_code == 404


async def test_foreign_child_invisible(
    client: AsyncClient,
    auth: dict[str, str],
    auth_other: dict[str, str],
) -> None:
    r = await client.post(
        BASE, json={"name": "Ali", "birth_year": YEAR, "avatar": "boy_1"}, headers=auth
    )
    cid = r.json()["id"]
    r = await client.get(f"{BASE}/{cid}", headers=auth_other)
    assert r.status_code == 404


async def test_free_plan_quota(
    client: AsyncClient,
    auth: dict[str, str],
    auth_other: dict[str, str],
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    """auth foydalanuvchisi FREE (conftest) — 1 farzand, 2-chisi 403."""
    monkeypatch.setattr(settings, "force_plan", "")
    r = await client.post(
        BASE, json={"name": "Ali", "birth_year": YEAR, "avatar": "boy_1"}, headers=auth
    )
    assert r.status_code == 201
    r = await client.post(
        BASE, json={"name": "Ikkinchi", "birth_year": YEAR, "avatar": "girl_1"},
        headers=auth,
    )
    assert r.status_code == 403
    assert r.json()["detail"]["code"] == "CHILDREN_LIMIT_REACHED"

    # PREMIUM foydalanuvchi (auth_other conftest'da plan=premium) 3 tagacha
    for i in range(3):
        r = await client.post(
            BASE,
            json={"name": f"Bola{i}", "birth_year": YEAR, "avatar": "girl_1"},
            headers=auth_other,
        )
        assert r.status_code == 201
    r = await client.post(
        BASE, json={"name": "To'rtinchi", "birth_year": YEAR, "avatar": "girl_1"},
        headers=auth_other,
    )
    assert r.status_code == 403

"""Umumiy test fixture'lari: async client + JWT auth.

Testlar bazasga DB_URL_TEST (berilmasa DATABASE_URL) orqali ulanadi.
"""

import os
from collections.abc import AsyncIterator

import pytest
from httpx import ASGITransport, AsyncClient

from app.core.security import create_access_token
from app.db.session import session_factory
from app.main import create_app
from app.models.user import User
from uuid_utils import uuid7


@pytest.fixture
def client() -> AsyncClient:
    app = create_app()
    return AsyncClient(transport=ASGITransport(app=app), base_url="http://test")


@pytest.fixture
async def db() -> AsyncIterator:
    async with session_factory() as session:
        yield session


@pytest.fixture
async def user(db) -> User:  # noqa: ANN001
    """Test foydalanuvchisi: telegram_id har testda yangi."""
    u = User(
        id=str(uuid7()),
        telegram_id=-abs(int.from_bytes(os.urandom(4), "big")) - 1,
        telegram_username="tester",
        first_name="Test",
        phone="+998000000000",
        language="uz",
        timezone="Asia/Tashkent",
        plan="free",
    )
    db.add(u)
    await db.commit()
    await db.refresh(u)
    yield u
    # Test tranzaksiyasi yakunlangach tozalanadi
    await db.delete(u)
    await db.commit()


@pytest.fixture
def auth(user: User) -> dict[str, str]:
    token = create_access_token(user.id)
    return {"Authorization": f"Bearer {token}"}


@pytest.fixture
async def user_premium(db) -> User:
    """Premium test foydalanuvchisi."""
    u = User(
        id=str(uuid7()),
        telegram_id=-abs(int.from_bytes(os.urandom(4), "big")) - 2,
        telegram_username="premium",
        first_name="Premium",
        phone="+998000000001",
        language="uz",
        timezone="Asia/Tashkent",
        plan="premium",
    )
    db.add(u)
    await db.commit()
    await db.refresh(u)
    yield u
    await db.delete(u)
    await db.commit()


@pytest.fixture
def auth_other(user_premium: User) -> dict[str, str]:
    token = create_access_token(user_premium.id)
    return {"Authorization": f"Bearer {token}"}

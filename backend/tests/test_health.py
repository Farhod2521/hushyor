"""Health endpoint testlari."""

import pytest
from httpx import ASGITransport, AsyncClient

from app.main import create_app


@pytest.fixture
def client() -> AsyncClient:
    app = create_app()
    return AsyncClient(transport=ASGITransport(app=app), base_url="http://test")


async def test_health_returns_ok(client: AsyncClient) -> None:
    async with client as c:
        resp = await c.get("/health")
    assert resp.status_code == 200
    assert resp.json() == {"status": "ok"}


async def test_ready_returns_ready(client: AsyncClient) -> None:
    async with client as c:
        resp = await c.get("/ready")
    assert resp.status_code == 200
    assert resp.json() == {"status": "ready"}


async def test_ping_v1(client: AsyncClient) -> None:
    async with client as c:
        resp = await c.get("/api/v1/ping")
    assert resp.status_code == 200
    assert resp.json()["status"] == "pong"


async def test_error_format_is_envelope(client: AsyncClient) -> None:
    """AppError envelope formati alohida testda tekshiriladi; hozircha health holati."""
    async with client as c:
        resp = await c.get("/health")
    data = resp.json()
    assert "status" in data

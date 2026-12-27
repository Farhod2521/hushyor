"""API → bot navbati (Redis): vaqt so'rovlari va signallar ota-onaga yetkaziladi."""

from typing import TYPE_CHECKING, cast

from redis.asyncio import Redis
from redis.exceptions import RedisError

from app.core.logging import get_logger

if TYPE_CHECKING:
    from collections.abc import Awaitable

logger = get_logger(__name__)

KEY = "bot:time_requests"
# Navbat bitta: prefikssiz element — vaqt so'rovi.
ALERT_PREFIX = "alert:"


async def push_time_request(redis: Redis, request_id: str) -> None:
    await _push(redis, request_id)


async def push_alert(redis: Redis, alert_id: str) -> None:
    await _push(redis, ALERT_PREFIX + alert_id)


async def _push(redis: Redis, item: str) -> None:
    """Xabar yordamchi imkoniyat: Redis ishlamasa ham ma'lumotning o'zi saqlanadi."""
    try:
        await cast("Awaitable[int]", redis.rpush(KEY, item))
        # Bot uzoq o'chiq tursa, eskirgan xabarlar yig'ilib qolmasin.
        await cast("Awaitable[str]", redis.ltrim(KEY, -1000, -1))
    except RedisError as e:
        logger.warning("bot_queue_push_failed", error=str(e))


async def pop_item(redis: Redis, wait_seconds: int = 2) -> str | None:
    item = await cast("Awaitable[list[str] | None]", redis.blpop([KEY], timeout=wait_seconds))
    return item[1] if item else None

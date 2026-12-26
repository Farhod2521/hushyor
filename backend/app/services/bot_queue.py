"""API → bot navbati (Redis): yangi vaqt so'rovi haqida ota-onaga xabar uchun."""

from typing import TYPE_CHECKING, cast

from redis.asyncio import Redis
from redis.exceptions import RedisError

from app.core.logging import get_logger

if TYPE_CHECKING:
    from collections.abc import Awaitable

logger = get_logger(__name__)

KEY = "bot:time_requests"


async def push_time_request(redis: Redis, request_id: str) -> None:
    """Xabar yordamchi imkoniyat: Redis ishlamasa ham so'rovning o'zi saqlanadi."""
    try:
        await cast("Awaitable[int]", redis.rpush(KEY, request_id))
        # Bot uzoq o'chiq tursa, eskirgan so'rovlar yig'ilib qolmasin.
        await cast("Awaitable[str]", redis.ltrim(KEY, -1000, -1))
    except RedisError as e:
        logger.warning("bot_queue_push_failed", error=str(e))


async def pop_time_request(redis: Redis, wait_seconds: int = 2) -> str | None:
    item = await cast("Awaitable[list[str] | None]", redis.blpop([KEY], timeout=wait_seconds))
    return item[1] if item else None

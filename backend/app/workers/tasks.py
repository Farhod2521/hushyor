"""arq vazifalari (§6.7)."""

from typing import Any

from app.core.logging import get_logger
from app.db.session import session_factory
from app.services import controls

logger = get_logger(__name__)


async def expire_time_requests(ctx: dict[str, Any]) -> int:
    """30 daqiqada javob berilmagan vaqt so'rovlarini `expired` qiladi."""
    async with session_factory() as session:
        count = await controls.expire_requests(session)
    if count:
        logger.info("time_requests_expired", count=count)
    return count

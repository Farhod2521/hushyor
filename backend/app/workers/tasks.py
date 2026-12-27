"""arq vazifalari (§6.7)."""

from datetime import UTC, datetime, timedelta
from typing import Any

from sqlalchemy import delete

from app.core.config import settings
from app.core.logging import get_logger
from app.db.session import session_factory
from app.models.alert import Alert
from app.models.location import Location
from app.models.usage_daily import UsageDaily, UsageHourly
from app.services import alerts, controls

logger = get_logger(__name__)

USAGE_RETENTION_DAYS = 365


async def expire_time_requests(ctx: dict[str, Any]) -> int:
    """30 daqiqada javob berilmagan vaqt so'rovlarini `expired` qiladi."""
    async with session_factory() as session:
        count = await controls.expire_requests(session)
    if count:
        logger.info("time_requests_expired", count=count)
    return count


async def check_offline_devices(ctx: dict[str, Any]) -> int:
    """Uzoq aloqaga chiqmagan telefonlar haqida ota-onaga signal."""
    async with session_factory() as session:
        count = await alerts.check_offline(session)
    if count:
        logger.info("devices_offline", count=count)
    return count


async def purge_old_data(ctx: dict[str, Any]) -> None:
    """Saqlash muddati tugagan ma'lumot o'chiriladi (§14.4)."""
    now = datetime.now(UTC)
    usage_from = controls.today_local() - timedelta(days=USAGE_RETENTION_DAYS)
    location_from = now - timedelta(days=settings.location_retention_days)
    alert_from = now - timedelta(days=settings.event_retention_days)
    async with session_factory() as session:
        for name, query in (
            ("locations", delete(Location).where(Location.recorded_at < location_from)),
            ("alerts", delete(Alert).where(Alert.created_at < alert_from)),
            ("usage_daily", delete(UsageDaily).where(UsageDaily.day < usage_from)),
            ("usage_hourly", delete(UsageHourly).where(UsageHourly.day < usage_from)),
        ):
            result = await session.execute(query)
            logger.info("purged", table=name, rows=getattr(result, "rowcount", None))
        await session.commit()

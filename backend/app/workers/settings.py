"""arq worker sozlamalari (§6.7).

Bosqichlar bilan vazifalar va cron'lar to'ldiriladi.
"""

from collections.abc import Awaitable, Callable
from typing import Any

from arq.connections import RedisSettings
from arq.cron import CronJob, cron

from app.core.config import settings
from app.db import models  # noqa: F401 — FK'lar uchun barcha jadvallar kerak
from app.services.controls import TASHKENT
from app.workers.tasks import check_offline_devices, expire_time_requests, purge_old_data


class WorkerSettings:
    redis_settings = RedisSettings.from_dsn(settings.redis_url)
    functions = [expire_time_requests, check_offline_devices, purge_old_data]
    timezone = TASHKENT
    cron_jobs: list[CronJob | Callable[..., Awaitable[Any]]] = [
        cron(expire_time_requests, minute=set(range(0, 60, 5))),
        cron(check_offline_devices, minute=set(range(2, 60, 5))),
        cron(purge_old_data, hour=3, minute=0),
    ]

    on_startup = None
    on_shutdown = None

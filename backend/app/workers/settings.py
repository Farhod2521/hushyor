"""arq worker sozlamalari (§6.7).

Bosqichlar bilan vazifalar va cron'lar to'ldiriladi.
"""

from collections.abc import Awaitable, Callable
from typing import Any

from arq.connections import RedisSettings
from arq.cron import CronJob, cron

from app.core.config import settings
from app.db import models  # noqa: F401 — FK'lar uchun barcha jadvallar kerak
from app.workers.tasks import expire_time_requests


class WorkerSettings:
    redis_settings = RedisSettings.from_dsn(settings.redis_url)
    functions = [expire_time_requests]
    cron_jobs: list[CronJob | Callable[..., Awaitable[Any]]] = [
        cron(expire_time_requests, minute=set(range(0, 60, 5))),
    ]

    on_startup = None
    on_shutdown = None

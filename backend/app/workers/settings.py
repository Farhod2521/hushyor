"""arq worker sozlamalari (§6.7).

Bosqichlar bilan vazifalar va cron'lar to'ldiriladi.
"""

from collections.abc import Awaitable, Callable
from typing import Any

from arq.connections import RedisSettings
from arq.cron import CronJob

from app.core.config import settings
from app.workers.tasks import noop


class WorkerSettings:
    redis_settings = RedisSettings.from_dsn(settings.redis_url)
    functions = [noop]
    cron_jobs: list[CronJob | Callable[..., Awaitable[Any]]] = []

    on_startup = None
    on_shutdown = None

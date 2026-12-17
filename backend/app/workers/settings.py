"""arq worker sozlamalari (§6.7).

Bosqichlar bilan vazifalar va cron'lar to'ldiriladi.
"""

from arq.connections import RedisSettings

from app.core.config import settings
from app.workers.tasks import noop


class WorkerSettings:
    redis_settings = RedisSettings.from_dsn(settings.redis_url)
    functions = [noop]
    cron_jobs: list = []

    on_startup = None
    on_shutdown = None

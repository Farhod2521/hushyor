"""Ilova sozlamalari — .env dan olinadi (§15.3)."""

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

    app_env: str = "dev"  # dev | staging | prod
    api_public_url: str = "http://localhost:8000"

    database_url: str = "postgresql+asyncpg://hushyor:hushyor@localhost:5432/hushyor"
    redis_url: str = "redis://localhost:6379/0"

    jwt_secret: str = Field(default="change-me-64-bytes", min_length=16)
    jwt_access_ttl_min: int = 15
    jwt_refresh_ttl_days: int = 30

    telegram_bot_token: str = ""
    telegram_bot_username: str = "HushyorBot"
    telegram_webhook_secret: str = "change-me"
    # Admin panel va "Adminga yozish" uchun Telegram ID'lar, vergul bilan.
    telegram_admin_ids: str = ""
    bot_mode: str = "polling"  # polling | webhook

    fcm_project_id: str = ""
    google_application_credentials: str = ""

    force_plan: str = "premium"  # MVP: hamma Premium

    location_retention_days: int = 30
    event_retention_days: int = 90
    device_offline_minutes: int = 60

    blocklist_dir: str = "/data/blocklists"
    log_level: str = "INFO"

    sentry_dsn: str = ""

    @property
    def admin_ids(self) -> list[int]:
        return [int(x) for x in self.telegram_admin_ids.replace(" ", "").split(",") if x]


settings = Settings()

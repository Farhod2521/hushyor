"""Device ORM modeli (HUSHYOR.md §7)."""

from datetime import datetime
from typing import Any

from sqlalchemy import Boolean, DateTime, ForeignKey, SmallInteger, String, func
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column

from app.db.session import Base

DEFAULT_PROTECTION = {
    "accessibility": False,
    "usage": False,
    "vpn": False,
    "admin": False,
    "location": False,
    "notifications": False,
    "battery_unrestricted": False,
    "private_dns_bypass": False,
}


class Device(Base):
    __tablename__ = "devices"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    child_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("children.id", ondelete="CASCADE"), nullable=False, index=True
    )
    token_hash: Mapped[str] = mapped_column(String(64), unique=True, nullable=False)
    manufacturer: Mapped[str | None] = mapped_column(String(64))
    model: Mapped[str | None] = mapped_column(String(64))
    os_version: Mapped[int | None] = mapped_column(SmallInteger)
    app_version: Mapped[str | None] = mapped_column(String(32))
    paired_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
    last_seen_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    battery_level: Mapped[int | None] = mapped_column(SmallInteger)
    is_charging: Mapped[bool | None] = mapped_column(Boolean)
    # Migratsiyada JSONB (d9e3f4a5b6c7): asyncpg dict qaytaradi.
    protection_json: Mapped[dict[str, Any]] = mapped_column(
        "protection", JSONB, server_default="{}", nullable=False
    )
    status: Mapped[str] = mapped_column(String(16), server_default="active", nullable=False)
    unlinked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    offline_alerted_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    @property
    def protection(self) -> dict[str, Any]:
        return {**DEFAULT_PROTECTION, **(self.protection_json or {})}

    @protection.setter
    def protection(self, value: dict[str, Any]) -> None:
        self.protection_json = dict(value)

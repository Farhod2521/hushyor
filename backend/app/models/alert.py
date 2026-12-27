"""Alert ORM modeli — ota-onaga signallar (HUSHYOR.md §7, §8.7).

Matn saqlanmaydi: ilova va bot uni `type` va `payload` dan o'z tilida tuzadi.
"""

from datetime import datetime
from typing import Any

from sqlalchemy import DateTime, ForeignKey, Index, String, func
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column

from app.db.session import Base


class Alert(Base):
    __tablename__ = "alerts"
    __table_args__ = (Index("ix_alerts_parent_id_id", "parent_id", "id"),)

    # uuid7: id bo'yicha tartib — vaqt bo'yicha tartib.
    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    parent_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    child_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("children.id", ondelete="CASCADE"), nullable=False, index=True
    )
    # place_enter | place_exit | limit_reached | protection_disabled | device_offline
    type: Mapped[str] = mapped_column(String(64), nullable=False)
    # info | important | urgent
    severity: Mapped[str] = mapped_column(String(16), nullable=False)
    payload: Mapped[dict[str, Any]] = mapped_column(JSONB, server_default="{}", nullable=False)
    # Bir hodisa uchun ikkinchi signal yaratilmaydi.
    dedupe_key: Mapped[str | None] = mapped_column(String(255), unique=True)
    occurred_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )
    read_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

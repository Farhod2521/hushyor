"""Schedule ORM modeli (HUSHYOR.md §7)."""

from datetime import datetime, time

from sqlalchemy import ARRAY, Boolean, DateTime, ForeignKey, SmallInteger, String, func
from sqlalchemy.orm import Mapped, mapped_column

from app.db.session import Base


class Schedule(Base):
    __tablename__ = "schedules"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    child_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("children.id", ondelete="CASCADE"), nullable=False, index=True
    )
    kind: Mapped[str] = mapped_column(String(16), nullable=False)
    # sleep | school | family | custom
    title: Mapped[str] = mapped_column(String(64), nullable=False)
    start_local: Mapped[time] = mapped_column(nullable=False)
    end_local: Mapped[time] = mapped_column(nullable=False)
    days: Mapped[int] = mapped_column(SmallInteger, server_default="127", nullable=False)
    enabled: Mapped[bool] = mapped_column(Boolean, server_default="true", nullable=False)
    allowed_packages: Mapped[list[str]] = mapped_column(
        ARRAY(String(128)), server_default="{}", nullable=False
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now()
    )

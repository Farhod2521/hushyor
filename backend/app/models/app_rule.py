"""AppRule ORM modeli (HUSHYOR.md §7)."""

from datetime import datetime

from sqlalchemy import DateTime, ForeignKey, SmallInteger, String, UniqueConstraint, func
from sqlalchemy.orm import Mapped, mapped_column

from app.db.session import Base


class AppRule(Base):
    __tablename__ = "app_rules"
    __table_args__ = (UniqueConstraint("child_id", "package_name"),)

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    child_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("children.id", ondelete="CASCADE"), nullable=False, index=True
    )
    package_name: Mapped[str] = mapped_column(String(128), nullable=False)
    # allowed | blocked | limited
    mode: Mapped[str] = mapped_column(String(16), nullable=False)
    daily_limit_minutes: Mapped[int | None] = mapped_column(SmallInteger)
    days: Mapped[int] = mapped_column(
        SmallInteger, server_default="127", nullable=False
    )  # bitmask Du=1..Ya=64
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now()
    )

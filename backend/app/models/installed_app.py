"""InstalledApp ORM modeli — farzand qurilmasidagi ilovalar (HUSHYOR.md §7)."""

from datetime import datetime

from sqlalchemy import Boolean, DateTime, ForeignKey, Integer, String, Text, UniqueConstraint, func
from sqlalchemy.orm import Mapped, mapped_column

from app.db.session import Base


class InstalledApp(Base):
    __tablename__ = "installed_apps"
    __table_args__ = (UniqueConstraint("device_id", "package_name"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    device_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("devices.id", ondelete="CASCADE"), nullable=False, index=True
    )
    package_name: Mapped[str] = mapped_column(String(128), nullable=False)
    label: Mapped[str] = mapped_column(String(128), nullable=False)
    # social | games | video | education | other
    category: Mapped[str] = mapped_column(String(16), nullable=False, server_default="other")
    is_gambling: Mapped[bool] = mapped_column(Boolean, nullable=False, server_default="false")
    # Kichik PNG ikonka (base64), qurilma faqat o'zgarganda yuboradi.
    icon_base64: Mapped[str | None] = mapped_column(Text)
    first_seen_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
    last_seen_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
    removed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

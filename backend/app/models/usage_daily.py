"""UsageDaily va UsageHourly ORM modellari (HUSHYOR.md §7).

Qurilma har sinxronlashda kunning to'liq yig'indisini yuboradi (upsert),
shuning uchun takroriy yuborish natijani o'zgartirmaydi.
"""

from datetime import date, datetime

from sqlalchemy import (
    Date,
    DateTime,
    ForeignKey,
    Integer,
    SmallInteger,
    String,
    UniqueConstraint,
    func,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.db.session import Base


class UsageDaily(Base):
    __tablename__ = "usage_daily"
    __table_args__ = (UniqueConstraint("device_id", "day", "package_name"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    device_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("devices.id", ondelete="CASCADE"), nullable=False, index=True
    )
    day: Mapped[date] = mapped_column(Date, nullable=False)
    package_name: Mapped[str] = mapped_column(String(128), nullable=False)
    foreground_seconds: Mapped[int] = mapped_column(Integer, nullable=False)
    launches: Mapped[int] = mapped_column(Integer, server_default="0", nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now()
    )


class UsageHourly(Base):
    """Bosh sahifa grafigi uchun: soat (qurilma mahalliy vaqti) bo'yicha."""

    __tablename__ = "usage_hourly"
    __table_args__ = (UniqueConstraint("device_id", "day", "hour", "package_name"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    device_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("devices.id", ondelete="CASCADE"), nullable=False, index=True
    )
    day: Mapped[date] = mapped_column(Date, nullable=False)
    hour: Mapped[int] = mapped_column(SmallInteger, nullable=False)
    package_name: Mapped[str] = mapped_column(String(128), nullable=False)
    seconds: Mapped[int] = mapped_column(Integer, nullable=False)

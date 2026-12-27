"""Joylar (geofence) ORM modellari (HUSHYOR.md §7)."""

from datetime import datetime

from sqlalchemy import Boolean, DateTime, ForeignKey, SmallInteger, String
from sqlalchemy.orm import Mapped, mapped_column

from app.db.session import Base


class Place(Base):
    __tablename__ = "places"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    child_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("children.id", ondelete="CASCADE"), nullable=False, index=True
    )
    name: Mapped[str] = mapped_column(String(64), nullable=False)
    # home | school | other
    kind: Mapped[str] = mapped_column(String(16), server_default="other", nullable=False)
    lat: Mapped[float]
    lon: Mapped[float]
    radius_m: Mapped[int] = mapped_column(SmallInteger, nullable=False)
    notify_enter: Mapped[bool] = mapped_column(Boolean, server_default="true", nullable=False)
    notify_exit: Mapped[bool] = mapped_column(Boolean, server_default="false", nullable=False)


class PlacePresence(Base):
    """Qator bor — qurilma hozir shu joyda."""

    __tablename__ = "place_presence"

    place_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("places.id", ondelete="CASCADE"), primary_key=True
    )
    device_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("devices.id", ondelete="CASCADE"), primary_key=True, index=True
    )
    entered_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)

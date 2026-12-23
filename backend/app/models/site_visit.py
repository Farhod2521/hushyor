"""SiteVisit ORM modeli: farzand brauzerda ochgan saytlar (kun bo'yicha).

Faqat sayt nomi (domen) saqlanadi — to'liq manzil va sahifa matni emas.
Qurilma har sinxronlashda kunning to'liq ro'yxatini yuboradi (upsert).
"""

from datetime import date, datetime

from sqlalchemy import (
    Date,
    DateTime,
    ForeignKey,
    Integer,
    String,
    UniqueConstraint,
    func,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.db.session import Base


class SiteVisit(Base):
    __tablename__ = "site_visits"
    __table_args__ = (UniqueConstraint("device_id", "day", "domain"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    device_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("devices.id", ondelete="CASCADE"), nullable=False, index=True
    )
    day: Mapped[date] = mapped_column(Date, nullable=False)
    domain: Mapped[str] = mapped_column(String(253), nullable=False)
    visits: Mapped[int] = mapped_column(Integer, server_default="0", nullable=False)
    seconds: Mapped[int] = mapped_column(Integer, server_default="0", nullable=False)
    # Qaysi brauzerda ochilgani (eng so'nggi).
    browser: Mapped[str | None] = mapped_column(String(128))
    first_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    last_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now()
    )

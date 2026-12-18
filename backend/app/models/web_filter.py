"""WebFilter ORM modeli (HUSHYOR.md §7, §8.6)."""

from sqlalchemy import ARRAY, Boolean, ForeignKey, String, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column

from app.db.session import Base


class WebFilter(Base):
    __tablename__ = "web_filters"
    __table_args__ = (UniqueConstraint("child_id"),)

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    child_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("children.id", ondelete="CASCADE"), nullable=False, index=True
    )
    block_adult: Mapped[bool] = mapped_column(Boolean, server_default="true", nullable=False)
    block_gambling: Mapped[bool] = mapped_column(Boolean, server_default="true", nullable=False)
    force_safe_search: Mapped[bool] = mapped_column(
        Boolean, server_default="true", nullable=False
    )
    custom_blocked: Mapped[list[str]] = mapped_column(
        ARRAY(String(255)), server_default="{}", nullable=False
    )
    custom_allowed: Mapped[list[str]] = mapped_column(
        ARRAY(String(255)), server_default="{}", nullable=False
    )

"""App rules, schedules, web_filters — migratsiya.

revision: e0f4a5b6c7d8
down_revision: d9e3f4a5b6c7
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "e0f4a5b6c7d8"
down_revision: str | None = "d9e3f4a5b6c7"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "app_rules",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("child_id", sa.String(36), sa.ForeignKey("children.id", ondelete="CASCADE"), nullable=False),
        sa.Column("package_name", sa.String(128), nullable=False),
        sa.Column("mode", sa.String(16), nullable=False),
        sa.Column("daily_limit_minutes", sa.SmallInteger, nullable=True),
        sa.Column("days", sa.SmallInteger, nullable=False, server_default="127"),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.UniqueConstraint("child_id", "package_name", name="uq_app_rules_child_package"),
    )
    op.create_index("ix_app_rules_child_id", "app_rules", ["child_id"])

    op.create_table(
        "schedules",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("child_id", sa.String(36), sa.ForeignKey("children.id", ondelete="CASCADE"), nullable=False),
        sa.Column("kind", sa.String(16), nullable=False),
        sa.Column("title", sa.String(64), nullable=False),
        sa.Column("start_local", sa.Time, nullable=False),
        sa.Column("end_local", sa.Time, nullable=False),
        sa.Column("days", sa.SmallInteger, nullable=False, server_default="127"),
        sa.Column("enabled", sa.Boolean, nullable=False, server_default=sa.text("true")),
        sa.Column("allowed_packages", postgresql.ARRAY(sa.String(128)), nullable=False, server_default="{}"),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
    )
    op.create_index("ix_schedules_child_id", "schedules", ["child_id"])

    op.create_table(
        "web_filters",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("child_id", sa.String(36), sa.ForeignKey("children.id", ondelete="CASCADE"), nullable=False),
        sa.Column("block_adult", sa.Boolean, nullable=False, server_default=sa.text("true")),
        sa.Column("block_gambling", sa.Boolean, nullable=False, server_default=sa.text("true")),
        sa.Column("force_safe_search", sa.Boolean, nullable=False, server_default=sa.text("true")),
        sa.Column("custom_blocked", postgresql.ARRAY(sa.String(255)), nullable=False, server_default="{}"),
        sa.Column("custom_allowed", postgresql.ARRAY(sa.String(255)), nullable=False, server_default="{}"),
        sa.UniqueConstraint("child_id", name="uq_web_filters_child"),
    )
    op.create_index("ix_web_filters_child_id", "web_filters", ["child_id"])


def downgrade() -> None:
    op.drop_table("web_filters")
    op.drop_table("schedules")
    op.drop_table("app_rules")

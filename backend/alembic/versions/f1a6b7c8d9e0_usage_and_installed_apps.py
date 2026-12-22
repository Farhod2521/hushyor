"""Usage (kunlik va soatlik) va installed_apps jadvallari.

revision: f1a6b7c8d9e0
down_revision: e0f4a5b6c7d8
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "f1a6b7c8d9e0"
down_revision: str | None = "e0f4a5b6c7d8"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "installed_apps",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column(
            "device_id",
            sa.String(36),
            sa.ForeignKey("devices.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("package_name", sa.String(128), nullable=False),
        sa.Column("label", sa.String(128), nullable=False),
        sa.Column("category", sa.String(16), server_default="other", nullable=False),
        sa.Column("is_gambling", sa.Boolean(), server_default="false", nullable=False),
        sa.Column("icon_base64", sa.Text()),
        sa.Column("first_seen_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
        sa.Column("last_seen_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
        sa.Column("removed_at", sa.DateTime(timezone=True)),
        sa.UniqueConstraint(
            "device_id", "package_name", name="uq_installed_apps_device_package"
        ),
    )
    op.create_index("ix_installed_apps_device_id", "installed_apps", ["device_id"])

    op.create_table(
        "usage_daily",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column(
            "device_id",
            sa.String(36),
            sa.ForeignKey("devices.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("day", sa.Date(), nullable=False),
        sa.Column("package_name", sa.String(128), nullable=False),
        sa.Column("foreground_seconds", sa.Integer(), nullable=False),
        sa.Column("launches", sa.Integer(), server_default="0", nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
        sa.UniqueConstraint(
            "device_id", "day", "package_name", name="uq_usage_daily_device_day_package"
        ),
    )
    op.create_index("ix_usage_daily_device_id", "usage_daily", ["device_id"])

    op.create_table(
        "usage_hourly",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column(
            "device_id",
            sa.String(36),
            sa.ForeignKey("devices.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("day", sa.Date(), nullable=False),
        sa.Column("hour", sa.SmallInteger(), nullable=False),
        sa.Column("package_name", sa.String(128), nullable=False),
        sa.Column("seconds", sa.Integer(), nullable=False),
        sa.UniqueConstraint(
            "device_id",
            "day",
            "hour",
            "package_name",
            name="uq_usage_hourly_device_day_hour_package",
        ),
    )
    op.create_index("ix_usage_hourly_device_id", "usage_hourly", ["device_id"])


def downgrade() -> None:
    op.drop_table("usage_hourly")
    op.drop_table("usage_daily")
    op.drop_table("installed_apps")

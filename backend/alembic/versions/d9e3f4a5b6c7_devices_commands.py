"""Pairing uchun arxitektura migratsiyasi: devices, commands jadvallari.

revision: d9e3f4a5b6c7
down_revision: c8d2e3f4a5b6
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "d9e3f4a5b6c7"
down_revision: str | None = "c8d2e3f4a5b6"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

PROTECTION = '{"accessibility":false,"usage":false,"vpn":false,"admin":false,"location":false,"notifications":false,"battery_unrestricted":false,"private_dns_bypass":false}'


def upgrade() -> None:
    op.create_table(
        "devices",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column(
            "child_id",
            sa.String(36),
            sa.ForeignKey("children.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("token_hash", sa.String(64), unique=True, nullable=False),
        sa.Column("manufacturer", sa.String(64), nullable=True),
        sa.Column("model", sa.String(64), nullable=True),
        sa.Column("os_version", sa.SmallInteger, nullable=True),
        sa.Column("app_version", sa.String(32), nullable=True),
        sa.Column("paired_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("last_seen_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("battery_level", sa.SmallInteger, nullable=True),
        sa.Column("is_charging", sa.Boolean, nullable=True),
        sa.Column("protection", postgresql.JSONB, nullable=False, server_default=PROTECTION),
        sa.Column("status", sa.String(16), nullable=False, server_default="active"),
        sa.Column("unlinked_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("offline_alerted_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.create_index("ix_devices_child_id", "devices", ["child_id"])

    op.create_table(
        "commands",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column(
            "child_id",
            sa.String(36),
            sa.ForeignKey("children.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("device_id", sa.String(36), sa.ForeignKey("devices.id", ondelete="SET NULL"), nullable=True),
        sa.Column("type", sa.String(32), nullable=False),
        sa.Column("payload", postgresql.JSONB, nullable=False, server_default=sa.text("'{}'::jsonb")),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("acked_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.create_index("ix_commands_child_id", "commands", ["child_id"])


def downgrade() -> None:
    op.drop_table("commands")
    op.drop_table("devices")

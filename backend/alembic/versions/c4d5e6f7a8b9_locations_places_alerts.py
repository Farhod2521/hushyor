"""M5: joylashuv nuqtalari, joylar (geofence) va signallar.

revision: c4d5e6f7a8b9
down_revision: b3c4d5e6f7a8
"""

from collections.abc import Sequence

import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import JSONB

from alembic import op

revision: str = "c4d5e6f7a8b9"
down_revision: str | None = "b3c4d5e6f7a8"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def _fk(name: str, target: str, **kw: object) -> sa.Column:
    return sa.Column(
        name, sa.String(36), sa.ForeignKey(f"{target}.id", ondelete="CASCADE"), **kw
    )


def upgrade() -> None:
    op.create_table(
        "locations",
        sa.Column("id", sa.BigInteger(), primary_key=True, autoincrement=True),
        _fk("device_id", "devices", nullable=False),
        sa.Column("recorded_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("lat", sa.Float(), nullable=False),
        sa.Column("lon", sa.Float(), nullable=False),
        sa.Column("accuracy_m", sa.Float()),
        sa.Column("speed_mps", sa.Float()),
        sa.Column("battery", sa.SmallInteger()),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
        sa.UniqueConstraint("device_id", "recorded_at", name="uq_locations_device_recorded"),
    )
    op.create_index("ix_locations_recorded_at", "locations", ["recorded_at"])
    op.create_table(
        "places",
        sa.Column("id", sa.String(36), primary_key=True),
        _fk("child_id", "children", nullable=False),
        sa.Column("name", sa.String(64), nullable=False),
        sa.Column("kind", sa.String(16), server_default="other", nullable=False),
        sa.Column("lat", sa.Float(), nullable=False),
        sa.Column("lon", sa.Float(), nullable=False),
        sa.Column("radius_m", sa.SmallInteger(), nullable=False),
        sa.Column("notify_enter", sa.Boolean(), server_default="true", nullable=False),
        sa.Column("notify_exit", sa.Boolean(), server_default="false", nullable=False),
    )
    op.create_index("ix_places_child_id", "places", ["child_id"])
    op.create_table(
        "place_presence",
        _fk("place_id", "places", primary_key=True),
        _fk("device_id", "devices", primary_key=True),
        sa.Column("entered_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_place_presence_device_id", "place_presence", ["device_id"])
    op.create_table(
        "alerts",
        sa.Column("id", sa.String(36), primary_key=True),
        _fk("parent_id", "users", nullable=False),
        _fk("child_id", "children", nullable=False),
        sa.Column("type", sa.String(64), nullable=False),
        sa.Column("severity", sa.String(16), nullable=False),
        sa.Column("payload", JSONB(), server_default="{}", nullable=False),
        sa.Column("dedupe_key", sa.String(255), unique=True),
        sa.Column("occurred_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.Column("read_at", sa.DateTime(timezone=True)),
    )
    op.create_index("ix_alerts_parent_id_id", "alerts", ["parent_id", "id"])
    op.create_index("ix_alerts_child_id", "alerts", ["child_id"])


def downgrade() -> None:
    for table in ("alerts", "place_presence", "places", "locations"):
        op.drop_table(table)

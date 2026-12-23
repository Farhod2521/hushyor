"""site_visits jadvali: farzand ochgan saytlar (domen, kun bo'yicha).

revision: a2b3c4d5e6f7
down_revision: f1a6b7c8d9e0
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

revision: str = "a2b3c4d5e6f7"
down_revision: str | None = "f1a6b7c8d9e0"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "site_visits",
        sa.Column("id", sa.Integer(), primary_key=True, autoincrement=True),
        sa.Column(
            "device_id",
            sa.String(36),
            sa.ForeignKey("devices.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("day", sa.Date(), nullable=False),
        sa.Column("domain", sa.String(253), nullable=False),
        sa.Column("visits", sa.Integer(), server_default="0", nullable=False),
        sa.Column("seconds", sa.Integer(), server_default="0", nullable=False),
        sa.Column("browser", sa.String(128)),
        sa.Column("first_at", sa.DateTime(timezone=True)),
        sa.Column("last_at", sa.DateTime(timezone=True)),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
        sa.UniqueConstraint("device_id", "day", "domain", name="uq_site_visits_device_day_domain"),
    )
    op.create_index("ix_site_visits_device_id", "site_visits", ["device_id"])


def downgrade() -> None:
    op.drop_index("ix_site_visits_device_id", table_name="site_visits")
    op.drop_table("site_visits")

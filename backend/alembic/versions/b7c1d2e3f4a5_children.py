"""children jadvali (HUSHYOR.md §7).

revision: b7c1d2e3f4a5
down_revision: a5a15a0b5506
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "b7c1d2e3f4a5"
down_revision: str | None = "a5a15a0b5506"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

AVATARS = [
    "boy_1", "boy_2", "boy_3", "boy_4",
    "girl_1", "girl_2", "girl_3", "girl_4",
]


def upgrade() -> None:
    op.create_table(
        "children",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column(
            "parent_id",
            sa.String(36),
            sa.ForeignKey("users.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("name", sa.String(64), nullable=False),
        sa.Column("birth_year", sa.SmallInteger, nullable=False),
        sa.Column("avatar", sa.String(16), nullable=False),
        sa.Column("policy_version", sa.Integer, nullable=False, server_default="1"),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column("deleted_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.create_index("ix_children_parent_id", "children", ["parent_id"])
    op.create_check_constraint(
        "ck_children_birth_year",
        "children",
        sa.text("birth_year BETWEEN 2000 AND 2025"),
    )
    op.create_check_constraint(
        "ck_children_avatar",
        "children",
        sa.text(
            "avatar IN ('"
            + "','".join(AVATARS)
            + "')"
        ),
    )


def downgrade() -> None:
    op.drop_table("children")

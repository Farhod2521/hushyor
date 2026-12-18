"""users.push_token (HUSHYOR.md §8.2)

revision: c8d2e3f4a5b6
down_revision: b7c1d2e3f4a5
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "c8d2e3f4a5b6"
down_revision: str | None = "b7c1d2e3f4a5"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "users", sa.Column("push_token", sa.String(256), nullable=True)
    )


def downgrade() -> None:
    op.drop_column("users", "push_token")

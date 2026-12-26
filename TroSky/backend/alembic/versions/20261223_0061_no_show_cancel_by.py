"""How long a passenger has to cancel once they missed every vehicle they
could be moved to: ``bookings.no_show_cancel_by``. The booking is cancelled
for them after it (see ``NoShowService``).

Rollback: ``downgrade()`` drops the column. A booking waiting out its minutes
is then moved to another vehicle instead.

Revision ID: 20261223_0061
Revises: 20261223_0060
Create Date: 2026-12-23 09:00:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

# revision identifiers, used by Alembic.
revision: str = "20261223_0061"
down_revision: str | None = "20261223_0060"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "bookings", sa.Column("no_show_cancel_by", sa.TIMESTAMP(timezone=True), nullable=True)
    )


def downgrade() -> None:
    op.drop_column("bookings", "no_show_cancel_by")

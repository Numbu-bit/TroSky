"""The platform fee within TroSky's share of the fare.

``bookings.platform_fee_in_fare``: 3% of the fare at first, fixed when the
seat is booked. Bookings made before keep the fee they paid on top
(``platform_fee``) and 0 here.

Rollback: ``downgrade()`` drops the column; the reports then count no
platform fee for bookings made since.

Revision ID: 20261223_0062
Revises: 20261223_0061
Create Date: 2026-12-23 10:30:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

# revision identifiers, used by Alembic.
revision: str = "20261223_0062"
down_revision: str | None = "20261223_0061"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "bookings",
        sa.Column("platform_fee_in_fare", sa.Numeric(12, 2), nullable=False, server_default="0"),
    )
    op.create_check_constraint(
        "platform_fee_in_fare_non_negative", "bookings", "platform_fee_in_fare >= 0"
    )


def downgrade() -> None:
    op.drop_constraint("platform_fee_in_fare_non_negative", "bookings", type_="check")
    op.drop_column("bookings", "platform_fee_in_fare")

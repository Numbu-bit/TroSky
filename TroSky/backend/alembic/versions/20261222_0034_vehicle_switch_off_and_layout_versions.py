"""A vehicle its owner can switch off, and seat layouts kept once used.

* ``vehicles.is_active`` (default true, so every vehicle stays in service):
  switched off by its owner, as ``fleets.is_active`` already was; either
  stops new trips and bookings.
* ``vehicle_seat_layouts.retired_at``: replacing a layout that bookings used
  keeps it, retired, instead of deleting it (which failed, as bookings
  point at its seats). The one-layout-per-vehicle constraint becomes a
  partial unique index over layouts not retired.

Rollback: ``downgrade()`` deletes retired layouts that nothing points at,
restores the unique constraint (it fails while a vehicle still has a
retired layout that bookings use: those bookings would lose their seats)
and drops both columns.

Revision ID: 20261222_0034
Revises: 20261221_0032
Create Date: 2026-12-22 15:00:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

# revision identifiers, used by Alembic.
revision: str = "20261222_0034"
down_revision: str | None = "20261221_0032"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "vehicles",
        sa.Column("is_active", sa.Boolean(), nullable=False, server_default=sa.text("true")),
    )
    op.add_column(
        "vehicle_seat_layouts",
        sa.Column("retired_at", sa.TIMESTAMP(timezone=True), nullable=True),
    )
    op.drop_constraint(
        "uq_vehicle_seat_layouts_vehicle_id", "vehicle_seat_layouts", type_="unique"
    )
    op.create_index(
        "uq_vehicle_seat_layouts_vehicle_current",
        "vehicle_seat_layouts",
        ["vehicle_id"],
        unique=True,
        postgresql_where=sa.text("retired_at IS NULL"),
    )


def downgrade() -> None:
    op.execute(
        """
        DELETE FROM vehicle_seat_layouts AS l
        WHERE l.retired_at IS NOT NULL
          AND NOT EXISTS (
            SELECT 1 FROM vehicle_seats s
            WHERE s.layout_id = l.id
              AND (EXISTS (SELECT 1 FROM booking_passengers b WHERE b.seat_id = s.id)
                OR EXISTS (SELECT 1 FROM seat_reservations r WHERE r.seat_id = s.id))
          )
        """
    )
    op.drop_index("uq_vehicle_seat_layouts_vehicle_current", table_name="vehicle_seat_layouts")
    op.create_unique_constraint(
        "uq_vehicle_seat_layouts_vehicle_id", "vehicle_seat_layouts", ["vehicle_id"]
    )
    op.drop_column("vehicle_seat_layouts", "retired_at")
    op.drop_column("vehicles", "is_active")

"""No-shows, drivers rating passengers, and drivers gone quiet.

* ``booking_passengers.no_show_at`` / ``no_show_by``: the vehicle came and
  they weren't there. ``bookings.no_show_count`` counts how often that ended
  a booking's ride, and ``bookings.next_vehicle_since`` is set while it waits
  for a next vehicle with room.
* ``driver_action_kind`` gains ``passenger_no_show``.
* ``passenger_ratings``: a driver's rating of whoever booked.
* ``drivers.last_seen_at``: when the driver's app last called. Drivers online
  now count as seen now, so the first sweep takes nobody offline by mistake.

Rollback: ``downgrade()`` drops the columns and the table and deletes the
``passenger_no_show`` rows of the log, which the previous code could not
read. The enum value stays: PostgreSQL cannot drop one, and an unused one is
harmless.

Revision ID: 20261222_0042
Revises: 20261222_0041
Create Date: 2026-12-22 22:30:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

# revision identifiers, used by Alembic.
revision: str = "20261222_0042"
down_revision: str | None = "20261222_0041"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

_TIMESTAMP = sa.TIMESTAMP(timezone=True)


def upgrade() -> None:
    # PostgreSQL 12+ allows ADD VALUE inside the migration's transaction, as
    # long as nothing here uses the new value.
    op.execute("ALTER TYPE driver_action_kind ADD VALUE IF NOT EXISTS 'passenger_no_show'")

    op.add_column("booking_passengers", sa.Column("no_show_at", _TIMESTAMP, nullable=True))
    op.add_column("booking_passengers", sa.Column("no_show_by", sa.Uuid(), nullable=True))
    op.create_foreign_key(
        "fk_booking_passengers_no_show_by_users",
        "booking_passengers",
        "users",
        ["no_show_by"],
        ["id"],
        ondelete="SET NULL",
    )

    op.add_column(
        "bookings",
        sa.Column("no_show_count", sa.SmallInteger(), server_default="0", nullable=False),
    )
    op.add_column("bookings", sa.Column("next_vehicle_since", _TIMESTAMP, nullable=True))
    op.create_check_constraint(
        op.f("ck_bookings_no_show_count_non_negative"), "bookings", "no_show_count >= 0"
    )
    op.create_index(
        "ix_bookings_next_vehicle_since",
        "bookings",
        ["next_vehicle_since"],
        postgresql_where=sa.text("next_vehicle_since IS NOT NULL"),
    )

    op.add_column("drivers", sa.Column("last_seen_at", _TIMESTAMP, nullable=True))
    op.execute("UPDATE drivers SET last_seen_at = now() WHERE is_online")

    op.create_table(
        "passenger_ratings",
        sa.Column("id", sa.Uuid(), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.Column("booking_id", sa.Uuid(), nullable=False),
        sa.Column("trip_id", sa.Uuid(), nullable=False),
        sa.Column("passenger_id", sa.Uuid(), nullable=False),
        sa.Column("driver_id", sa.Uuid(), nullable=True),
        sa.Column("score", sa.SmallInteger(), nullable=False),
        sa.Column("comment", sa.String(length=500), nullable=True),
        sa.Column("created_at", _TIMESTAMP, server_default=sa.text("now()"), nullable=False),
        sa.Column("updated_at", _TIMESTAMP, server_default=sa.text("now()"), nullable=False),
        sa.PrimaryKeyConstraint("id", name="pk_passenger_ratings"),
        sa.ForeignKeyConstraint(
            ["booking_id"],
            ["bookings.id"],
            name="fk_passenger_ratings_booking_id_bookings",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["trip_id"],
            ["trips.id"],
            name="fk_passenger_ratings_trip_id_trips",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["passenger_id"],
            ["users.id"],
            name="fk_passenger_ratings_passenger_id_users",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["driver_id"],
            ["drivers.id"],
            name="fk_passenger_ratings_driver_id_drivers",
            ondelete="SET NULL",
        ),
        sa.UniqueConstraint("booking_id", name="uq_passenger_ratings_booking_id"),
        sa.CheckConstraint(
            "score >= 1 AND score <= 5",
            name=op.f("ck_passenger_ratings_score_between_1_and_5"),
        ),
    )
    op.create_index("ix_passenger_ratings_passenger_id", "passenger_ratings", ["passenger_id"])


def downgrade() -> None:
    op.drop_table("passenger_ratings")
    op.drop_column("drivers", "last_seen_at")
    op.drop_index("ix_bookings_next_vehicle_since", table_name="bookings")
    op.drop_constraint(
        op.f("ck_bookings_no_show_count_non_negative"), "bookings", type_="check"
    )
    op.drop_column("bookings", "next_vehicle_since")
    op.drop_column("bookings", "no_show_count")
    op.drop_constraint(
        "fk_booking_passengers_no_show_by_users", "booking_passengers", type_="foreignkey"
    )
    op.drop_column("booking_passengers", "no_show_by")
    op.drop_column("booking_passengers", "no_show_at")
    op.execute("DELETE FROM driver_actions WHERE kind = 'passenger_no_show'")

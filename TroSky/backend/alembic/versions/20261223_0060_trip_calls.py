"""Calls between a passenger and their driver: the ``trip_calls`` table.

They talk through the app, so neither sees the other's phone number. Each
row is one call: who called whom about which booking, and how it went.

Rollback: ``downgrade()`` drops the table and the ``call_status`` type, and
with them the call history.

Revision ID: 20261223_0060
Revises: 20261222_0050
Create Date: 2026-12-22 23:00:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision: str = "20261223_0060"
down_revision: str | None = "20261222_0050"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

_STATUSES = ("ringing", "answered", "ended", "declined", "missed", "cancelled")
_LIVE = sa.text("status IN ('ringing', 'answered')")


def _time(name: str, **options: object) -> sa.Column:
    return sa.Column(name, sa.TIMESTAMP(timezone=True), **options)


def _link(name: str, target: str) -> sa.Column:
    return sa.Column(name, sa.Uuid(), sa.ForeignKey(target, ondelete="CASCADE"), nullable=False)


def upgrade() -> None:
    sa.Enum(*_STATUSES, name="call_status", native_enum=True).create(op.get_bind(), checkfirst=True)
    op.create_table(
        "trip_calls",
        sa.Column("id", sa.Uuid(), primary_key=True, server_default=sa.func.gen_random_uuid()),
        _link("trip_id", "trips.id"),
        _link("booking_id", "bookings.id"),
        _link("passenger_id", "users.id"),
        _link("driver_user_id", "users.id"),
        _link("caller_id", "users.id"),
        sa.Column(
            "status",
            postgresql.ENUM(*_STATUSES, name="call_status", create_type=False),
            nullable=False,
        ),
        sa.Column("room_name", sa.String(length=64), nullable=False, unique=True),
        _time("expires_at", nullable=False),
        _time("answered_at", nullable=True),
        _time("ended_at", nullable=True),
        _time("created_at", server_default=sa.func.now(), nullable=False),
        _time("updated_at", server_default=sa.func.now(), nullable=False),
    )
    op.create_index("ix_trip_calls_trip_id", "trip_calls", ["trip_id"])
    op.create_index("ix_trip_calls_booking_id", "trip_calls", ["booking_id"])
    op.create_index(
        "uq_trip_calls_live_passenger",
        "trip_calls",
        ["passenger_id"],
        unique=True,
        postgresql_where=_LIVE,
    )
    op.create_index(
        "uq_trip_calls_live_driver",
        "trip_calls",
        ["driver_user_id"],
        unique=True,
        postgresql_where=_LIVE,
    )


def downgrade() -> None:
    op.drop_table("trip_calls")
    sa.Enum(name="call_status").drop(op.get_bind(), checkfirst=True)

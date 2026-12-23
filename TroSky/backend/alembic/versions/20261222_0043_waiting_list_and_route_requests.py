"""The waiting list, route requests, and changing the phone number.

* ``waiting_list_entries``: people waiting for a seat on a full stretch.
* ``route_requests``: rides TroSky doesn't run yet, as passengers asked.
* ``otp_purpose`` gains ``phone_change``.

Rollback: ``downgrade()`` drops both tables and deletes the ``phone_change``
codes, which the previous code could not read. The enum value stays:
PostgreSQL cannot drop one, and an unused one is harmless.

Revision ID: 20261222_0043
Revises: 20261222_0042
Create Date: 2026-12-22 23:30:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision: str = "20261222_0043"
down_revision: str | None = "20261222_0042"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

_TIMESTAMP = sa.TIMESTAMP(timezone=True)
_ACTIVE = sa.text("status IN ('waiting', 'offered')")
_WAITING = postgresql.ENUM(
    "waiting", "offered", "booked", "left", "expired", name="waiting_status", create_type=False
)
_REQUEST = postgresql.ENUM(
    "open", "planned", "added", "declined", name="route_request_status", create_type=False
)


def _audit() -> list[sa.Column[object]]:
    return [
        sa.Column("created_at", _TIMESTAMP, server_default=sa.text("now()"), nullable=False),
        sa.Column("updated_at", _TIMESTAMP, server_default=sa.text("now()"), nullable=False),
    ]


def _to(table: str, column: str, target: str, ondelete: str) -> sa.ForeignKeyConstraint:
    return sa.ForeignKeyConstraint(
        [column], [f"{target}.id"], name=f"fk_{table}_{column}_{target}", ondelete=ondelete
    )


def upgrade() -> None:
    # PostgreSQL 12+ allows ADD VALUE inside the migration's transaction, as
    # long as nothing here uses the new value.
    op.execute("ALTER TYPE otp_purpose ADD VALUE IF NOT EXISTS 'phone_change'")
    bind = op.get_bind()
    _WAITING.create(bind)
    _REQUEST.create(bind)

    table = "waiting_list_entries"
    op.create_table(
        table,
        sa.Column("id", sa.Uuid(), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("origin_stop_id", sa.Uuid(), nullable=False),
        sa.Column("destination_stop_id", sa.Uuid(), nullable=False),
        sa.Column("travel_date", sa.Date(), nullable=False),
        sa.Column("seats", sa.SmallInteger(), nullable=False),
        sa.Column("wanted_from", _TIMESTAMP, nullable=False),
        sa.Column("wanted_until", _TIMESTAMP, nullable=False),
        sa.Column("status", _WAITING, nullable=False),
        sa.Column("queued_at", _TIMESTAMP, nullable=False),
        sa.Column("offered_trip_id", sa.Uuid(), nullable=True),
        sa.Column("offer_expires_at", _TIMESTAMP, nullable=True),
        sa.Column("offers_missed", sa.SmallInteger(), server_default="0", nullable=False),
        *_audit(),
        sa.PrimaryKeyConstraint("id", name=f"pk_{table}"),
        _to(table, "user_id", "users", "CASCADE"),
        _to(table, "origin_stop_id", "stops", "CASCADE"),
        _to(table, "destination_stop_id", "stops", "CASCADE"),
        _to(table, "offered_trip_id", "trips", "SET NULL"),
        sa.CheckConstraint("seats >= 1", name=op.f(f"ck_{table}_seats_positive")),
        sa.CheckConstraint(
            "wanted_from < wanted_until", name=op.f(f"ck_{table}_window_in_order")
        ),
        sa.CheckConstraint(
            "origin_stop_id <> destination_stop_id", name=op.f(f"ck_{table}_stops_differ")
        ),
    )
    op.create_index(
        f"uq_{table}_active",
        table,
        ["user_id", "origin_stop_id", "destination_stop_id", "travel_date"],
        unique=True,
        postgresql_where=_ACTIVE,
    )
    op.create_index(
        f"ix_{table}_queue",
        table,
        ["origin_stop_id", "destination_stop_id", "travel_date", "queued_at"],
        postgresql_where=_ACTIVE,
    )
    op.create_index(
        f"ix_{table}_offered_trip_id",
        table,
        ["offered_trip_id"],
        postgresql_where=sa.text("status = 'offered'"),
    )

    table = "route_requests"
    op.create_table(
        table,
        sa.Column("id", sa.Uuid(), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("origin_name", sa.String(length=120), nullable=False),
        sa.Column("destination_name", sa.String(length=120), nullable=False),
        sa.Column("pair_key", sa.String(length=260), nullable=False),
        sa.Column("note", sa.String(length=300), nullable=True),
        sa.Column("status", _REQUEST, nullable=False),
        *_audit(),
        sa.PrimaryKeyConstraint("id", name=f"pk_{table}"),
        _to(table, "user_id", "users", "CASCADE"),
    )
    op.create_index(f"uq_{table}_user_id_pair_key", table, ["user_id", "pair_key"], unique=True)
    op.create_index(f"ix_{table}_pair_key", table, ["pair_key"])


def downgrade() -> None:
    op.drop_table("route_requests")
    op.drop_table("waiting_list_entries")
    bind = op.get_bind()
    _REQUEST.drop(bind)
    _WAITING.drop(bind)
    op.execute("DELETE FROM otp_challenges WHERE purpose = 'phone_change'")

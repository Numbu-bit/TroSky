"""Withdrawals, SOS alerts and incidents remember their idempotency key.

A phone that lost the answer sends the request again. With the key stored
and unique per person, the second one finds the first instead of filing
another payout, alert or report.

Also ``sos_alerts.reason``: what the person said was wrong. Existing rows
keep NULL everywhere.

Rollback: ``downgrade()`` drops the columns and the ``sos_reason`` type.

Revision ID: 20261222_0035
Revises: 20261222_0034
Create Date: 2026-12-22 19:30:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision: str = "20261222_0035"
down_revision: str | None = "20261222_0034"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

_REASONS = ("driver_danger", "accident", "medical", "other")
_UNIQUE_KEYS = (
    ("withdrawal_requests", "user_id", "uq_withdrawal_requests_user_idempotency_key"),
    ("sos_alerts", "triggered_by", "uq_sos_alerts_sender_idempotency_key"),
    ("incidents", "reported_by", "uq_incidents_reporter_idempotency_key"),
)


def upgrade() -> None:
    for table, person, name in _UNIQUE_KEYS:
        op.add_column(table, sa.Column("idempotency_key", sa.Uuid(), nullable=True))
        op.create_unique_constraint(name, table, [person, "idempotency_key"])
    op.add_column(
        "withdrawal_requests",
        sa.Column("idempotency_request_hash", sa.String(length=64), nullable=True),
    )
    sa.Enum(*_REASONS, name="sos_reason", native_enum=True).create(op.get_bind(), checkfirst=True)
    reason = postgresql.ENUM(*_REASONS, name="sos_reason", create_type=False)
    op.add_column("sos_alerts", sa.Column("reason", reason, nullable=True))


def downgrade() -> None:
    op.drop_column("sos_alerts", "reason")
    sa.Enum(name="sos_reason").drop(op.get_bind(), checkfirst=True)
    op.drop_column("withdrawal_requests", "idempotency_request_hash")
    for table, _person, name in reversed(_UNIQUE_KEYS):
        op.drop_constraint(name, table, type_="unique")
        op.drop_column(table, "idempotency_key")

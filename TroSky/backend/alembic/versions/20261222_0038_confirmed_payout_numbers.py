"""Payouts only to a mobile money number its owner confirmed.

* ``payment_methods`` gains ``verified_at``: when the person entered the code
  sent to the saved number. Existing ones are not confirmed.
* ``otp_purpose`` gains ``payout_number``, the purpose of those codes.

Rollback: ``downgrade()`` drops the column, so numbers must be confirmed
again. The enum value stays: PostgreSQL cannot drop one, and nothing uses it.

Revision ID: 20261222_0038
Revises: 20261222_0037
Create Date: 2026-12-22 22:30:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

# revision identifiers, used by Alembic.
revision: str = "20261222_0038"
down_revision: str | None = "20261222_0037"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "payment_methods",
        sa.Column("verified_at", sa.TIMESTAMP(timezone=True), nullable=True),
    )
    op.execute("ALTER TYPE otp_purpose ADD VALUE IF NOT EXISTS 'payout_number'")


def downgrade() -> None:
    op.drop_column("payment_methods", "verified_at")

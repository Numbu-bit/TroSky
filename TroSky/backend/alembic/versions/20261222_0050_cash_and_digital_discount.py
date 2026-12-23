"""Cash payments, and a discount for paying by MoMo, card or wallet.

* ``payment_channel`` gains ``cash``; ``payments.collected_by`` is the driver
  who holds a cash payment's money.
* ``wallet_reference_type`` gains ``cash_collected``: that money taken from
  the driver's balance, which may go below zero, so the check on it goes and
  the ledger's allows that entry only.
* ``driver_action_kind`` gains ``cash_received`` and ``cash_not_received``.
* ``bookings.digital_discount`` is what paying digitally takes off, fixed when
  the seat was booked; ``discount_amount`` is what was taken off.
* ``held_earnings.cash_with_other_driver``: held because the driver before
  them took the passengers' cash.

Rollback: ``downgrade()`` drops the columns and refuses while a wallet is
below zero (settle those first). Cash payments and entries are kept, and the
enum values stay in their types, as PostgreSQL cannot drop them: the previous
code can't read rows that use them, so roll back only before the first one.

Revision ID: 20261222_0050
Revises: 20261222_0043
Create Date: 2026-12-22 23:00:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

# revision identifiers, used by Alembic.
revision: str = "20261222_0050"
down_revision: str | None = "20261222_0043"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    # PostgreSQL 12+ allows ADD VALUE inside the migration's transaction, as
    # long as nothing here uses the new value.
    op.execute("ALTER TYPE payment_channel ADD VALUE IF NOT EXISTS 'cash'")
    op.execute("ALTER TYPE wallet_reference_type ADD VALUE IF NOT EXISTS 'cash_collected'")
    op.execute("ALTER TYPE driver_action_kind ADD VALUE IF NOT EXISTS 'cash_received'")
    op.execute("ALTER TYPE driver_action_kind ADD VALUE IF NOT EXISTS 'cash_not_received'")

    op.add_column("payments", sa.Column("collected_by", sa.Uuid(), nullable=True))
    op.create_foreign_key(
        "fk_payments_collected_by_users",
        "payments",
        "users",
        ["collected_by"],
        ["id"],
        ondelete="SET NULL",
    )
    op.drop_constraint("balance_non_negative", "wallets", type_="check")
    op.drop_constraint("balance_after_non_negative", "wallet_transactions", type_="check")
    op.create_check_constraint(
        "overdraft_only_for_cash",
        "wallet_transactions",
        # As text: a value added in this transaction can't be used in it.
        "balance_after_minor_units >= 0 OR entry_type = 'credit' "
        "OR reference_type::text = 'cash_collected'",
    )
    for column in ("digital_discount", "discount_amount"):
        op.add_column(
            "bookings", sa.Column(column, sa.Numeric(12, 2), nullable=False, server_default="0")
        )
        op.create_check_constraint(f"{column}_non_negative", "bookings", f"{column} >= 0")
    op.add_column(
        "held_earnings",
        sa.Column(
            "cash_with_other_driver", sa.Boolean(), nullable=False, server_default=sa.false()
        ),
    )


def downgrade() -> None:
    op.drop_column("held_earnings", "cash_with_other_driver")
    for column in ("discount_amount", "digital_discount"):
        op.drop_constraint(f"{column}_non_negative", "bookings", type_="check")
        op.drop_column("bookings", column)
    op.drop_constraint("overdraft_only_for_cash", "wallet_transactions", type_="check")
    # NOT VALID: past entries below zero stay; new ones may not be.
    op.execute(
        "ALTER TABLE wallet_transactions ADD CONSTRAINT "
        "ck_wallet_transactions_balance_after_non_negative "
        "CHECK (balance_after_minor_units >= 0) NOT VALID"
    )
    op.create_check_constraint("balance_non_negative", "wallets", "balance_minor_units >= 0")
    op.drop_constraint("fk_payments_collected_by_users", "payments", type_="foreignkey")
    op.drop_column("payments", "collected_by")

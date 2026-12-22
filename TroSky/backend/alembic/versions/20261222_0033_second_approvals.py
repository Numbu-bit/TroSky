"""Second approvals for money actions.

* ``second_approvals`` (new enums ``second_approval_kind`` and
  ``second_approval_status``): a wallet adjustment or payout of
  SECOND_APPROVAL_FROM_AMOUNT or more, or a change to fees or the drivers'
  share, that one admin asked for and a different admin has to approve.
  A partial unique index keeps one waiting per payout; another keeps a
  resend with the same Idempotency-Key from asking twice.

Rollback: ``downgrade()`` drops the table and both enum types. Requests
still waiting are lost (nothing was done for them); those already approved
were carried out and stay in the wallet ledger and the settings.

Revision ID: 20261222_0033
Revises: 20261221_0032
Create Date: 2026-12-22 12:00:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision: str = "20261222_0033"
down_revision: str | None = "20261221_0032"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

_KINDS = ("wallet_adjustment", "withdrawal", "money_settings")
_STATUSES = ("pending", "approved", "rejected", "cancelled")


def upgrade() -> None:
    bind = op.get_bind()
    sa.Enum(*_KINDS, name="second_approval_kind", native_enum=True).create(bind, checkfirst=True)
    sa.Enum(*_STATUSES, name="second_approval_status", native_enum=True).create(
        bind, checkfirst=True
    )
    kind = postgresql.ENUM(*_KINDS, name="second_approval_kind", create_type=False)
    status = postgresql.ENUM(*_STATUSES, name="second_approval_status", create_type=False)
    op.create_table(
        "second_approvals",
        sa.Column("id", sa.Uuid(), nullable=False, server_default=sa.text("gen_random_uuid()")),
        sa.Column("kind", kind, nullable=False),
        sa.Column("status", status, nullable=False),
        sa.Column("subject_user_id", sa.Uuid(), nullable=True),
        sa.Column("withdrawal_id", sa.Uuid(), nullable=True),
        sa.Column("amount", sa.Numeric(12, 2), nullable=True),
        sa.Column("payload", postgresql.JSONB(), nullable=False),
        sa.Column("reason", sa.String(length=500), nullable=True),
        sa.Column("requested_by", sa.Uuid(), nullable=True),
        sa.Column("decided_by", sa.Uuid(), nullable=True),
        sa.Column("decided_at", sa.TIMESTAMP(timezone=True), nullable=True),
        sa.Column("decision_note", sa.String(length=500), nullable=True),
        sa.Column("result", postgresql.JSONB(), nullable=True),
        sa.Column("idempotency_key", sa.String(length=100), nullable=True),
        sa.Column(
            "created_at",
            sa.TIMESTAMP(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.Column(
            "updated_at",
            sa.TIMESTAMP(timezone=True),
            server_default=sa.text("now()"),
            nullable=False,
        ),
        sa.PrimaryKeyConstraint("id", name="pk_second_approvals"),
        sa.ForeignKeyConstraint(
            ["subject_user_id"],
            ["users.id"],
            name="fk_second_approvals_subject_user_id_users",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["withdrawal_id"],
            ["withdrawal_requests.id"],
            name="fk_second_approvals_withdrawal_id_withdrawal_requests",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["requested_by"],
            ["users.id"],
            name="fk_second_approvals_requested_by_users",
            ondelete="SET NULL",
        ),
        sa.ForeignKeyConstraint(
            ["decided_by"],
            ["users.id"],
            name="fk_second_approvals_decided_by_users",
            ondelete="SET NULL",
        ),
    )
    op.create_index(
        "ix_second_approvals_status_created_at", "second_approvals", ["status", "created_at"]
    )
    op.create_index(
        "uq_second_approvals_requester_idempotency_key",
        "second_approvals",
        ["requested_by", "idempotency_key"],
        unique=True,
        postgresql_where=sa.text("idempotency_key IS NOT NULL"),
    )
    op.create_index(
        "uq_second_approvals_withdrawal_pending",
        "second_approvals",
        ["withdrawal_id"],
        unique=True,
        postgresql_where=sa.text("status = 'pending' AND withdrawal_id IS NOT NULL"),
    )


def downgrade() -> None:
    op.drop_table("second_approvals")
    bind = op.get_bind()
    sa.Enum(*_STATUSES, name="second_approval_status").drop(bind, checkfirst=True)
    sa.Enum(*_KINDS, name="second_approval_kind").drop(bind, checkfirst=True)

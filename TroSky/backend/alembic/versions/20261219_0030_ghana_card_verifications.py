"""Optional Ghana Card verification.

* ``ghana_card_verifications`` (new enum ``ghana_card_request_status``): each
  time someone sent their card, with the photos' storage keys and the
  admin's decision. A partial unique index keeps one waiting per person.
* ``user_profiles``: a verified card number belongs to one account only (a
  partial unique index). Nothing has ever written these columns, so no
  existing row can break it.

The ``identity:verify`` permission is added, and given to the admin role, by
``scripts.seed_reference_data`` at the same deploy.

Rollback: ``downgrade()`` drops the index, the table and the enum type. The
photos themselves stay in object storage under ``identity/`` and must be
deleted there. Accounts already verified keep ``ghana_card_verified_at``.

Revision ID: 20261219_0030
Revises: 20261215_0029
Create Date: 2026-12-19 16:00:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision: str = "20261219_0030"
down_revision: str | None = "20261215_0029"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

_STATUSES = ("pending", "approved", "rejected")


def upgrade() -> None:
    bind = op.get_bind()
    sa.Enum(*_STATUSES, name="ghana_card_request_status", native_enum=True).create(
        bind, checkfirst=True
    )
    request_status = postgresql.ENUM(
        *_STATUSES, name="ghana_card_request_status", create_type=False
    )
    op.create_table(
        "ghana_card_verifications",
        sa.Column("id", sa.Uuid(), nullable=False, server_default=sa.text("gen_random_uuid()")),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("card_number", sa.String(length=20), nullable=False),
        sa.Column("status", request_status, nullable=False),
        sa.Column("card_front_key", sa.String(length=500), nullable=True),
        sa.Column("selfie_key", sa.String(length=500), nullable=True),
        sa.Column("rejection_reason", sa.String(length=500), nullable=True),
        sa.Column("reviewed_by", sa.Uuid(), nullable=True),
        sa.Column("reviewed_at", sa.TIMESTAMP(timezone=True), nullable=True),
        sa.Column("idempotency_key", sa.Uuid(), nullable=True),
        sa.Column("idempotency_request_hash", sa.String(length=64), nullable=True),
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
        sa.PrimaryKeyConstraint("id", name="pk_ghana_card_verifications"),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["users.id"],
            name="fk_ghana_card_verifications_user_id_users",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["reviewed_by"],
            ["users.id"],
            name="fk_ghana_card_verifications_reviewed_by_users",
            ondelete="SET NULL",
        ),
        sa.UniqueConstraint(
            "user_id", "idempotency_key", name="uq_ghana_card_verifications_user_idempotency_key"
        ),
    )
    op.create_index(
        "ix_ghana_card_verifications_user_id_created_at",
        "ghana_card_verifications",
        ["user_id", "created_at"],
    )
    op.create_index(
        "ix_ghana_card_verifications_status_created_at",
        "ghana_card_verifications",
        ["status", "created_at"],
    )
    op.create_index(
        "uq_ghana_card_verifications_user_pending",
        "ghana_card_verifications",
        ["user_id"],
        unique=True,
        postgresql_where=sa.text("status = 'pending'"),
    )
    op.create_index(
        "uq_user_profiles_verified_ghana_card",
        "user_profiles",
        ["ghana_card_number"],
        unique=True,
        postgresql_where=sa.text("ghana_card_verified_at IS NOT NULL"),
    )


def downgrade() -> None:
    op.drop_index("uq_user_profiles_verified_ghana_card", table_name="user_profiles")
    op.drop_table("ghana_card_verifications")
    sa.Enum(*_STATUSES, name="ghana_card_request_status").drop(op.get_bind(), checkfirst=True)

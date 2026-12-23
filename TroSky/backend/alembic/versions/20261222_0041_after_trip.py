"""After the trip: lost items, replies to support, numbered receipts.

* ``complaint_category`` gains ``lost_item`` (the app filed those as
  ``other`` with "Lost item" in the subject).
* ``complaint_note_kind`` gains ``reply``: the person who filed a complaint
  can answer the support team.
* ``receipts`` keeps the number given to each paid booking's receipt.

Rollback: ``downgrade()`` drops ``receipts``, files lost items back under
``other`` and turns replies into internal notes, so the previous code can
read them. The enum values stay: PostgreSQL cannot drop one, and an unused
one is harmless.

Revision ID: 20261222_0041
Revises: 20261222_0040
Create Date: 2026-12-22 22:00:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

# revision identifiers, used by Alembic.
revision: str = "20261222_0041"
down_revision: str | None = "20261222_0040"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    # PostgreSQL 12+ allows ADD VALUE inside the migration's transaction, as
    # long as nothing here uses the new value.
    op.execute("ALTER TYPE complaint_category ADD VALUE IF NOT EXISTS 'lost_item' BEFORE 'other'")
    op.execute("ALTER TYPE complaint_note_kind ADD VALUE IF NOT EXISTS 'reply'")

    op.execute(sa.schema.CreateSequence(sa.Sequence("receipt_number_seq")))
    op.create_table(
        "receipts",
        sa.Column("id", sa.Uuid(), server_default=sa.text("gen_random_uuid()"), nullable=False),
        sa.Column("booking_id", sa.Uuid(), nullable=False),
        sa.Column(
            "number",
            sa.BigInteger(),
            server_default=sa.text("nextval('receipt_number_seq')"),
            nullable=False,
        ),
        sa.Column("issued_at", sa.TIMESTAMP(timezone=True), nullable=False),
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
        sa.PrimaryKeyConstraint("id", name="pk_receipts"),
        sa.ForeignKeyConstraint(
            ["booking_id"],
            ["bookings.id"],
            name="fk_receipts_booking_id_bookings",
            ondelete="RESTRICT",
        ),
        sa.UniqueConstraint("booking_id", name="uq_receipts_booking_id"),
        sa.UniqueConstraint("number", name="uq_receipts_number"),
    )


def downgrade() -> None:
    op.drop_table("receipts")
    op.execute(sa.schema.DropSequence(sa.Sequence("receipt_number_seq")))
    op.execute("UPDATE complaint_notes SET kind = 'internal' WHERE kind = 'reply'")
    op.execute("UPDATE complaints SET category = 'other' WHERE category = 'lost_item'")

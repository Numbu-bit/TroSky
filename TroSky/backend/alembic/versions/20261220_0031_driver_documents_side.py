"""driver_documents.side: is this photo the front or the back?

A driver's licence and Ghana Card are photographed on both sides, one upload
each. The app may now say which side an upload shows. Existing rows, and
uploads that don't say, stay NULL: taken as the whole paper, as before.

Rollback: ``downgrade()`` drops the column and the enum type; the documents
stay, without their side.

Revision ID: 20261220_0031
Revises: 20261219_0030
Create Date: 2026-12-20 18:00:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision: str = "20261220_0031"
down_revision: str | None = "20261219_0030"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

_SIDES = ("front", "back")


def upgrade() -> None:
    sa.Enum(*_SIDES, name="document_side", native_enum=True).create(op.get_bind(), checkfirst=True)
    side = postgresql.ENUM(*_SIDES, name="document_side", create_type=False)
    op.add_column("driver_documents", sa.Column("side", side, nullable=True))


def downgrade() -> None:
    op.drop_column("driver_documents", "side")
    sa.Enum(name="document_side").drop(op.get_bind(), checkfirst=True)

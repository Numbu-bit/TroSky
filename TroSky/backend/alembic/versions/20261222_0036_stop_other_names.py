"""Stops gain ``other_names``: other spellings and names people use.

Passengers type "Nkrumah Circle", "Kasua" or "Botianor"; name search
(``GET /stops?q=``) matches these as well as the stop's name. Existing stops
get an empty list.

Rollback: ``downgrade()`` drops the column; the names in it are lost (they
are in scripts/data/accra_places.csv for the stops imported from there).

Revision ID: 20261222_0036
Revises: 20261222_0035
Create Date: 2026-12-22 19:00:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision: str = "20261222_0036"
down_revision: str | None = "20261222_0035"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "stops",
        sa.Column(
            "other_names",
            postgresql.ARRAY(sa.String(length=100)),
            nullable=False,
            server_default="{}",
        ),
    )


def downgrade() -> None:
    op.drop_column("stops", "other_names")

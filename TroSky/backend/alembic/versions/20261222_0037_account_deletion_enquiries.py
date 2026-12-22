"""Website enquiries gain the ``account_deletion`` kind and ``account_type``.

Someone without the app can ask on the website for their account to be
deleted; the team checks it is theirs, then deletes it. ``account_type``
says which account (``passenger``, ``driver`` or ``fleet_owner``); other
kinds leave it empty.

Rollback: ``downgrade()`` relabels account deletion enquiries as ``general``
(their message stays), drops ``account_type`` and restores the old check.

Revision ID: 20261222_0037
Revises: 20261222_0036
Create Date: 2026-12-22 22:00:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

# revision identifiers, used by Alembic.
revision: str = "20261222_0037"
down_revision: str | None = "20261222_0036"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.drop_constraint("kind_known", "website_enquiries", type_="check")
    op.create_check_constraint(
        "kind_known",
        "website_enquiries",
        "kind IN ('general', 'partner', 'city_request', 'driver', 'account_deletion')",
    )
    op.add_column(
        "website_enquiries", sa.Column("account_type", sa.String(length=20), nullable=True)
    )
    op.create_check_constraint(
        "account_type_known",
        "website_enquiries",
        "account_type IS NULL OR account_type IN ('passenger', 'driver', 'fleet_owner')",
    )


def downgrade() -> None:
    op.execute("UPDATE website_enquiries SET kind = 'general' WHERE kind = 'account_deletion'")
    op.drop_constraint("account_type_known", "website_enquiries", type_="check")
    op.drop_column("website_enquiries", "account_type")
    op.drop_constraint("kind_known", "website_enquiries", type_="check")
    op.create_check_constraint(
        "kind_known",
        "website_enquiries",
        "kind IN ('general', 'partner', 'city_request', 'driver')",
    )

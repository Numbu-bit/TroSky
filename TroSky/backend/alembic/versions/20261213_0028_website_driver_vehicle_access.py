"""website_enquiries.vehicle_access: does a driver have a vehicle to drive?

The website's driver sign-up form asks whether they own a vehicle, drive a
fleet owner's, or need one, so the team knows who to call first. Only driver
enquiries fill it in; older rows stay NULL.

Rollback: ``downgrade()`` drops the check and the column (the answers are lost;
the rest of each enquiry stays).

Revision ID: 20261213_0028
Revises: 20261211_0027
Create Date: 2026-12-13 09:00:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op

# revision identifiers, used by Alembic.
revision: str = "20261213_0028"
down_revision: str | None = "20261211_0027"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "website_enquiries", sa.Column("vehicle_access", sa.String(length=20), nullable=True)
    )
    op.create_check_constraint(
        "vehicle_access_known",
        "website_enquiries",
        "vehicle_access IS NULL OR vehicle_access IN "
        "('owns_vehicle', 'drives_for_owner', 'needs_vehicle')",
    )


def downgrade() -> None:
    op.drop_constraint("vehicle_access_known", "website_enquiries", type_="check")
    op.drop_column("website_enquiries", "vehicle_access")

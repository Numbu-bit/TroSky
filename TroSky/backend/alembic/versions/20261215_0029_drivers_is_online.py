"""drivers.is_online: the driver's Online/Offline switch.

Every existing driver starts offline (server default false); the switch
only changes who gets booking requests once
DRIVER_ONLINE_REQUIRED_FOR_REQUESTS is on, so nothing changes at deploy.

Rollback: ``downgrade()`` drops both columns.

Revision ID: 20261215_0029
Revises: 20261213_0028
Create Date: 2026-12-15 18:00:00
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

# revision identifiers, used by Alembic.
revision: str = "20261215_0029"
down_revision: str | None = "20261213_0028"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "drivers",
        sa.Column("is_online", sa.Boolean(), nullable=False, server_default=sa.false()),
    )
    op.add_column(
        "drivers",
        sa.Column("online_changed_at", sa.TIMESTAMP(timezone=True), nullable=True),
    )


def downgrade() -> None:
    op.drop_column("drivers", "online_changed_at")
    op.drop_column("drivers", "is_online")

"""notification_topic gains ``driver_jobs``.

A driver's booking requests, trips assigned to them and trips cancelled went
out as ``booking_updates``, so a driver who turned "Bookings & trips" off
stopped getting requests and they timed out. They now have their own topic,
which no switch turns off (see app/services/notification_service.py).
Notifications already sent keep their topic.

Rollback: ``downgrade()`` files ``driver_jobs`` notifications back under
``booking_updates``, so the previous code can read them. The value stays in
the type: PostgreSQL cannot drop an enum value, and an unused one is
harmless.

Revision ID: 20261221_0032
Revises: 20261220_0031
Create Date: 2026-12-21 18:00:00
"""

from __future__ import annotations

from collections.abc import Sequence

from alembic import op

# revision identifiers, used by Alembic.
revision: str = "20261221_0032"
down_revision: str | None = "20261220_0031"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    # PostgreSQL 12+ allows ADD VALUE inside the migration's transaction, as
    # long as nothing here uses the new value.
    op.execute("ALTER TYPE notification_topic ADD VALUE IF NOT EXISTS 'driver_jobs'")


def downgrade() -> None:
    op.execute(
        "UPDATE notifications SET topic = 'booking_updates' WHERE topic = 'driver_jobs'"
    )

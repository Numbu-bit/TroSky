"""website_enquiries: a fourth kind, ``driver``.

Drivers sign up in the app. Until it is in the stores, the website's Drive
page collects the details of people who want to drive, for the team to call
back. They use columns the table already has (``area``, ``vehicle_types``,
``message``), so only the ``kind_known`` check changes.

Rollback: ``downgrade()`` relabels driver enquiries as ``general`` (their
details stay) and restores the old check.

Revision ID: 20261211_0027
Revises: 20261207_0026
Create Date: 2026-12-11 09:00:00
"""

from __future__ import annotations

from collections.abc import Sequence

from alembic import op

# revision identifiers, used by Alembic.
revision: str = "20261211_0027"
down_revision: str | None = "20261207_0026"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.drop_constraint("kind_known", "website_enquiries", type_="check")
    op.create_check_constraint(
        "kind_known",
        "website_enquiries",
        "kind IN ('general', 'partner', 'city_request', 'driver')",
    )


def downgrade() -> None:
    op.execute("UPDATE website_enquiries SET kind = 'general' WHERE kind = 'driver'")
    op.drop_constraint("kind_known", "website_enquiries", type_="check")
    op.create_check_constraint(
        "kind_known",
        "website_enquiries",
        "kind IN ('general', 'partner', 'city_request')",
    )

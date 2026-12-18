"""The public website: cities, page addresses for routes and stops, and
website enquiries.

- ``cities``: where the website lists routes. Unpublished when created.
- ``stops.slug`` and ``routes.slug``: each one's page address. Every existing
  stop and route gets one here, made from its name (a stop's city is added,
  then a number, when two would clash), so publishing needs no data entry.
- ``routes.website_city_id`` and ``routes.website_published``: which city a
  route is listed under, and whether staff have published it. Every route
  starts unpublished, so nothing new becomes public.
- ``website_enquiries``: messages from the website's contact, partner and
  city-request forms.

Rollback: ``downgrade()`` drops all of it. Slugs and cities entered since are
lost, and the website shows no cities or routes until upgraded again.

Revision ID: 20261207_0026
Revises: 20261124_0025
Create Date: 2026-12-07 12:00:00
"""

from __future__ import annotations

import re
import unicodedata
from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

# revision identifiers, used by Alembic.
revision: str = "20261207_0026"
down_revision: str | None = "20261124_0025"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

_MAX = 120


def _slugify(text: str) -> str:
    """As ``app.utilities.slug.slugify`` on the day this was written; copied so
    the migration keeps doing the same thing if that function changes."""
    decomposed = unicodedata.normalize("NFKD", text.lower())
    plain = "".join(ch for ch in decomposed if not unicodedata.combining(ch))
    slug = re.sub(r"[^a-z0-9]+", "-", plain).strip("-")
    return slug[:_MAX].rstrip("-") or "place"


def _unique(texts: list[str], taken: set[str]) -> str:
    candidates = list(dict.fromkeys(_slugify(t) for t in texts if t and t.strip())) or ["place"]
    for candidate in candidates:
        if candidate not in taken:
            taken.add(candidate)
            return candidate
    number = 2
    while True:
        suffix = f"-{number}"
        candidate = candidates[0][: _MAX - len(suffix)].rstrip("-") + suffix
        if candidate not in taken:
            taken.add(candidate)
            return candidate
        number += 1


def _timestamps() -> list[sa.Column]:
    return [
        sa.Column(
            "created_at", sa.TIMESTAMP(timezone=True), server_default=sa.text("now()"), nullable=False
        ),
        sa.Column(
            "updated_at", sa.TIMESTAMP(timezone=True), server_default=sa.text("now()"), nullable=False
        ),
    ]


def upgrade() -> None:
    op.create_table(
        "cities",
        sa.Column("id", sa.Uuid(), nullable=False, server_default=sa.text("gen_random_uuid()")),
        sa.Column("name", sa.String(length=80), nullable=False),
        sa.Column("slug", sa.String(length=80), nullable=False),
        sa.Column("region", sa.String(length=80), nullable=False),
        sa.Column("published", sa.Boolean(), nullable=False, server_default=sa.text("false")),
        *_timestamps(),
        sa.PrimaryKeyConstraint("id", name="pk_cities"),
        sa.UniqueConstraint("name", name="uq_cities_name"),
        sa.UniqueConstraint("slug", name="uq_cities_slug"),
    )

    op.add_column("stops", sa.Column("slug", sa.String(length=120), nullable=True))
    op.add_column("routes", sa.Column("slug", sa.String(length=120), nullable=True))
    op.add_column("routes", sa.Column("website_city_id", sa.Uuid(), nullable=True))
    op.add_column(
        "routes",
        sa.Column(
            "website_published", sa.Boolean(), nullable=False, server_default=sa.text("false")
        ),
    )

    bind = op.get_bind()
    taken: set[str] = set()
    for stop_id, name, city in bind.execute(
        sa.text("SELECT id, name, city FROM stops ORDER BY created_at, id")
    ).all():
        slug = _unique([name, f"{name} {city}" if city else ""], taken)
        bind.execute(sa.text("UPDATE stops SET slug = :slug WHERE id = :id"), {"slug": slug, "id": stop_id})
    taken = set()
    for route_id, name in bind.execute(
        sa.text("SELECT id, name FROM routes ORDER BY created_at, id")
    ).all():
        slug = _unique([name], taken)
        bind.execute(
            sa.text("UPDATE routes SET slug = :slug WHERE id = :id"), {"slug": slug, "id": route_id}
        )

    op.create_unique_constraint("uq_stops_slug", "stops", ["slug"])
    op.create_unique_constraint("uq_routes_slug", "routes", ["slug"])
    op.create_foreign_key(
        "fk_routes_website_city_id_cities",
        "routes",
        "cities",
        ["website_city_id"],
        ["id"],
        ondelete="RESTRICT",
    )
    op.create_index("ix_routes_website_city_id", "routes", ["website_city_id"])
    op.create_check_constraint(
        "website_published_has_city_and_slug",
        "routes",
        "NOT website_published OR (website_city_id IS NOT NULL AND slug IS NOT NULL)",
    )

    op.create_table(
        "website_enquiries",
        sa.Column("id", sa.Uuid(), nullable=False, server_default=sa.text("gen_random_uuid()")),
        sa.Column("reference", sa.String(length=16), nullable=False),
        sa.Column("kind", sa.String(length=20), nullable=False),
        sa.Column("status", sa.String(length=20), nullable=False, server_default=sa.text("'new'")),
        sa.Column("full_name", sa.String(length=150), nullable=False),
        sa.Column("phone_number", sa.String(length=20), nullable=True),
        sa.Column("email", sa.String(length=254), nullable=True),
        sa.Column("message", sa.Text(), nullable=True),
        sa.Column("city", sa.String(length=80), nullable=True),
        sa.Column("vehicle_count", sa.Integer(), nullable=True),
        sa.Column(
            "vehicle_types",
            postgresql.ARRAY(sa.String(length=20)),
            nullable=False,
            server_default=sa.text("'{}'"),
        ),
        sa.Column("area", sa.String(length=120), nullable=True),
        sa.Column("source_page", sa.String(length=200), nullable=True),
        sa.Column("consented_at", sa.TIMESTAMP(timezone=True), nullable=False),
        sa.Column("internal_notes", sa.Text(), nullable=True),
        sa.Column("handled_by", sa.Uuid(), nullable=True),
        sa.Column("handled_at", sa.TIMESTAMP(timezone=True), nullable=True),
        *_timestamps(),
        sa.PrimaryKeyConstraint("id", name="pk_website_enquiries"),
        sa.UniqueConstraint("reference", name="uq_website_enquiries_reference"),
        sa.ForeignKeyConstraint(
            ["handled_by"],
            ["users.id"],
            name="fk_website_enquiries_handled_by_users",
            ondelete="SET NULL",
        ),
        sa.CheckConstraint(
            "kind IN ('general', 'partner', 'city_request')",
            name="kind_known",
        ),
        sa.CheckConstraint(
            "status IN ('new', 'in_progress', 'closed')", name="status_known"
        ),
        sa.CheckConstraint(
            "phone_number IS NOT NULL OR email IS NOT NULL",
            name="has_contact_method",
        ),
        sa.CheckConstraint(
            "vehicle_count IS NULL OR vehicle_count > 0",
            name="vehicle_count_positive",
        ),
    )
    op.create_index(
        "ix_website_enquiries_status_created_at", "website_enquiries", ["status", "created_at"]
    )


def downgrade() -> None:
    # op.f(): these are the names as created, not to be run through the
    # naming convention again.
    op.drop_index(op.f("ix_website_enquiries_status_created_at"), table_name="website_enquiries")
    op.drop_table("website_enquiries")
    op.drop_constraint(
        op.f("ck_routes_website_published_has_city_and_slug"), "routes", type_="check"
    )
    op.drop_index(op.f("ix_routes_website_city_id"), table_name="routes")
    op.drop_constraint(op.f("fk_routes_website_city_id_cities"), "routes", type_="foreignkey")
    op.drop_constraint(op.f("uq_routes_slug"), "routes", type_="unique")
    op.drop_constraint(op.f("uq_stops_slug"), "stops", type_="unique")
    op.drop_column("routes", "website_published")
    op.drop_column("routes", "website_city_id")
    op.drop_column("routes", "slug")
    op.drop_column("stops", "slug")
    op.drop_table("cities")

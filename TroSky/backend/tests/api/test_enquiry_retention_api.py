"""The daily job that deletes website enquiries closed more than
``WEBSITE_ENQUIRY_RETENTION_MONTHS`` (12) months ago. Enquiries here are
committed, like the app's own, and removed at the end."""

from __future__ import annotations

import uuid
from datetime import UTC, datetime, timedelta

import pytest
from sqlalchemy import delete, select

from app.core.database import get_session_factory
from app.models.website import WebsiteEnquiry
from app.workers.tasks.website import _delete_old_enquiries_async, months_before

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


class TestOldEnquiries:
    async def test_closed_ones_go_a_year_after_they_were_handled(
        self, seed_identity_data: None
    ) -> None:
        now = datetime.now(UTC)
        year_ago = months_before(now, 12)

        def enquiry(status: str, *, handled_at: datetime | None, created_at: datetime):
            return WebsiteEnquiry(
                reference=f"ENQ-{uuid.uuid4().hex[:8].upper()}",
                kind="general",
                status=status,
                full_name="Kwame Asante",
                phone_number="+233241234567",
                message="When will TroSky run to Kasoa?",
                consented_at=created_at,
                vehicle_types=[],
                handled_at=handled_at,
                created_at=created_at,
            )

        old_closed = enquiry(
            "closed",
            handled_at=year_ago - timedelta(days=1),
            created_at=year_ago - timedelta(days=30),
        )
        recently_closed = enquiry(
            "closed",
            handled_at=year_ago + timedelta(days=1),
            created_at=year_ago - timedelta(days=30),
        )
        old_open = enquiry("new", handled_at=None, created_at=now - timedelta(days=800))
        old_in_progress = enquiry(
            "in_progress",
            handled_at=year_ago - timedelta(days=60),
            created_at=year_ago - timedelta(days=90),
        )
        async with get_session_factory()() as session:
            session.add_all([old_closed, recently_closed, old_open, old_in_progress])
            await session.commit()
            ids = {
                "old_closed": old_closed.id,
                "recently_closed": recently_closed.id,
                "old_open": old_open.id,
                "old_in_progress": old_in_progress.id,
            }

        deleted = await _delete_old_enquiries_async(now)
        assert deleted >= 1

        async with get_session_factory()() as session:
            left = set(
                (
                    await session.scalars(
                        select(WebsiteEnquiry.id).where(WebsiteEnquiry.id.in_(ids.values()))
                    )
                ).all()
            )
        assert left == {ids["recently_closed"], ids["old_open"], ids["old_in_progress"]}

        async with get_session_factory()() as session, session.begin():
            await session.execute(delete(WebsiteEnquiry).where(WebsiteEnquiry.id.in_(ids.values())))

"""Background task: delete website enquiries closed more than
``WEBSITE_ENQUIRY_RETENTION_MONTHS`` (12) months ago.

An enquiry holds a name, phone number, email and message from someone who
may never have opened an account. Once the team has closed it, a year is
enough to answer a follow-up; after that it goes. Enquiries still new or in
progress are kept whatever their age. Runs daily, in batches, each its own
transaction.
"""

from __future__ import annotations

from calendar import monthrange
from datetime import UTC, datetime

from app.core.config import get_settings
from app.core.database import transactional_session
from app.core.logging import get_logger
from app.repositories.website_repository import WebsiteRepository
from app.workers.celery_app import celery_app
from app.workers.loop import run_task

logger = get_logger(__name__)

_PER_BATCH = 500


def months_before(moment: datetime, months: int) -> datetime:
    """The same day and time ``months`` calendar months earlier; the last
    day of that month when it is shorter (31 March less one month is
    28 or 29 February)."""
    index = moment.year * 12 + moment.month - 1 - months
    year, month = divmod(index, 12)
    month += 1
    day = min(moment.day, monthrange(year, month)[1])
    return moment.replace(year=year, month=month, day=day)


async def _delete_old_enquiries_async(now: datetime | None = None) -> int:
    months = get_settings().WEBSITE_ENQUIRY_RETENTION_MONTHS
    cutoff = months_before(now or datetime.now(UTC), months)
    total = 0
    while True:
        async with transactional_session() as session:
            deleted = await WebsiteRepository(session).delete_closed_enquiries(
                handled_before=cutoff, limit=_PER_BATCH
            )
        total += deleted
        if deleted < _PER_BATCH:
            return total


@celery_app.task(name="app.workers.tasks.website.delete_old_enquiries")
def delete_old_enquiries() -> int:
    deleted = run_task(_delete_old_enquiries_async())
    logger.info("delete_old_enquiries_task_complete", deleted=deleted)
    return deleted

"""Background task: end calls the clock has ended (``CallService.sweep``).

Every minute. Both apps end their own calls; this is for when they can't:
the caller's phone died while it rang, or nobody hung up.
"""

from __future__ import annotations

from app.core.database import transactional_session
from app.core.logging import get_logger
from app.services.call_service import CallService
from app.workers.celery_app import celery_app
from app.workers.loop import run_task

logger = get_logger(__name__)


async def _settle_calls_async() -> int:
    async with transactional_session() as session:
        return await CallService(session).sweep()


@celery_app.task(name="app.workers.tasks.calls.settle_calls")
def settle_calls() -> int:
    count = run_task(_settle_calls_async())
    logger.info("settle_calls_task_complete", settled_count=count)
    return count

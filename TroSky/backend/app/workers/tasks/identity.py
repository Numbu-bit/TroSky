"""Background task: delete Ghana Card photos TroSky may no longer keep.

A rejection deletes the photos at once; this catches any that storage
refused to delete then. It also removes everything a deleted account sent.
Runs hourly, so a small server that slept through one run soon has another.
"""

from __future__ import annotations

from app.core.database import transactional_session
from app.core.logging import get_logger
from app.providers.storage.base import ObjectStorageProvider
from app.providers.storage.factory import get_storage_provider
from app.repositories.ghana_card_repository import GhanaCardRepository
from app.services.ghana_card_service import delete_photos
from app.workers.celery_app import celery_app
from app.workers.loop import run_task

logger = get_logger(__name__)

_PER_RUN = 500


async def _purge_ghana_card_photos_async(
    storage: ObjectStorageProvider | None = None,
) -> dict[str, int]:
    async with transactional_session() as session:
        waiting = await GhanaCardRepository(session).with_photos_to_delete(limit=_PER_RUN)
    outcomes = {"purged": 0, "failed": 0}
    if not waiting:
        return outcomes
    storage = storage or get_storage_provider()
    for request_id in waiting:
        # One transaction each: what was deleted stays recorded as deleted
        # whatever happens to the next.
        async with transactional_session() as session:
            cards = GhanaCardRepository(session)
            found = await cards.lock_for_purge(request_id)
            if found is None:
                continue
            request, account_deleted = found
            gone = await delete_photos(request, storage)
            if gone and account_deleted:
                await cards.delete(request)
        outcomes["purged" if gone else "failed"] += 1
    return outcomes


@celery_app.task(name="app.workers.tasks.identity.purge_ghana_card_photos")
def purge_ghana_card_photos() -> dict[str, int]:
    outcomes = run_task(_purge_ghana_card_photos_async())
    logger.info("purge_ghana_card_photos_task_complete", **outcomes)
    return outcomes

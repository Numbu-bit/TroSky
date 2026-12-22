"""Background task: take the person out of accounts they deleted.

* The profile photo, as soon as storage allows.
* With ``ACCOUNT_ERASE_AFTER_DAYS`` set: the name, phone number, email, birth
  date and gender, that many days after the deletion. This can't be undone.

Runs hourly, so a small server that slept through one run soon has another.
"""

from __future__ import annotations

from datetime import UTC, datetime, timedelta

from app.core.config import get_settings
from app.core.database import transactional_session
from app.core.logging import get_logger
from app.providers.storage.base import ObjectStorageProvider
from app.providers.storage.factory import get_storage_provider
from app.repositories.user_repository import ERASED_PHONE_PREFIX, UserRepository
from app.services.account_closure import AccountClosure
from app.workers.celery_app import celery_app
from app.workers.loop import run_task

logger = get_logger(__name__)

_PER_RUN = 500


async def _erase_deleted_accounts_async(
    storage: ObjectStorageProvider | None = None,
) -> dict[str, int]:
    days = get_settings().ACCOUNT_ERASE_AFTER_DAYS
    erase_before = datetime.now(UTC) - timedelta(days=days) if days is not None else None
    outcomes = {"photos": 0, "erased": 0, "failed": 0}
    async with transactional_session() as session:
        waiting = await UserRepository(session).deleted_with_details(
            erase_before=erase_before, limit=_PER_RUN
        )
    if not waiting:
        return outcomes
    storage = storage or get_storage_provider()
    for user_id in waiting:
        # One transaction each, so one failure doesn't undo the others.
        async with transactional_session() as session:
            user = await UserRepository(session).lock_deleted(user_id)
            if user is None:
                continue
            profile = user.profile
            if profile is not None and profile.avatar_storage_key is not None:
                try:
                    await storage.delete_object(profile.avatar_storage_key)
                except Exception:
                    # Kept on the row, so the next run tries again.
                    logger.warning("deleted_account_photo_not_deleted", user_id=str(user_id))
                    outcomes["failed"] += 1
                else:
                    profile.avatar_storage_key = None
                    outcomes["photos"] += 1
            due = (
                erase_before is not None
                and not user.phone_number.startswith(ERASED_PHONE_PREFIX)
                and user.deleted_at is not None
                and user.deleted_at <= erase_before
            )
            if due:
                await AccountClosure(session).erase_identity(user)
                outcomes["erased"] += 1
    return outcomes


@celery_app.task(name="app.workers.tasks.accounts.erase_deleted_accounts")
def erase_deleted_accounts() -> dict[str, int]:
    outcomes = run_task(_erase_deleted_accounts_async())
    logger.info("erase_deleted_accounts_task_complete", **outcomes)
    return outcomes

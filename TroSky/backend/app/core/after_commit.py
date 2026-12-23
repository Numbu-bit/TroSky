"""Work for once the database has committed: telling a phone about a change.

A phone told before the commit asks for the change and doesn't find it yet;
one told about something that was then rolled back is told a lie. A service
queues its job on the session with ``after_commit``; ``get_db`` and
``transactional_session`` start the queued jobs once the commit is through.
A rolled-back session's jobs never run.
"""

from __future__ import annotations

from collections.abc import Awaitable, Callable

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.logging import get_logger

logger = get_logger(__name__)

Job = Callable[[], Awaitable[object]]
_PENDING = "trosky.after_commit"


def after_commit(session: AsyncSession, job: Job) -> None:
    """Run ``job`` when ``session`` has committed. It must not use the
    session: the request is over by then."""
    session.info.setdefault(_PENDING, []).append(job)


async def run_after_commit(session: AsyncSession) -> None:
    """Run what was queued, in order. The change itself is already saved, so
    a job that fails is logged and the rest still run."""
    jobs: list[Job] = session.info.pop(_PENDING, [])
    for job in jobs:
        try:
            await job()
        except Exception:
            logger.warning("after_commit_job_failed", exc_info=True)

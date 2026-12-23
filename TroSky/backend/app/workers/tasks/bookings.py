"""Background tasks for bookings.

* ``expire_stale_bookings`` -- runs on a short interval (see
  ``celery_app.beat_schedule``) so a passenger who abandons checkout doesn't
  hold a seat indefinitely. Uses ``SELECT ... FOR UPDATE SKIP LOCKED`` under
  the hood (see ``BookingRepository.find_expirable_bookings``) so multiple
  worker replicas never double-process the same booking.
* ``move_unanswered_bookings`` -- a booking its driver did not answer in
  time is moved to another vehicle going the same way, or ends (see
  ``BookingAcceptanceService.expire_unanswered``).
* ``find_next_vehicles`` -- a paid booking whose passengers missed their
  vehicle is put on the next one with room, or cancelled once it has no moves
  left and their time to cancel is over (see ``NoShowService``).
* ``offer_free_seats`` -- people on the waiting list are told, in turn, when
  a seat comes free (see ``WaitingListService``).
"""

from __future__ import annotations

from collections import Counter

from app.core.database import transactional_session
from app.core.logging import get_logger
from app.core.redis import get_redis_client
from app.services.booking_acceptance_service import BookingAcceptanceService
from app.services.booking_service import BookingService
from app.services.no_show_service import NoShowService
from app.services.system_settings_service import effective_settings
from app.services.waiting_list_service import WaitingListService
from app.workers.celery_app import celery_app
from app.workers.loop import run_task

logger = get_logger(__name__)


async def _expire_stale_bookings_async() -> int:
    # The Redis client/connection pool is process-wide and intentionally
    # left open across task runs (reused, not torn down here): every task in
    # the process runs on the same event loop (app.workers.loop), which its
    # connections belong to. See app.core.redis for the pooling model.
    redis = get_redis_client()
    async with transactional_session() as session:
        service = BookingService(session, redis)
        return await service.expire_stale_bookings()


@celery_app.task(name="app.workers.tasks.bookings.expire_stale_bookings")
def expire_stale_bookings() -> int:
    count = run_task(_expire_stale_bookings_async())
    logger.info("expire_stale_bookings_task_complete", expired_count=count)
    return count


async def _move_unanswered_bookings_async() -> int:
    redis = get_redis_client()
    async with transactional_session() as session:
        settings = await effective_settings(session)
        return await BookingAcceptanceService(session, redis, settings).expire_unanswered()


@celery_app.task(name="app.workers.tasks.bookings.move_unanswered_bookings")
def move_unanswered_bookings() -> int:
    count = run_task(_move_unanswered_bookings_async())
    logger.info("move_unanswered_bookings_task_complete", handled_count=count)
    return count


async def _find_next_vehicles_async() -> dict[str, int]:
    redis = get_redis_client()
    async with transactional_session() as session:
        waiting = await NoShowService(session, redis).waiting_bookings()
    counts: Counter[str] = Counter(moved=0, given_up=0)
    for booking_id in waiting:
        # Its own transaction: one that fails doesn't undo the others, whose
        # passengers were already told of their new vehicle.
        try:
            async with transactional_session() as session:
                settings = await effective_settings(session)
                service = NoShowService(session, redis, settings)
                outcome = await service.find_next_vehicle(booking_id)
        except Exception:
            logger.exception("find_next_vehicle_failed", booking_id=str(booking_id))
            continue
        if outcome is not None:
            counts[outcome] += 1
    return dict(counts)


@celery_app.task(name="app.workers.tasks.bookings.find_next_vehicles")
def find_next_vehicles() -> dict[str, int]:
    counts = run_task(_find_next_vehicles_async())
    logger.info("find_next_vehicles_task_complete", **counts)
    return counts


async def _offer_free_seats_async() -> dict[str, int]:
    redis = get_redis_client()
    async with transactional_session() as session:
        stretches = await WaitingListService(session, redis).stretches()
    totals: Counter[str] = Counter(booked=0, expired=0, offered=0)
    for stretch in stretches:
        # Its own transaction, so nobody leaving the list waits for the
        # whole run, and one that fails doesn't undo the others.
        try:
            async with transactional_session() as session:
                settings = await effective_settings(session)
                service = WaitingListService(session, redis, settings)
                totals.update(await service.offer_free_seats(stretch))
        except Exception:
            logger.exception("offer_free_seats_stretch_failed")
    return dict(totals)


@celery_app.task(name="app.workers.tasks.bookings.offer_free_seats")
def offer_free_seats() -> dict[str, int]:
    counts = run_task(_offer_free_seats_async())
    logger.info("offer_free_seats_task_complete", **counts)
    return counts

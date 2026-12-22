"""Background tasks for trips.

* ``apply_trip_timeouts`` -- every minute (see ``celery_app.beat_schedule``):
  what the clock decides about trips, where no position from the vehicle
  says it. A trip standing still too long is paused, one gone quiet at its
  last stop is completed, and one that never started is cancelled, its
  passengers told and refunds queued (see ``TripAutopilot.sweep``).
* ``take_silent_drivers_offline`` -- an online driver whose app has stopped
  calling is taken offline (see ``DriverAvailabilityService``).
"""

from __future__ import annotations

from app.core.config import get_settings
from app.core.database import transactional_session
from app.core.logging import get_logger
from app.core.redis import get_redis_client
from app.services.driver_availability_service import DriverAvailabilityService
from app.services.system_settings_service import effective_settings
from app.services.trip_autopilot import TripAutopilot
from app.workers.celery_app import celery_app
from app.workers.loop import run_task

logger = get_logger(__name__)


async def _apply_trip_timeouts_async() -> dict[str, int]:
    redis = get_redis_client()
    async with transactional_session() as session:
        settings = await effective_settings(session)
        result = await TripAutopilot(session, redis, settings).sweep()
    return {"paused": result.paused, "completed": result.completed, "cancelled": result.cancelled}


@celery_app.task(name="app.workers.tasks.trips.apply_trip_timeouts")
def apply_trip_timeouts() -> dict[str, int]:
    counts = run_task(_apply_trip_timeouts_async())
    logger.info("apply_trip_timeouts_task_complete", **counts)
    return counts


async def _take_silent_drivers_offline_async() -> int:
    async with transactional_session() as session:
        minutes = get_settings().DRIVER_SILENT_OFFLINE_MINUTES
        return await DriverAvailabilityService(session).offline_if_silent(minutes=minutes)


@celery_app.task(name="app.workers.tasks.trips.take_silent_drivers_offline")
def take_silent_drivers_offline() -> int:
    count = run_task(_take_silent_drivers_offline_async())
    logger.info("take_silent_drivers_offline_task_complete", offline_count=count)
    return count

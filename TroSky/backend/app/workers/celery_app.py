"""Celery application factory: background jobs + scheduled (beat) tasks.

Task modules are imported explicitly in ``include=`` below so Celery can
discover them; new task modules are appended here as later phases introduce
them (reservation expiry, notification dispatch, GPS archival, settlement,
webhook outbox relay, report exports, etc.).
"""

from __future__ import annotations

from celery import Celery
from celery.schedules import crontab

from app.core.config import get_settings

settings = get_settings()

celery_app = Celery(
    "trosky",
    broker=settings.CELERY_BROKER_URL,
    backend=settings.CELERY_RESULT_BACKEND,
    include=[
        "app.workers.tasks.health",
        "app.workers.tasks.bookings",
        "app.workers.tasks.payments",
        "app.workers.tasks.tracking",
        "app.workers.tasks.fraud",
        "app.workers.tasks.trips",
        "app.workers.tasks.insurance",
        "app.workers.tasks.identity",
        "app.workers.tasks.accounts",
        "app.workers.tasks.website",
        "app.workers.tasks.calls",
        # Phase 9+: "app.workers.tasks.notifications",
    ],
)

celery_app.conf.update(
    task_serializer="json",
    accept_content=["json"],
    result_serializer="json",
    timezone="UTC",
    enable_utc=True,
    task_track_started=True,
    task_acks_late=True,
    worker_prefetch_multiplier=1,
    task_default_retry_delay=10,
    task_reject_on_worker_lost=True,
    broker_connection_retry_on_startup=True,
    result_expires=3600,
)

# Scheduled (beat) jobs. Each phase that introduces a periodic task appends
# its entry here rather than creating a second scheduler.
celery_app.conf.beat_schedule = {
    "worker-heartbeat": {
        "task": "app.workers.tasks.health.heartbeat",
        "schedule": 60.0,  # seconds -- /health/worker calls it stale after 15 min
    },
    "check-error-rate": {
        "task": "app.workers.tasks.health.check_error_rate",
        "schedule": 60.0,  # seconds -- the alert looks at the last 5 minutes
    },
    "expire-stale-bookings": {
        "task": "app.workers.tasks.bookings.expire_stale_bookings",
        "schedule": 30.0,  # seconds — seat holds must release promptly
    },
    "move-unanswered-bookings": {
        "task": "app.workers.tasks.bookings.move_unanswered_bookings",
        "schedule": 15.0,  # seconds — the passenger is waiting for an answer
    },
    "find-next-vehicles": {
        "task": "app.workers.tasks.bookings.find_next_vehicles",
        "schedule": 30.0,  # seconds -- they were given a time to cancel by
    },
    "offer-free-seats": {
        "task": "app.workers.tasks.bookings.offer_free_seats",
        "schedule": 30.0,  # seconds -- a seat that came free goes quickly
    },
    "take-silent-drivers-offline": {
        "task": "app.workers.tasks.trips.take_silent_drivers_offline",
        "schedule": 120.0,  # seconds -- against a limit of half an hour
    },
    "reconcile-pending-payments": {
        "task": "app.workers.tasks.payments.reconcile_pending_payments",
        "schedule": 120.0,  # seconds — a fallback path, not the primary one
    },
    "apply-trip-timeouts": {
        "task": "app.workers.tasks.trips.apply_trip_timeouts",
        "schedule": 60.0,  # seconds -- trips change status on their own
    },
    "settle-calls": {
        "task": "app.workers.tasks.calls.settle_calls",
        "schedule": 60.0,  # seconds -- unanswered calls, and ones past the limit
    },
    "detect-fraud": {
        "task": "app.workers.tasks.fraud.detect_fraud",
        "schedule": crontab(minute="*/15"),
    },
    "check-driver-insurance": {
        "task": "app.workers.tasks.insurance.check_driver_insurance",
        "schedule": crontab(minute=20),  # hourly: a small server can sleep through a run
    },
    "purge-ghana-card-photos": {
        "task": "app.workers.tasks.identity.purge_ghana_card_photos",
        "schedule": crontab(minute=40),  # hourly: photos nobody may keep
    },
    "erase-deleted-accounts": {
        "task": "app.workers.tasks.accounts.erase_deleted_accounts",
        "schedule": crontab(minute=50),  # hourly, like the Ghana Card photos
    },
    "delete-old-enquiries": {
        "task": "app.workers.tasks.website.delete_old_enquiries",
        "schedule": crontab(hour=3, minute=30),  # once daily, off-peak
    },
    "purge-old-trip-locations": {
        "task": "app.workers.tasks.tracking.purge_old_trip_locations",
        "schedule": crontab(hour=3, minute=0),  # once daily, off-peak
    },
}

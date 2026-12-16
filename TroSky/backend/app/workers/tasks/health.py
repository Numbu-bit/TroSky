"""Worker health: the heartbeat, and the server-errors alert.

``heartbeat`` runs every minute and leaves a timestamp in Redis, which
``/health/worker`` reads: the keep-awake workflow asks it right after waking
the server, and alerts if the worker hasn't checked in (app/core/alerts.py).
``check_error_rate`` runs every minute too, and pings the server-errors alert
when over 5 % of recent requests were answered with a 5xx.
"""

from __future__ import annotations

from app.core import alerts
from app.core.logging import get_logger
from app.workers.celery_app import celery_app
from app.workers.loop import run_task

logger = get_logger(__name__)


@celery_app.task(name="app.workers.tasks.health.heartbeat")
def heartbeat() -> str:
    run_task(alerts.record_worker_heartbeat())
    # Debug, not info: once a minute would crowd the logs.
    logger.debug("worker_heartbeat")
    return "ok"


@celery_app.task(name="app.workers.tasks.health.check_error_rate")
def check_error_rate() -> bool:
    if not alerts.alerts_enabled():
        return False
    return run_task(alerts.check_error_rate())

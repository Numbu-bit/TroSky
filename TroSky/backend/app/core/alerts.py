"""Alerts: someone is told when something breaks (Healthchecks.io).

Healthchecks.io (free plan) watches four checks and emails the owner when one
goes down. A check is "pinged" to say all is well, or pinged at its ``/fail``
address to say it isn't. All four live under one project ping key,
``HEALTHCHECKS_PING_KEY``; without it nothing is sent and nothing is counted.

========================  ====================================================
Check (slug)              Goes down when
========================  ====================================================
``trosky-<env>-api``      the keep-awake workflow can't get an answer from the
                          API (``.github/workflows/keep-awake*.yml``)
``trosky-<env>-worker``   the same workflow finds no worker heartbeat in the
                          last 15 minutes (``/health/worker``)
``trosky-<env>-errors``   over 5 % of at least 20 requests in the last 5 minutes
                          were answered with a 5xx (checked every minute by the
                          worker, :func:`check_error_rate`)
``trosky-<env>-payments`` a payment callback failed with a server error; the
                          next one that works brings it back up
========================  ====================================================

``<env>`` is ``APP_ENV`` (``staging``). The API and worker checks are pinged
only right after the workflow has woken the server, and the other two only
fail on a real failure, so a server asleep at night or between visits never
raises an alarm. The schedules to set in Healthchecks.io are in
docs/deploy-render.md, "Alerts".

What a ping carries: counts and a channel name. Never a person, a reference
or the ping key itself (it is part of the URL, which is never logged).
"""

from __future__ import annotations

import time

import httpx
from redis.asyncio import Redis
from redis.exceptions import RedisError

from app.core.background import run_in_background
from app.core.config import Settings, get_settings
from app.core.logging import get_logger
from app.core.redis import get_redis_client

logger = get_logger(__name__)

CHECK_ERRORS = "errors"
CHECK_PAYMENTS = "payments"

ERROR_WINDOW_MINUTES = 5
ERROR_MIN_REQUESTS = 20
ERROR_RATE_THRESHOLD = 0.05

# The worker writes its heartbeat every minute; /health/worker calls it
# stale after this long (a long task can hold the one worker for a while).
WORKER_STALE_SECONDS = 15 * 60

_COUNTER_TTL_SECONDS = 15 * 60
# While all is well, the errors check is told so at most once an hour.
_OK_REPEAT_SECONDS = 60 * 60
_PING_TIMEOUT_SECONDS = 10.0
_MESSAGE_LIMIT = 500

_REQUESTS_KEY = "alerts:requests:{minute}"
_ERRORS_KEY = "alerts:errors:{minute}"
_ERRORS_STATE_KEY = "alerts:errors:state"
WORKER_HEARTBEAT_KEY = "alerts:worker:heartbeat"


def alerts_enabled(settings: Settings | None = None) -> bool:
    settings = settings or get_settings()
    return bool(settings.HEALTHCHECKS_PING_KEY.get_secret_value())


def check_slug(settings: Settings, check: str) -> str:
    return f"trosky-{settings.APP_ENV.value}-{check}"


def ping_url(settings: Settings, check: str, *, fail: bool = False) -> str | None:
    """The address to ping, or None when alerts are off. ``create=1`` makes
    Healthchecks.io create a check the first time it is pinged."""
    key = settings.HEALTHCHECKS_PING_KEY.get_secret_value()
    if not key:
        return None
    base = settings.HEALTHCHECKS_PING_URL.rstrip("/")
    suffix = "/fail" if fail else ""
    return f"{base}/{key}/{check_slug(settings, check)}{suffix}?create=1"


async def ping(
    check: str,
    *,
    fail: bool = False,
    message: str = "",
    settings: Settings | None = None,
    transport: httpx.AsyncBaseTransport | None = None,
) -> bool:
    """Pings ``check``; True when Healthchecks.io took it. Never raises: an
    alert that can't be sent must not break what reported it."""
    settings = settings or get_settings()
    url = ping_url(settings, check, fail=fail)
    if url is None:
        return False
    try:
        async with httpx.AsyncClient(timeout=_PING_TIMEOUT_SECONDS, transport=transport) as client:
            response = await client.post(url, content=message[:_MESSAGE_LIMIT].encode())
            response.raise_for_status()
    except httpx.HTTPError as error:
        # Not the URL: it holds the ping key.
        logger.warning("alert_ping_failed", check=check, fail=fail, error=type(error).__name__)
        return False
    logger.info("alert_ping_sent", check=check, fail=fail)
    return True


def ping_in_background(check: str, *, fail: bool = False, message: str = "") -> None:
    """Pings without holding up the caller (an HTTP response, say)."""
    if not alerts_enabled():
        return

    async def send() -> None:
        await ping(check, fail=fail, message=message)

    run_in_background(send(), name=f"alert_ping_{check}")


# --- Server errors ---------------------------------------------------------


def _minute(now: float | None) -> int:
    return int((time.time() if now is None else now) // 60)


async def record_response(
    status_code: int, *, now: float | None = None, redis: Redis | None = None
) -> None:
    """Counts one answered request, and whether it was a 5xx, in this
    minute's counters. Redis trouble is ignored: counting is never worth a
    failed request."""
    redis = redis or get_redis_client()
    minute = _minute(now)
    requests_key = _REQUESTS_KEY.format(minute=minute)
    errors_key = _ERRORS_KEY.format(minute=minute)
    try:
        async with redis.pipeline(transaction=False) as pipe:
            pipe.incr(requests_key)
            pipe.expire(requests_key, _COUNTER_TTL_SECONDS)
            if status_code >= 500:
                pipe.incr(errors_key)
                pipe.expire(errors_key, _COUNTER_TTL_SECONDS)
            await pipe.execute()
    except RedisError as error:
        logger.debug("alert_count_failed", error=type(error).__name__)


async def recent_error_counts(
    *, now: float | None = None, redis: Redis | None = None
) -> tuple[int, int]:
    """(requests, 5xx answers) over the last ``ERROR_WINDOW_MINUTES`` whole
    minutes; the minute under way is still filling up, so it waits."""
    redis = redis or get_redis_client()
    current = _minute(now)
    minutes = range(current - ERROR_WINDOW_MINUTES, current)
    keys = [_REQUESTS_KEY.format(minute=m) for m in minutes]
    keys += [_ERRORS_KEY.format(minute=m) for m in minutes]
    values = await redis.mget(keys)
    counts = [int(value or 0) for value in values]
    return sum(counts[:ERROR_WINDOW_MINUTES]), sum(counts[ERROR_WINDOW_MINUTES:])


def is_error_spike(requests: int, errors: int) -> bool:
    """Over 5 % of at least 20 requests. Fewer requests say too little: two
    failures out of ten on a quiet staging server are not an outage."""
    return requests >= ERROR_MIN_REQUESTS and errors / requests > ERROR_RATE_THRESHOLD


async def check_error_rate(
    *, now: float | None = None, redis: Redis | None = None, settings: Settings | None = None
) -> bool:
    """Run every minute by the worker. During a spike the errors check is
    pinged at /fail; otherwise it is told all is well when it comes back,
    and once an hour after that. Returns whether there is a spike."""
    settings = settings or get_settings()
    if not alerts_enabled(settings):
        return False
    redis = redis or get_redis_client()
    requests, errors = await recent_error_counts(now=now, redis=redis)
    summary = f"{errors} of {requests} requests answered 5xx in the last {ERROR_WINDOW_MINUTES} min"
    if is_error_spike(requests, errors):
        logger.warning("alert_error_spike", requests=requests, errors=errors)
        await ping(CHECK_ERRORS, fail=True, message=summary, settings=settings)
        await redis.set(_ERRORS_STATE_KEY, "failing", ex=24 * 60 * 60)
        return True
    if await redis.get(_ERRORS_STATE_KEY) != "ok" and await ping(
        CHECK_ERRORS, message=summary, settings=settings
    ):
        await redis.set(_ERRORS_STATE_KEY, "ok", ex=_OK_REPEAT_SECONDS)
    return False


# --- Worker heartbeat ------------------------------------------------------


async def record_worker_heartbeat(*, now: float | None = None, redis: Redis | None = None) -> None:
    redis = redis or get_redis_client()
    stamp = time.time() if now is None else now
    try:
        await redis.set(WORKER_HEARTBEAT_KEY, str(int(stamp)), ex=24 * 60 * 60)
    except RedisError as error:
        logger.warning("worker_heartbeat_not_saved", error=type(error).__name__)


async def seconds_since_worker_heartbeat(
    *, now: float | None = None, redis: Redis | None = None
) -> int | None:
    """How long ago the worker last checked in; None if it never has (in
    the last day). Raises RedisError if Redis can't be asked."""
    redis = redis or get_redis_client()
    value = await redis.get(WORKER_HEARTBEAT_KEY)
    if value is None:
        return None
    stamp = time.time() if now is None else now
    return max(0, int(stamp) - int(value))

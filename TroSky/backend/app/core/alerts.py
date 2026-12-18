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
``trosky-<env>-errors``   over 5 % of at least 20 requests, or 50 requests in
                          all, in the last 5 minutes were answered with a 5xx
                          (checked every minute by the worker,
                          :func:`check_error_rate`)
``trosky-<env>-payments`` a payment callback failed with a server error; the
                          next one for a real payment brings it back up
========================  ====================================================

``<env>`` is ``APP_ENV`` (``staging``). The API and worker checks are pinged
only right after the workflow has woken the server, and the other two only
fail on a real failure, so a server asleep at night or between visits never
raises an alarm. The schedules to set in Healthchecks.io are in
docs/deploy-render.md, "Alerts".

What a ping carries: counts and a channel name. Never a person, a reference
or the ping key itself: it is part of the URL, so httpx's request log line
(INFO, with the full URL) is turned off here and in ``configure_logging``.
"""

from __future__ import annotations

import asyncio
import contextlib
import logging
import time

import httpx
from redis.asyncio import Redis
from redis.exceptions import RedisError

from app.core.background import run_in_background
from app.core.config import Settings, get_settings
from app.core.logging import get_logger
from app.core.redis import get_redis_client

logger = get_logger(__name__)

# httpx logs "HTTP Request: POST <full URL>" at INFO, and the URL holds the
# ping key. Here too, not only in configure_logging: the Celery worker sets
# up its own logging.
logging.getLogger("httpx").setLevel(logging.WARNING)

CHECK_ERRORS = "errors"
CHECK_PAYMENTS = "payments"

ERROR_WINDOW_MINUTES = 5
ERROR_MIN_REQUESTS = 20
ERROR_RATE_THRESHOLD = 0.05
# So many 5xx are an outage whatever else came in: a flood of cheap requests
# can't hide one behind the ratio.
ERROR_FLOOR = 50

# The worker writes its heartbeat every minute; /health/worker calls it
# stale after this long (a long task can hold the one worker for a while).
WORKER_STALE_SECONDS = 15 * 60

_COUNTER_TTL_SECONDS = 15 * 60
# While all is well, the errors check is told so at most once an hour.
_OK_REPEAT_SECONDS = 60 * 60
_PING_TIMEOUT_SECONDS = 10.0
_MESSAGE_LIMIT = 500
# Counts are kept in memory and written to Redis by one task this often, so
# a request never starts Redis work of its own.
_FLUSH_EVERY_SECONDS = 5.0
_FLUSH_TIMEOUT_SECONDS = 2.0
# A failing payments check is told again at most this often; a working one,
# at most hourly.
_PAYMENTS_FAIL_REPEAT_SECONDS = 60

_REQUESTS_KEY = "alerts:requests:{minute}"
_ERRORS_KEY = "alerts:errors:{minute}"
_ERRORS_STATE_KEY = "alerts:errors:state"
_PAYMENTS_STATE_KEY = "alerts:payments:state"
_PAYMENTS_SENT_KEY = "alerts:payments:sent:{state}"
WORKER_HEARTBEAT_KEY = "alerts:worker:heartbeat"


def alerts_enabled(settings: Settings | None = None) -> bool:
    settings = settings or get_settings()
    return bool(settings.HEALTHCHECKS_PING_KEY.get_secret_value())


def check_slug(settings: Settings, check: str) -> str:
    return f"trosky-{settings.APP_ENV.value}-{check}"


def ping_url(settings: Settings, check: str, *, fail: bool = False) -> str | None:
    """The address to ping, or None when alerts are off. ``create=1`` makes
    Healthchecks.io create a check the first time it is pinged."""
    key = settings.HEALTHCHECKS_PING_KEY.get_secret_value().strip()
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
    except Exception as error:  # an alert never breaks what reported it
        # The type only: the message or URL can hold the ping key.
        logger.warning("alert_ping_failed", check=check, fail=fail, error=type(error).__name__)
        return False
    logger.info("alert_ping_sent", check=check, fail=fail)
    return True


# --- Payment callbacks -----------------------------------------------------


def report_payment_callback(*, ok: bool, channel: str) -> None:
    """Tells the payments check how a callback went, without holding up the
    response. Off without a ping key."""
    if not alerts_enabled():
        return
    run_in_background(send_payment_report(ok=ok, channel=channel), name="alert_payment_callback")


async def send_payment_report(
    *, ok: bool, channel: str, redis: Redis | None = None, settings: Settings | None = None
) -> None:
    """Pings when the state changes (working ↔ failing), and otherwise at
    most once a minute while failing and once an hour while working, so a
    burst of callbacks doesn't become a burst of pings."""
    redis = redis or get_redis_client()
    state = "ok" if ok else "failing"
    repeat = _OK_REPEAT_SECONDS if ok else _PAYMENTS_FAIL_REPEAT_SECONDS

    async def note() -> tuple[str | None, bool]:
        previous = await redis.set(_PAYMENTS_STATE_KEY, state, get=True, ex=30 * 24 * 60 * 60)
        due = await redis.set(_PAYMENTS_SENT_KEY.format(state=state), "1", nx=True, ex=repeat)
        return previous, bool(due)

    try:
        previous, due = await asyncio.wait_for(note(), _FLUSH_TIMEOUT_SECONDS)
    except (RedisError, TimeoutError):
        previous, due = None, True  # without Redis, every report is sent
    if previous == state and not due:
        return
    message = (
        f"A {channel} payment callback was handled."
        if ok
        else f"A {channel} payment callback failed with a server error."
    )
    if await ping(CHECK_PAYMENTS, fail=not ok, message=message, settings=settings):
        return

    # Not sent: put things back, so the next report tries again.
    async def undo() -> None:
        await redis.delete(_PAYMENTS_SENT_KEY.format(state=state))
        if previous is None:
            await redis.delete(_PAYMENTS_STATE_KEY)
        elif previous != state:
            await redis.set(_PAYMENTS_STATE_KEY, previous, ex=30 * 24 * 60 * 60)

    with contextlib.suppress(RedisError, TimeoutError):
        await asyncio.wait_for(undo(), _FLUSH_TIMEOUT_SECONDS)


# --- Server errors ---------------------------------------------------------


def _minute(now: float | None) -> int:
    return int((time.time() if now is None else now) // 60)


# minute -> [requests, 5xx answers], not yet written to Redis.
_pending_counts: dict[int, list[int]] = {}
_flush_scheduled = False


def count_response(status_code: int, *, now: float | None = None) -> None:
    """Counts one answered request, and whether it was a 5xx, in memory. One
    task writes the counts to Redis a few seconds later."""
    global _flush_scheduled
    bucket = _pending_counts.setdefault(_minute(now), [0, 0])
    bucket[0] += 1
    if status_code >= 500:
        bucket[1] += 1
    if not _flush_scheduled:
        _flush_scheduled = True
        run_in_background(_flush_soon(), name="alert_count_flush")


async def _flush_soon() -> None:
    global _flush_scheduled
    try:
        await asyncio.sleep(_FLUSH_EVERY_SECONDS)
    finally:
        # Counts from here on schedule the next flush.
        _flush_scheduled = False
    await flush_counts()


async def flush_counts(*, redis: Redis | None = None) -> None:
    """Adds the counts kept in memory to this minute's Redis counters. If
    Redis is slow or down they are dropped: counting is never worth a
    failed request, or a pile of waiting tasks."""
    if not _pending_counts:
        return
    batch = dict(_pending_counts)
    _pending_counts.clear()
    redis = redis or get_redis_client()

    async def write() -> None:
        async with redis.pipeline(transaction=False) as pipe:
            for minute, (requests, errors) in batch.items():
                for key, amount in (
                    (_REQUESTS_KEY.format(minute=minute), requests),
                    (_ERRORS_KEY.format(minute=minute), errors),
                ):
                    if amount:
                        pipe.incrby(key, amount)
                        pipe.expire(key, _COUNTER_TTL_SECONDS)
            await pipe.execute()

    try:
        await asyncio.wait_for(write(), _FLUSH_TIMEOUT_SECONDS)
    except (RedisError, TimeoutError) as error:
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
    """Over 5 % of at least 20 requests, or 50 5xx whatever else came in.
    Fewer requests say too little: two failures out of ten on a quiet staging
    server are not an outage."""
    if errors >= ERROR_FLOOR:
        return True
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

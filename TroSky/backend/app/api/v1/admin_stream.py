"""The admin dashboard's live feed, ``GET /admin/stream``: Server-Sent Events
in place of polling.

Events (the SSE ``event:`` name; ``data:`` is JSON):

* ``sos.created``, ``sos.updated`` -- for ``sos:review``
* ``complaint.created``, ``complaint.updated`` -- for ``complaints:manage``
* ``approval.requested``, ``approval.document_uploaded`` -- a driver or
  vehicle, for ``drivers:approve`` or ``vehicles:approve`` respectively
* ``position`` -- a bus moved (at most every few seconds per trip), for
  ``trips:monitor_live``
* ``fraud.flagged``, ``fraud.updated`` -- for ``fraud:view`` or
  ``fraud:manage``
* ``booking.*``, ``trip.*``, ``passenger.*`` -- drivers' answers and what
  followed (``booking.awaiting_acceptance``, ``booking.accepted``,
  ``booking.moved``, ``booking.not_accepted``, ``trip.accepted``,
  ``trip.declined``, ``passenger.alighted``,
  ``passenger.no_show``, ``booking.awaiting_next_vehicle``,
  ``booking.ended_after_no_show``), for ``trips:manage`` or
  ``trips:monitor_live`` (topic ``dispatch``)
* ``booking.created``, ``booking.confirmed`` (paid), ``booking.cancelled``,
  ``booking.expired`` (an unpaid hold ran out) -- passengers' bookings. Every
  ``booking.*`` event goes to ``bookings:view_any`` (topic ``bookings``) as
  well as to ``dispatch``
* ``cancellation.requested`` (a cancellation waiting for review),
  ``refund.requested`` -- for ``refunds:approve`` (topic ``refunds``)
* ``account.created`` -- someone signed up, for ``users:manage`` or
  ``users:suspend`` (topic ``accounts``)
* ``incident.reported`` -- for ``incidents:manage`` (topic ``incidents``)
* ``rating.created`` -- a passenger rated a trip, for ``drivers:approve``
  (topic ``ratings``)
* ``end`` -- access was withdrawn (logout, suspension, permissions taken
  away); the server then closes the stream

Every event but ``position`` carries an SSE id. A browser's ``EventSource``
sends the last one back when it reconnects (``Last-Event-ID``), and the
stream replays what was missed from the last ``MAX_EVENTS`` events.
``EventSource`` cannot send an ``Authorization`` header, so a browser opens
the stream with ``?ticket=``: a one-time ticket from ``POST /auth/ws/ticket``
(``app.core.ws_tickets``), as for the tracking WebSocket. The access token
itself as ``?token=`` still works while ``WS_QUERY_TOKEN_ALLOWED`` is on, but
it lands in proxy, edge and dev-server logs. Access is re-checked every
``WS_AUTH_RECHECK_SECONDS`` while the stream is open: a ticket's session
for as long as it stays signed in, a token until it expires.
"""

from __future__ import annotations

import asyncio
import json
import re
import time
from collections.abc import AsyncGenerator, AsyncIterator, Awaitable, Callable
from functools import partial
from typing import Annotated, Any

from fastapi import APIRouter, Depends, Header, Query, Request
from fastapi.responses import StreamingResponse
from fastapi.security import HTTPAuthorizationCredentials
from redis.asyncio import Redis

from app.api.auth_dependencies import principal_for_session, resolve_principal
from app.core.admin_events import STREAM_KEY
from app.core.config import get_settings
from app.core.database import get_session_factory
from app.core.exceptions import (
    AppError,
    ExternalServiceUnavailableError,
    ForbiddenError,
    UnauthorizedError,
    ValidationAppError,
)
from app.core.logging import get_logger
from app.core.permissions import Permission, Principal, bearer_scheme
from app.core.redis import close_pubsub, get_redis_client
from app.core.ws_tickets import TicketHolder, redeem_ticket
from app.models.admin import SecondApprovalKind
from app.services.second_approval_service import KIND_PERMISSIONS

logger = get_logger(__name__)

router = APIRouter()

# Who may follow what.
TOPICS: dict[str, tuple[Permission, ...]] = {
    "sos": (Permission.SOS_REVIEW,),
    "complaints": (Permission.COMPLAINTS_MANAGE,),
    "approvals": (Permission.DRIVERS_APPROVE, Permission.VEHICLES_APPROVE),
    "positions": (Permission.TRIPS_MONITOR_LIVE,),
    "fraud": (Permission.FRAUD_VIEW, Permission.FRAUD_MANAGE),
    "dispatch": (Permission.TRIPS_MANAGE, Permission.TRIPS_MONITOR_LIVE),
    "bookings": (Permission.BOOKINGS_VIEW_ANY,),
    "refunds": (Permission.REFUNDS_APPROVE,),
    "accounts": (Permission.USERS_MANAGE, Permission.USERS_SUSPEND),
    "incidents": (Permission.INCIDENTS_MANAGE,),
    "ratings": (Permission.DRIVERS_APPROVE,),
    "money": (
        Permission.WALLET_ADJUST,
        Permission.WITHDRAWALS_REVIEW,
        Permission.SYSTEM_SETTINGS_MANAGE,
    ),
}
# The part of an event's type before the dot decides who may see it: anyone
# following one of these topics.
_EVENT_TOPICS: dict[str, tuple[str, ...]] = {
    "sos": ("sos",),
    "complaint": ("complaints",),
    "approval": ("approvals",),
    "fraud": ("fraud",),
    "booking": ("dispatch", "bookings"),
    "trip": ("dispatch",),
    "passenger": ("dispatch",),
    "cancellation": ("refunds",),
    "refund": ("refunds",),
    "account": ("accounts",),
    "incident": ("incidents",),
    "rating": ("ratings",),
    # A message from the public website's forms: support's queue, like complaints.
    "enquiry": ("complaints",),
    # A money action waiting for a second admin, or decided.
    "second_approval": ("money",),
}
_APPROVAL_PERMISSIONS = {
    "driver": Permission.DRIVERS_APPROVE,
    "vehicle": Permission.VEHICLES_APPROVE,
}
POSITIONS_PATTERN = "trip:*:live-updates"
POSITION_INTERVAL_SECONDS = 5.0
HEARTBEAT_SECONDS = 15.0
RECONNECT_MILLISECONDS = 5000
# Each open stream holds a Redis connection for bus positions; this keeps
# enough of the pool for everything else.
MAX_OPEN_STREAMS = 20
_STREAM_ID = re.compile(r"^\d{1,20}-\d{1,20}$")
_open_streams = 0


def permitted_topics(principal: Principal) -> frozenset[str]:
    return frozenset(
        topic for topic, permissions in TOPICS.items() if principal.has_permission(*permissions)
    )


def _may_see(principal: Principal, topics: frozenset[str], event: dict[str, Any]) -> bool:
    wanted = _EVENT_TOPICS.get(str(event.get("type", "")).split(".", 1)[0], ())
    if "money" in wanted:
        # Only the kinds this admin may decide.
        kind = _kind(event)
        needed = KIND_PERMISSIONS.get(kind) if kind is not None else None
        return "money" in topics and needed is not None and principal.has_permission(needed)
    if "approvals" in wanted:
        # A driver for drivers:approve, a vehicle for vehicles:approve.
        permission = _APPROVAL_PERMISSIONS.get(str(event.get("data", {}).get("kind")))
        return (
            "approvals" in topics
            and permission is not None
            and principal.has_permission(permission)
        )
    return any(topic in topics for topic in wanted)


def _kind(event: dict[str, Any]) -> SecondApprovalKind | None:
    try:
        return SecondApprovalKind(str(event.get("data", {}).get("kind")))
    except ValueError:
        return None


def sse(event: str, data: str, *, event_id: str | None = None) -> str:
    lines = [f"id: {event_id}"] if event_id else []
    lines.append(f"event: {event}")
    lines.extend(f"data: {line}" for line in data.splitlines() or [""])
    return "\n".join(lines) + "\n\n"


async def _newest_id(redis: Redis) -> str:
    newest = await redis.xrevrange(STREAM_KEY, count=1)
    return str(newest[0][0]) if newest else "0-0"


async def admin_events(
    redis: Redis,
    *,
    principal: Principal,
    topics: frozenset[str],
    last_event_id: str | None,
    reauthorize: Callable[[], Awaitable[Principal]],
    recheck_seconds: float,
    heartbeat_seconds: float = HEARTBEAT_SECONDS,
    position_interval: float = POSITION_INTERVAL_SECONDS,
    poll_seconds: float = 1.0,
) -> AsyncGenerator[str, None]:
    """The stream's body. Ends by itself only when access is withdrawn; a
    client that disconnects cancels it.

    Where to start reading, and the subscription to positions, are settled
    before the first line is sent: once a client sees the stream open,
    nothing that happens afterwards is missed."""
    if last_event_id and _STREAM_ID.match(last_event_id):
        last_id = last_event_id
    else:
        last_id = await _newest_id(redis)
    pubsub = redis.pubsub() if "positions" in topics else None
    position_sent: dict[str, float] = {}
    now = time.monotonic()
    next_heartbeat, next_check = now + heartbeat_seconds, now + recheck_seconds
    try:
        if pubsub is not None:
            await pubsub.psubscribe(POSITIONS_PATTERN)
        yield f"retry: {RECONNECT_MILLISECONDS}\n\n"
        while True:
            for _stream, entries in await redis.xread({STREAM_KEY: last_id}, count=100):
                for entry_id, fields in entries:
                    last_id = entry_id
                    event = json.loads(fields["event"])
                    if _may_see(principal, topics, event):
                        yield sse(event["type"], json.dumps(event), event_id=entry_id)
            if pubsub is None:
                await asyncio.sleep(poll_seconds)
            else:
                message = await pubsub.get_message(
                    ignore_subscribe_messages=True, timeout=poll_seconds
                )
                while message is not None:
                    if message.get("type") == "pmessage" and "positions" in topics:
                        payload = str(message["data"])
                        trip_id = str(json.loads(payload).get("trip_id"))
                        moment = time.monotonic()
                        if moment - position_sent.get(trip_id, float("-inf")) >= position_interval:
                            position_sent[trip_id] = moment
                            yield sse("position", payload)
                    message = await pubsub.get_message(ignore_subscribe_messages=True, timeout=0)
            now = time.monotonic()
            if now >= next_check:
                try:
                    principal = await reauthorize()
                except AppError as exc:
                    yield sse("end", json.dumps({"reason": exc.message}))
                    return
                topics &= permitted_topics(principal)
                if not topics:
                    reason = "This account may no longer follow the live feed."
                    yield sse("end", json.dumps({"reason": reason}))
                    return
                next_check = now + recheck_seconds
            if now >= next_heartbeat:
                yield ": keep-alive\n\n"
                next_heartbeat = now + heartbeat_seconds
    finally:
        if pubsub is not None:
            await close_pubsub(pubsub)


async def _principal(token: str) -> Principal:
    """The same checks as every HTTP request, in a session of its own: the
    stream outlives the request's."""
    async with get_session_factory()() as session:
        return await resolve_principal(session, token)


async def _ticket_holder(holder: TicketHolder) -> Principal:
    """For a stream opened with a ticket: the same session, account and
    role checks as a request, against the session the ticket was issued to."""
    async with get_session_factory()() as session:
        return await principal_for_session(
            session, user_id=holder.user_id, session_id=holder.session_id
        )


async def _counted(events: AsyncGenerator[str, None]) -> AsyncIterator[str]:
    global _open_streams
    _open_streams += 1
    try:
        async for chunk in events:
            yield chunk
    finally:
        _open_streams -= 1
        # A stream dropped between two events waits at a yield; this ends
        # it, and frees its subscription, now rather than whenever it is
        # garbage collected.
        await events.aclose()


@router.get(
    "/stream",
    response_class=StreamingResponse,
    responses={
        200: {
            "content": {"text/event-stream": {}},
            "description": "Server-Sent Events; see the event list above.",
        }
    },
)
async def admin_stream(
    request: Request,
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer_scheme)],
    ticket: Annotated[
        str | None,
        Query(
            description="A one-time ticket from POST /auth/ws/ticket, for EventSource (no "
            "headers): keeps the access token out of the URL."
        ),
    ] = None,
    token: Annotated[
        str | None,
        Query(description="Deprecated: the access token itself. Use ?ticket= instead."),
    ] = None,
    topics: Annotated[
        str | None,
        Query(
            description="Comma-separated: sos, complaints, approvals, positions, fraud. "
            "Default: all the caller's permissions allow."
        ),
    ] = None,
    last_event_id: Annotated[str | None, Header(alias="Last-Event-ID")] = None,
) -> StreamingResponse:
    """SOS alerts, complaints, approvals and bus positions as they happen.

    Events: ``sos.created``, ``sos.updated``, ``complaint.created``,
    ``complaint.updated``, ``approval.requested``,
    ``approval.document_uploaded``, ``position``, ``fraud.flagged``,
    ``fraud.updated`` and ``end``. Each but
    ``position`` has an id; reconnecting with ``Last-Event-ID`` replays what
    was missed. A comment line every 15 seconds keeps idle connections
    open.

    A browser opens it with ``?ticket=`` from ``POST /auth/ws/ticket`` (a new
    one for every connection, reconnects included); ``?token=`` is
    deprecated."""
    reauthorize: Callable[[], Awaitable[Principal]]
    if credentials is not None:
        reauthorize = partial(_principal, credentials.credentials)
    elif ticket is not None:
        holder = await redeem_ticket(get_redis_client(), ticket)
        if holder is None:
            raise UnauthorizedError("Invalid or expired ticket.")
        reauthorize = partial(_ticket_holder, holder)
    elif token:
        if not get_settings().WS_QUERY_TOKEN_ALLOWED:
            raise UnauthorizedError("Use ?ticket= from POST /auth/ws/ticket.")
        logger.warning("admin_stream_query_token_deprecated")
        reauthorize = partial(_principal, token)
    else:
        raise UnauthorizedError("Authentication is required.")
    principal = await reauthorize()
    request.state.principal = principal
    permitted = permitted_topics(principal)
    chosen = permitted
    if topics:
        wanted = {topic.strip() for topic in topics.split(",") if topic.strip()}
        unknown = wanted - set(TOPICS)
        if unknown:
            raise ValidationAppError(
                f"Unknown topics: {', '.join(sorted(unknown))}.",
                details={"param": "topics", "allowed": sorted(TOPICS)},
            )
        chosen = permitted & wanted
    if not chosen:
        raise ForbiddenError("This account may not follow the live feed.")
    if _open_streams >= MAX_OPEN_STREAMS:
        raise ExternalServiceUnavailableError("Too many live connections; try again shortly.")
    events = admin_events(
        get_redis_client(),
        principal=principal,
        topics=chosen,
        last_event_id=last_event_id,
        reauthorize=reauthorize,
        recheck_seconds=get_settings().WS_AUTH_RECHECK_SECONDS,
    )
    return StreamingResponse(
        _counted(events),
        media_type="text/event-stream",
        headers={"Cache-Control": "no-cache", "X-Accel-Buffering": "no"},
    )

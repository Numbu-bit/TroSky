"""Calls between a passenger and their driver, without phone numbers.

``POST /calls`` rings the other person and ``POST /calls/{id}/answer`` picks
up; both return what the app needs to connect the sound. ``POST
/calls/{id}/end`` hangs up, declines or gives up. ``/ws/calls`` tells an open
app that its person's call changed; it then asks ``GET /calls/current``.

Any signed-in account may ask, and ``CallService`` lets only the booking's
passenger and the trip's current driver through (404 for everyone else).
"""

from __future__ import annotations

import uuid
from typing import Annotated

from fastapi import (
    APIRouter,
    Depends,
    WebSocket,
    WebSocketDisconnect,
    WebSocketException,
    status,
)

from app.api.auth_dependencies import get_current_principal, principal_for_session
from app.api.common_dependencies import DbSession
from app.api.dependencies import CurrentPrincipal
from app.api.v1.tracking import (
    claim_tracking_socket,
    relay_while_authorized,
    release_tracking_socket,
)
from app.core.config import get_settings
from app.core.database import get_session_factory
from app.core.exceptions import AppError
from app.core.permissions import Principal
from app.core.pubsub_hub import HubSubscription, get_hub
from app.core.ratelimit import rate_limit
from app.core.redis import get_redis_client
from app.core.ws_tickets import TicketHolder, redeem_ticket
from app.schemas.calls import (
    CallJoinResponse,
    CallResponse,
    CurrentCallResponse,
    StartCallRequest,
)
from app.services.call_service import CallService, CallView, JoinDetails, calls_channel

router = APIRouter()


def get_call_service(db: DbSession) -> CallService:
    return CallService(db)


CallServiceDep = Annotated[CallService, Depends(get_call_service)]


def _fields(view: CallView) -> dict[str, object]:
    call = view.call
    callee_is_driver = call.caller_id == call.passenger_id
    return {
        "id": call.id,
        "trip_id": call.trip_id,
        "booking_id": call.booking_id,
        "status": call.status,
        "direction": "incoming" if view.incoming else "outgoing",
        "other_party": "driver" if callee_is_driver != view.incoming else "passenger",
        "other_party_name": view.other_name,
        "created_at": call.created_at,
        "expires_at": call.expires_at,
        "answered_at": call.answered_at,
        "ended_at": call.ended_at,
    }


def _call(view: CallView) -> CallResponse:
    return CallResponse.model_validate(_fields(view))


def _joinable(view: CallView, join: JoinDetails) -> CallJoinResponse:
    return CallJoinResponse.model_validate(
        {**_fields(view), "join_url": join.url, "join_token": join.token}
    )


@router.post(
    "/calls",
    response_model=CallJoinResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("calls:start"))],
)
async def start_call(
    body: StartCallRequest, principal: CurrentPrincipal, service: CallServiceDep
) -> CallJoinResponse:
    """Ring the other person on a booking. Errors: 503 `CALLS_UNAVAILABLE`
    (no call service set up), 409 `CALLS_CLOSED` (too early, trip over or
    passenger off), `CALLEE_BUSY`, or `CALL_INCOMING` (they are ringing you:
    answer `details.call_id`)."""
    view, join = await service.start(body.booking_id, caller_id=principal.user_id)
    return _joinable(view, join)


# Before /calls/{call_id}, which would take "current" for an id.
@router.get("/calls/current", response_model=CurrentCallResponse)
async def current_call(principal: CurrentPrincipal, service: CallServiceDep) -> CurrentCallResponse:
    """The call you are in or being rung for, else null, and whether to
    listen for more."""
    view = await service.current(principal.user_id)
    return CurrentCallResponse(
        call=_call(view) if view is not None else None,
        can_be_called=await service.can_be_called(principal.user_id),
    )


@router.get("/calls/{call_id}", response_model=CallResponse)
async def get_call(
    call_id: uuid.UUID, principal: CurrentPrincipal, service: CallServiceDep
) -> CallResponse:
    return _call(await service.get(call_id, principal.user_id))


@router.post(
    "/calls/{call_id}/answer",
    response_model=CallJoinResponse,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("calls:act"))],
)
async def answer_call(
    call_id: uuid.UUID, principal: CurrentPrincipal, service: CallServiceDep
) -> CallJoinResponse:
    """Pick up. 409 `CALL_OVER` when it has stopped ringing."""
    view, join = await service.answer(call_id, principal.user_id)
    return _joinable(view, join)


@router.post(
    "/calls/{call_id}/end",
    response_model=CallResponse,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("calls:act"))],
)
async def end_call(
    call_id: uuid.UUID, principal: CurrentPrincipal, service: CallServiceDep
) -> CallResponse:
    """Hang up, decline, or stop ringing: `status` says which it was. A call
    already over is returned as it is."""
    return _call(await service.end(call_id, principal.user_id))


async def _authorize(holder: TicketHolder) -> Principal:
    async with get_session_factory()() as session:
        try:
            return await principal_for_session(
                session, user_id=holder.user_id, session_id=holder.session_id
            )
        except AppError as exc:
            raise WebSocketException(
                code=status.WS_1008_POLICY_VIOLATION, reason=exc.message[:120]
            ) from exc


@router.websocket("/ws/calls")
async def watch_calls(websocket: WebSocket) -> None:
    """Sends `{"call_id", "status"}` each time a call of yours changes, from
    the first ring. Open it with `?ticket=` from `POST /auth/ws/ticket`, then
    ask `GET /calls/current` for a call that began before. A person sees only
    their own channel; the session is rechecked while the socket is open."""
    holder = await redeem_ticket(get_redis_client(), websocket.query_params.get("ticket") or "")
    if holder is None:
        raise WebSocketException(
            code=status.WS_1008_POLICY_VIOLATION, reason="Invalid or expired ticket"
        )
    await _authorize(holder)
    if not await claim_tracking_socket(holder.user_id):
        raise WebSocketException(
            code=status.WS_1008_POLICY_VIOLATION, reason="Too many open connections"
        )
    subscription: HubSubscription | None = None
    try:
        # Subscribed before accepting, so nothing sent after the app sees the
        # socket open is missed.
        subscription = await get_hub().subscribe(calls_channel(holder.user_id))
        await websocket.accept()
        await relay_while_authorized(
            websocket,
            subscription,
            reauthorize=lambda: _authorize(holder),
            recheck_seconds=get_settings().WS_AUTH_RECHECK_SECONDS,
        )
    except WebSocketDisconnect:
        pass
    finally:
        if subscription is not None:
            await subscription.aclose()
        await release_tracking_socket(holder.user_id)

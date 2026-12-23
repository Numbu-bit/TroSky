"""Calls between a passenger and the driver of their trip.

They talk through the app, over the internet, so neither is ever shown or
sent the other's phone number. A call belongs to a paid booking: the
passenger and the trip's current driver may ring each other from
``CALLS_OPEN_MINUTES_BEFORE`` before departure until the trip ends or the
passenger gets off, and nobody else can.

A call rings, then is answered, declined, cancelled or missed. The other phone
hears of it on its own channel (``/ws/calls``) while the app runs, and by
push otherwise. Only someone who has answered, or who is calling, is given a
token for the room the sound goes through.
"""

from __future__ import annotations

import json
import secrets
import uuid
from collections.abc import Iterable
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.after_commit import after_commit
from app.core.background import run_in_background
from app.core.config import Settings, get_settings
from app.core.exceptions import AppError, ConflictError, NotFoundError, ProviderError
from app.core.logging import get_logger
from app.core.redis import get_redis_client
from app.models.bookings import BookingStatus
from app.models.calls import LIVE_CALL_STATUSES, CallStatus, TripCall
from app.models.notifications import NotificationTopic
from app.providers.calls.factory import get_calls_provider
from app.providers.push.base import UrgentPush
from app.providers.push.factory import get_push_provider
from app.repositories.call_repository import (
    OPEN_TRIP_STATUSES,
    AlreadyInACallError,
    CallParties,
    CallRepository,
)
from app.repositories.profile_repository import DeviceRepository
from app.services.notification_service import NotificationService

logger = get_logger(__name__)

_SWEEP_LIMIT = 200


def calls_channel(user_id: uuid.UUID) -> str:
    """The Redis channel that tells a person's phones their call changed."""
    return f"user:{user_id}:calls"


@dataclass(frozen=True, slots=True)
class CallView:
    """A call as one of its two people sees it."""

    call: TripCall
    incoming: bool
    other_name: str | None


@dataclass(frozen=True, slots=True)
class JoinDetails:
    url: str
    token: str


class CallService:
    def __init__(self, session: AsyncSession, settings: Settings | None = None) -> None:
        self._session = session
        self._settings = settings or get_settings()
        self._calls = CallRepository(session)
        self._provider = get_calls_provider(self._settings)

    # ------------------------------------------------------------------
    # Who may call
    # ------------------------------------------------------------------
    def _is_open(self, parties: CallParties) -> bool:
        opens = parties.departs_at - timedelta(minutes=self._settings.CALLS_OPEN_MINUTES_BEFORE)
        return (
            parties.driver_user_id is not None
            and parties.driver_user_id != parties.passenger_id
            and parties.booking_status == BookingStatus.CONFIRMED
            and parties.trip_status in OPEN_TRIP_STATUSES
            and datetime.now(UTC) >= opens
        )

    async def passenger_can_call(self, trip_id: uuid.UUID, passenger_id: uuid.UUID) -> bool:
        """Whether to offer this passenger a "Call driver" button now."""
        if self._provider is None:
            return False
        bookings = await self._calls.parties_on_trip(trip_id, passenger_id=passenger_id)
        return any(self._is_open(parties) for parties in bookings)

    async def bookings_open_to_calls(self, trip_id: uuid.UUID) -> set[uuid.UUID]:
        """The bookings on a trip whose passengers its driver may call now."""
        if self._provider is None:
            return set()
        bookings = await self._calls.parties_on_trip(trip_id)
        return {parties.booking_id for parties in bookings if self._is_open(parties)}

    async def can_be_called(self, user_id: uuid.UUID) -> bool:
        """Whether this person's app should listen for calls now."""
        if self._provider is None:
            return False
        # Calls open by departure time, so the next few to leave are enough.
        nearest = await self._calls.parties_of(user_id, limit=5)
        return any(self._is_open(parties) for parties in nearest)

    # ------------------------------------------------------------------
    # A call's life
    # ------------------------------------------------------------------
    async def start(
        self, booking_id: uuid.UUID, *, caller_id: uuid.UUID
    ) -> tuple[CallView, JoinDetails]:
        """Ring the other person on ``booking_id``."""
        self._require_provider()
        parties = await self._calls.parties(booking_id)
        if parties is None or caller_id not in (parties.passenger_id, parties.driver_user_id):
            raise NotFoundError("Booking not found.")
        if parties.driver_user_id is None or not self._is_open(parties):
            raise ConflictError(
                "Calls are open from shortly before departure until the trip ends.",
                code="CALLS_CLOSED",
            )
        await self._make_way(parties.passenger_id, parties.driver_user_id, caller_id=caller_id)

        call = TripCall(
            id=uuid.uuid4(),
            trip_id=parties.trip_id,
            booking_id=booking_id,
            passenger_id=parties.passenger_id,
            driver_user_id=parties.driver_user_id,
            caller_id=caller_id,
            status=CallStatus.RINGING,
            room_name=f"call-{secrets.token_urlsafe(24)}",
            expires_at=datetime.now(UTC) + timedelta(seconds=self._settings.CALL_RING_SECONDS),
        )
        try:
            await self._calls.create(call)
        except AlreadyInACallError as exc:
            raise _busy() from exc
        self._tell_phones(call)
        await self._ring(call)
        logger.info("call_started", call_id=str(call.id), by_driver=self._by_driver(call))
        return await self.view(call, caller_id), self._join_details(call, caller_id)

    async def _make_way(
        self, passenger_id: uuid.UUID, driver_user_id: uuid.UUID, *, caller_id: uuid.UUID
    ) -> None:
        """Nobody is in two calls. The caller's own earlier call ends (their
        app may have died in it); the other person's stays, and they are busy."""
        now = datetime.now(UTC)
        for call in await self._calls.live_calls_of((passenger_id, driver_user_id), lock=True):
            if call.expires_at <= now:
                await self._settle_lapsed(call)
            elif caller_id not in (call.passenger_id, call.driver_user_id):
                raise _busy()
            elif call.status == CallStatus.RINGING and call.caller_id != caller_id:
                raise ConflictError(
                    "Someone is calling you.",
                    code="CALL_INCOMING",
                    details={"call_id": str(call.id)},
                )
            else:
                await self._hang_up(call, by=caller_id)
        # Free the live-call indexes before the new row takes them.
        await self._session.flush()

    async def answer(self, call_id: uuid.UUID, user_id: uuid.UUID) -> tuple[CallView, JoinDetails]:
        """Pick up. Answering again gives a fresh token, for an app that
        lost the first reply."""
        self._require_provider()
        call = await self._mine(call_id, user_id, lock=True)
        now = datetime.now(UTC)
        over = call.status not in LIVE_CALL_STATUSES or call.expires_at <= now
        if call.caller_id == user_id or over:
            raise ConflictError("This call is over.", code="CALL_OVER")
        if call.status == CallStatus.RINGING:
            call.status = CallStatus.ANSWERED
            call.answered_at = now
            call.expires_at = now + timedelta(seconds=self._settings.CALL_MAX_SECONDS)
            await self._session.flush()
            self._tell_phones(call)
        return await self.view(call, user_id), self._join_details(call, user_id)

    async def end(self, call_id: uuid.UUID, user_id: uuid.UUID) -> CallView:
        """Hang up, decline or give up, whichever it is by now. Idempotent."""
        call = await self._mine(call_id, user_id, lock=True)
        if call.status in LIVE_CALL_STATUSES:
            if call.expires_at <= datetime.now(UTC):
                await self._settle_lapsed(call)
            else:
                await self._hang_up(call, by=user_id)
            await self._session.flush()
        return await self.view(call, user_id)

    async def get(self, call_id: uuid.UUID, user_id: uuid.UUID) -> CallView:
        return await self.view(await self._mine(call_id, user_id), user_id)

    async def current(self, user_id: uuid.UUID) -> CallView | None:
        """The call this person is in or is being rung for."""
        now = datetime.now(UTC)
        for call in await self._calls.live_calls_of((user_id,)):
            if call.expires_at > now:
                return await self.view(call, user_id)
        return None

    async def sweep(self) -> int:
        """End what the clock has ended: calls that rang out with the
        caller's app gone, and ones past ``CALL_MAX_SECONDS``."""
        calls = await self._calls.lapsed(datetime.now(UTC), limit=_SWEEP_LIMIT)
        for call in calls:
            await self._settle_lapsed(call)
        await self._session.flush()
        return len(calls)

    # ------------------------------------------------------------------
    # Parts
    # ------------------------------------------------------------------
    def _require_provider(self) -> None:
        if self._provider is None:
            raise AppError("Calls aren't available yet.", code="CALLS_UNAVAILABLE", status_code=503)

    async def _mine(
        self, call_id: uuid.UUID, user_id: uuid.UUID, *, lock: bool = False
    ) -> TripCall:
        call = await self._calls.get(call_id, lock=lock)
        if call is None or user_id not in (call.passenger_id, call.driver_user_id):
            raise NotFoundError("Call not found.")
        return call

    async def view(self, call: TripCall, user_id: uuid.UUID) -> CallView:
        other = call.driver_user_id if user_id == call.passenger_id else call.passenger_id
        names = await self._calls.full_names((other,))
        return CallView(
            call=call, incoming=call.caller_id != user_id, other_name=_first_name(names.get(other))
        )

    def _join_details(self, call: TripCall, user_id: uuid.UUID) -> JoinDetails:
        assert self._provider is not None  # _require_provider ran
        return JoinDetails(
            url=self._provider.url,
            token=self._provider.join_token(
                room=call.room_name,
                # Shown to the other app: a role, never an account id or number.
                identity="passenger" if user_id == call.passenger_id else "driver",
                ttl_seconds=self._settings.CALL_RING_SECONDS + self._settings.CALL_MAX_SECONDS,
            ),
        )

    @staticmethod
    def _by_driver(call: TripCall) -> bool:
        return call.caller_id == call.driver_user_id

    async def _hang_up(self, call: TripCall, *, by: uuid.UUID) -> None:
        if call.status == CallStatus.ANSWERED:
            await self._finish(call, CallStatus.ENDED)
        elif call.caller_id == by:
            await self._finish(call, CallStatus.CANCELLED)
        else:
            await self._finish(call, CallStatus.DECLINED)

    async def _settle_lapsed(self, call: TripCall) -> None:
        answered = call.status == CallStatus.ANSWERED
        await self._finish(call, CallStatus.ENDED if answered else CallStatus.MISSED)

    async def _finish(self, call: TripCall, status: CallStatus) -> None:
        call.status = status
        call.ended_at = datetime.now(UTC)
        self._tell_phones(call)
        self._close_room(call.room_name)
        if status in (CallStatus.MISSED, CallStatus.CANCELLED):
            await self._tell_of_missed_call(call)
        logger.info("call_finished", call_id=str(call.id), status=status.value)

    def _close_room(self, room: str) -> None:
        """Cut off whoever is still connected; it is paid by the minute."""
        provider = self._provider
        if provider is None:
            return

        async def close() -> None:
            try:
                await provider.close_room(room)
            except ProviderError:
                # Both apps leave on their own, and an empty room closes.
                logger.warning("call_room_not_closed", exc_info=True)

        after_commit(self._session, close)

    def _tell_phones(self, call: TripCall) -> None:
        payload = json.dumps({"call_id": str(call.id), "status": call.status.value})
        channels = [calls_channel(call.passenger_id), calls_channel(call.driver_user_id)]

        async def publish() -> None:
            redis = get_redis_client()
            for channel in channels:
                await redis.publish(channel, payload)

        after_commit(self._session, publish)

    async def _ring(self, call: TripCall) -> None:
        """A push to the other person's phones, for when the app isn't open.
        Not a ``Notification``: a ring is no use in the inbox afterwards."""
        devices = await DeviceRepository(self._session).list_active_for_user(call.callee_id)
        tokens = [device.push_token for device in devices if device.push_token]
        if not tokens:
            return
        caller = "Your driver" if self._by_driver(call) else "Your passenger"
        job = self._push_ring(tokens, title=f"{caller} is calling", call_id=call.id)

        async def push() -> None:
            run_in_background(job, name="ring_push")

        after_commit(self._session, push)

    async def _push_ring(self, tokens: Iterable[str], *, title: str, call_id: uuid.UUID) -> None:
        provider = get_push_provider(self._settings)
        for token in tokens:
            try:
                await provider.send(
                    token=token,
                    title=title,
                    body="Tap to answer in TroSky.",
                    data={
                        "type": "incoming_call",
                        "call_id": str(call_id),
                        "deep_link": "/calls/current",
                    },
                    urgent=UrgentPush(
                        channel="incoming_calls",
                        tag="incoming_call",
                        ttl_seconds=self._settings.CALL_RING_SECONDS,
                    ),
                )
            except ProviderError:
                logger.warning("ring_push_failed", call_id=str(call_id))

    async def _tell_of_missed_call(self, call: TripCall) -> None:
        by_driver = self._by_driver(call)
        await NotificationService(self._session, self._settings).notify(
            call.callee_id,
            topic=(
                NotificationTopic.BOOKING_UPDATES if by_driver else NotificationTopic.DRIVER_JOBS
            ),
            title="Missed call",
            body=(
                "Your driver tried to call you. Open your trip in TroSky to call back."
                if by_driver
                else "A passenger on your trip tried to call you. Open the trip to call back."
            ),
            data=(
                {"type": "missed_call", "booking_id": str(call.booking_id)}
                if by_driver
                else {"type": "missed_call", "trip_id": str(call.trip_id)}
            ),
            # Calling and hanging up again and again must not cost a text each.
            push_only=True,
        )


def _busy() -> ConflictError:
    return ConflictError("They are on another call. Try again shortly.", code="CALLEE_BUSY")


def _first_name(full_name: str | None) -> str | None:
    return full_name.split()[0] if full_name and full_name.strip() else None

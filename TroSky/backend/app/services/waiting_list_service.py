"""The waiting list for a stretch whose vehicles are all full.

A passenger says where, which day, between which hours and how many seats.
Every ``offer-free-seats`` run (``celery_app.beat_schedule``) looks at the
queue in order, and tells whoever is first about a vehicle with room for all
their seats. It is then their turn for ``WAITING_LIST_OFFER_MINUTES``: the
seats they need aren't offered to the next in the queue meanwhile. They are
not held from other passengers searching, and the message says so. Someone
who lets a turn go by goes to the back of the queue, and off it after
``WAITING_LIST_MAX_MISSED``.

A group of four doesn't keep one person behind it from the single seat that
came free.
"""

from __future__ import annotations

import uuid
from dataclasses import dataclass
from datetime import UTC, date, datetime, time, timedelta

from redis.asyncio import Redis
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings, get_settings
from app.core.exceptions import ConflictError, NotFoundError, ValidationAppError
from app.core.logging import get_logger
from app.models.demand import WaitingListEntry, WaitingStatus
from app.models.notifications import NotificationTopic
from app.models.trips import TripStatus
from app.repositories.demand_repository import Stretch, WaitingListRepository
from app.repositories.route_geometry import RouteGeometryRepository
from app.repositories.route_repository import StopRepository
from app.repositories.trip_repository import TripRepository
from app.repositories.trip_view_repository import TripSummary, TripViewRepository
from app.services.notification_service import NotificationService
from app.services.vehicle_position import (
    latest_position,
    long_overdue,
    pickup_passed,
    reaches_stop_at,
)

logger = get_logger(__name__)

# For one stretch and day: entries looked at in one run, and vehicles.
_BATCH = 200
_CANDIDATES = 200
# A vehicle already on the road left its first stop at most this long ago.
_LONGEST_RIDE = timedelta(hours=12)


@dataclass(frozen=True, slots=True)
class WaitingView:
    entry: WaitingListEntry
    origin_stop_name: str
    destination_stop_name: str
    people_ahead: int
    offered_trip: TripSummary | None


@dataclass(frozen=True, slots=True)
class _Opening:
    """A vehicle on a stretch with a free seat, and when it gets there."""

    trip: TripSummary
    reaches_pickup_at: datetime


class WaitingListService:
    def __init__(
        self, session: AsyncSession, redis: Redis, settings: Settings | None = None
    ) -> None:
        self._session = session
        self._redis = redis
        self._settings = settings or get_settings()
        self._entries = WaitingListRepository(session)
        self._stops = StopRepository(session)
        self._trips = TripRepository(session)
        self._views = TripViewRepository(session)
        self._geometries = RouteGeometryRepository(session)
        self._notifications = NotificationService(session, self._settings)

    async def join(
        self,
        user_id: uuid.UUID,
        *,
        origin_stop_id: uuid.UUID,
        destination_stop_id: uuid.UUID,
        travel_date: date,
        departure_after: time | None,
        departure_before: time | None,
        seats: int,
    ) -> WaitingView:
        """409 ``SEATS_AVAILABLE`` when a vehicle has room already,
        ``ALREADY_WAITING``, ``WAITING_LIST_LIMIT``, or ``NO_ROUTE`` when no
        route joins the two stops in this direction."""
        now = datetime.now(UTC)
        start, end = _window(travel_date, departure_after, departure_before, now)
        if start >= end:
            raise ValidationAppError("Choose a time that is still ahead.", code="TIME_IS_PAST")
        if start > now + timedelta(days=self._settings.WAITING_LIST_DAYS_AHEAD):
            raise ValidationAppError(
                f"You can join for the next {self._settings.WAITING_LIST_DAYS_AHEAD} days.",
                code="TOO_FAR_AHEAD",
            )
        if not await self._stops.on_one_route(origin_stop_id, destination_stop_id):
            raise ConflictError(
                "TroSky doesn't run between these stops yet. Request the route instead.",
                code="NO_ROUTE",
            )
        if len(await self._entries.active_for_user(user_id)) >= self._settings.WAITING_LIST_MAX:
            raise ConflictError(
                "You are on as many waiting lists as you can be. Leave one first.",
                code="WAITING_LIST_LIMIT",
            )
        entry = WaitingListEntry(
            user_id=user_id,
            origin_stop_id=origin_stop_id,
            destination_stop_id=destination_stop_id,
            travel_date=travel_date,
            seats=seats,
            wanted_from=start,
            wanted_until=end,
            status=WaitingStatus.WAITING,
            queued_at=now,
            offers_missed=0,
        )
        openings = await self._openings(
            Stretch(origin_stop_id, destination_stop_id, travel_date), now
        )
        found = _first_with_room(entry, openings, {})
        if found is not None:
            raise ConflictError(
                "There are free seats on this route. You can book one now.",
                code="SEATS_AVAILABLE",
                details={"trip_id": str(found.trip.trip_id)},
            )
        if not await self._entries.add(entry):
            raise ConflictError("You are already waiting for this ride.", code="ALREADY_WAITING")
        logger.info("waiting_list_joined", entry_id=str(entry.id), seats=seats)
        return (await self._as_views([entry]))[0]

    async def list_own(self, user_id: uuid.UUID) -> list[WaitingView]:
        return await self._as_views(await self._entries.active_for_user(user_id))

    async def leave(self, user_id: uuid.UUID, entry_id: uuid.UUID) -> None:
        """Idempotent; 404 for someone else's."""
        entry = await self._entries.get_own(entry_id, user_id)
        if entry is None:
            raise NotFoundError("You are not on this waiting list.")
        if entry.status in (WaitingStatus.WAITING, WaitingStatus.OFFERED):
            await self._entries.set_status(entry, WaitingStatus.LEFT)

    async def _as_views(self, entries: list[WaitingListEntry]) -> list[WaitingView]:
        names = await self._stops.names_by_ids(
            {stop for e in entries for stop in (e.origin_stop_id, e.destination_stop_id)}
        )
        offered = {
            e.offered_trip_id
            for e in entries
            if e.status == WaitingStatus.OFFERED and e.offered_trip_id is not None
        }
        trips = await self._views.summaries_by_ids(offered) if offered else {}
        return [
            WaitingView(
                entry=e,
                origin_stop_name=names.get(e.origin_stop_id, ""),
                destination_stop_name=names.get(e.destination_stop_id, ""),
                people_ahead=await self._entries.ahead_of(e),
                offered_trip=(
                    trips.get(e.offered_trip_id)
                    if e.status == WaitingStatus.OFFERED and e.offered_trip_id is not None
                    else None
                ),
            )
            for e in entries
        ]

    # ---- the job --------------------------------------------------------

    async def stretches(self) -> list[Stretch]:
        """What the job has to look at, each in its own transaction."""
        return await self._entries.stretches()

    async def offer_free_seats(self, stretch: Stretch) -> dict[str, int]:
        now = datetime.now(UTC)
        counts = {"booked": 0, "expired": 0, "offered": 0}
        queue = await self._entries.queue_for_update(stretch, limit=_BATCH)
        booked = await self._entries.booked_since(queue)
        waiting: list[WaitingListEntry] = []
        for entry in queue:
            if entry.id in booked:
                await self._entries.set_status(entry, WaitingStatus.BOOKED)
                counts["booked"] += 1
            elif entry.wanted_until <= now:
                await self._expire(entry, tell=entry.offered_trip_id is None)
                counts["expired"] += 1
            elif entry.status == WaitingStatus.WAITING:
                waiting.append(entry)
            elif entry.offer_expires_at is not None and entry.offer_expires_at > now:
                continue  # still their turn
            elif await self._turn_missed(entry, now):
                counts["expired"] += 1
            else:
                waiting.append(entry)
        if not waiting:
            return counts

        waiting.sort(key=lambda e: (e.queued_at, e.id))
        openings = await self._openings(stretch, now)
        promised = await self._entries.seats_promised([o.trip.trip_id for o in openings], now)
        for entry in waiting:
            found = _first_with_room(entry, openings, promised)
            if found is None:
                continue
            trip_id = found.trip.trip_id
            promised[trip_id] = promised.get(trip_id, 0) + entry.seats
            await self._offer(entry, found, now)
            counts["offered"] += 1
        return counts

    async def _openings(self, stretch: Stretch, now: datetime) -> list[_Opening]:
        """Vehicles with a free seat that a passenger could still catch on
        this stretch that day, the first to reach the pickup first."""
        origin, destination, travel_date = stretch
        statuses = [TripStatus.SCHEDULED, TripStatus.BOARDING]
        if self._settings.BOOK_MOVING_TRIPS_ENABLED:
            statuses.append(TripStatus.IN_PROGRESS)
        day = datetime.combine(travel_date, time.min, tzinfo=UTC)
        trips, _ = await self._trips.search(
            origin_stop_ids=[origin],
            destination_stop_id=destination,
            departure_after=max(day, now) - _LONGEST_RIDE,
            departure_before=day + timedelta(days=1),
            statuses=statuses,
            limit=_CANDIDATES,
            offset=0,
            with_total=False,
        )
        summaries = await self._views.summaries_by_ids([trip.id for trip in trips])
        geometries = await self._geometries.for_routes([trip.route_id for trip in trips])
        earliest = now + timedelta(minutes=self._settings.WAITING_LIST_MIN_GAP_MINUTES)
        openings = []
        for trip in trips:
            summary = summaries.get(trip.id)
            if summary is None or summary.vehicle_id is None or not summary.available_seats:
                continue
            if long_overdue(trip, now, self._settings):
                continue
            geometry = geometries[trip.route_id]
            reaches = reaches_stop_at(trip, geometry, origin, now)
            if reaches < earliest:
                continue
            if trip.status == TripStatus.IN_PROGRESS and pickup_passed(
                trip,
                geometry,
                origin,
                await latest_position(self._session, self._redis, self._settings, trip.id),
            ):
                continue
            openings.append(_Opening(summary, reaches))
        return sorted(openings, key=lambda opening: opening.reaches_pickup_at)

    async def _turn_missed(self, entry: WaitingListEntry, now: datetime) -> bool:
        """To the back of the queue; True when that was one turn too many."""
        entry.offers_missed += 1
        if entry.offers_missed >= self._settings.WAITING_LIST_MAX_MISSED:
            await self._expire(entry, tell=False)
            return True
        entry.queued_at = now
        await self._entries.set_status(entry, WaitingStatus.WAITING)
        return False

    async def _expire(self, entry: WaitingListEntry, *, tell: bool) -> None:
        """``tell`` those who never heard of a seat; the others had a turn."""
        await self._entries.set_status(entry, WaitingStatus.EXPIRED)
        if not tell:
            return
        names = await self._stops.names_by_ids([entry.origin_stop_id, entry.destination_stop_id])
        await self._notifications.notify(
            entry.user_id,
            topic=NotificationTopic.BOOKING_UPDATES,
            title="No seat came free",
            body=(
                f"We're sorry: every vehicle from {names[entry.origin_stop_id]} to "
                f"{names[entry.destination_stop_id]} stayed full. You're off the waiting list."
            ),
            data=self._data(entry, names, "waiting_list_ended"),
        )

    async def _offer(self, entry: WaitingListEntry, opening: _Opening, now: datetime) -> None:
        minutes = self._settings.WAITING_LIST_OFFER_MINUTES
        until = min(now + timedelta(minutes=minutes), opening.reaches_pickup_at)
        entry.offered_trip_id = opening.trip.trip_id
        entry.offer_expires_at = until
        await self._entries.set_status(entry, WaitingStatus.OFFERED)
        names = await self._stops.names_by_ids([entry.origin_stop_id, entry.destination_stop_id])
        many = entry.seats > 1
        await self._notifications.notify(
            entry.user_id,
            topic=NotificationTopic.BOOKING_UPDATES,
            title=f"{entry.seats} seats are free" if many else "A seat is free",
            body=(
                f"{names[entry.origin_stop_id]} to {names[entry.destination_stop_id]}, reaching "
                f"your stop around {opening.reaches_pickup_at:%H:%M} on "
                f"{opening.reaches_pickup_at:%d %b}. Book now: we can't hold "
                f"{'them' if many else 'it'}, and the next person hears about "
                f"{'them' if many else 'it'} at {until:%H:%M}."
            ),
            data={
                **self._data(entry, names, "seat_free"),
                "trip_id": str(opening.trip.trip_id),
                "travel_date": entry.travel_date.isoformat(),
            },
        )
        logger.info("waiting_list_offered", entry_id=str(entry.id))

    @staticmethod
    def _data(entry: WaitingListEntry, names: dict[uuid.UUID, str], action: str) -> dict[str, str]:
        return {
            "action": action,
            "waiting_list_id": str(entry.id),
            "origin_stop_id": str(entry.origin_stop_id),
            "origin_stop_name": names[entry.origin_stop_id],
            "destination_stop_id": str(entry.destination_stop_id),
            "destination_stop_name": names[entry.destination_stop_id],
        }


def _first_with_room(
    entry: WaitingListEntry, openings: list[_Opening], promised: dict[uuid.UUID, int]
) -> _Opening | None:
    for opening in openings:
        trip = opening.trip
        if not entry.wanted_from <= opening.reaches_pickup_at <= entry.wanted_until:
            continue
        if trip.available_seats - promised.get(trip.trip_id, 0) >= entry.seats:
            return opening
    return None


def _window(
    travel_date: date, after: time | None, before: time | None, now: datetime
) -> tuple[datetime, datetime]:
    """The hours they want, in Ghana's time (UTC), nothing already past."""
    start = datetime.combine(travel_date, after or time.min, tzinfo=UTC)
    end = datetime.combine(travel_date, before or time(23, 59, 59), tzinfo=UTC)
    return max(start, now), end

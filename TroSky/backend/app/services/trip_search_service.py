"""Trip search: every trip a passenger can take between two places, with its
price, how full it is, and -- for a vehicle already on the road -- how far
it is from the passenger's pickup.

A trotro on its way picks people up along the route, so search includes
trips already in progress. Each says whether it has passed the pickup
(``has_passed_pickup``) and, if not, roughly when it gets there
(``vehicle_eta_to_pickup_minutes``); booking one is allowed only from a stop
still ahead of it (``BookingService._assert_pickup_ahead``). Every result
says when its vehicle should be at the pickup (``reaches_pickup_at``): from
its position once it is on the road, from the timetable before that.

Results can be sorted by price, ride time or when they reach the pickup,
which depend on the pickup and on who has already booked, so matching trips
are fetched in one go (at most ``TRIP_SEARCH_MAX_CANDIDATES``), priced and
ranked here, then paged. Every lookup is batched across the whole candidate
list: a handful of queries per search, however many trips match.
"""

from __future__ import annotations

import math
import uuid
from collections.abc import Sequence
from dataclasses import dataclass
from datetime import UTC, date, datetime, time, timedelta
from decimal import Decimal
from typing import Literal

from redis.asyncio import Redis
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings, get_settings
from app.core.database import keep_writes_on_failure
from app.core.exceptions import NoPickupNearbyError, NotFoundError, StopNotOnRouteError
from app.models.analytics import SEARCH_GRID_DEGREES, SearchEvent
from app.models.drivers import VerificationStatus, passenger_verification
from app.models.identity import UserProfile
from app.models.routes import Stop
from app.models.trips import Trip, TripStatus
from app.models.vehicles import VehicleType
from app.repositories.driver_repository import DriverRepository
from app.repositories.route_geometry import (
    PASSED_STOP_TOLERANCE_KM,
    RouteGeometry,
    RouteGeometryRepository,
    nearest_pickup,
)
from app.repositories.trip_repository import TripRepository
from app.repositories.trip_view_repository import TripSummary, TripViewRepository
from app.repositories.user_repository import UserRepository
from app.services.fare_quote_service import FareQuote, FareQuoteService, QuoteRequest
from app.services.rating_service import RatingService
from app.services.route_service import RouteService
from app.services.tracking_service import LiveLocation, TrackingService
from app.services.vehicle_position import pickup_passed, reaches_stop_at
from app.utilities.geo import haversine_distance_km, travel_minutes, wkb_to_latlng

SearchSort = Literal["departure", "cheapest", "fastest", "soonest"]
PickupSource = Literal["gps", "manual"]

SEARCHABLE_TRIP_STATUSES = (TripStatus.SCHEDULED, TripStatus.BOARDING, TripStatus.IN_PROGRESS)
_ON_THE_ROAD = (TripStatus.BOARDING, TripStatus.IN_PROGRESS)
# Favourite routes show the soonest trip within this window, looking at this
# many departures per journey for one with a free seat.
_NEXT_DEPARTURE_HORIZON_DAYS = 7
_NEXT_DEPARTURE_CANDIDATES = 10
# A vehicle still to reach a pickup left its first stop at most this long ago.
_LONGEST_RIDE = timedelta(hours=12)


@dataclass(frozen=True, slots=True)
class Pickup:
    stop_id: uuid.UUID
    name: str
    distance_m: float | None
    source: PickupSource


@dataclass(frozen=True, slots=True)
class TripDetails:
    summary: TripSummary
    driver_profile: UserProfile | None
    driver_average_rating: Decimal | None
    driver_rating_count: int
    driver_phone_number: str | None = None
    driver_verification_status: VerificationStatus = VerificationStatus.UNVERIFIED


@dataclass(frozen=True, slots=True)
class NextDeparture:
    trip_id: uuid.UUID
    scheduled_departure_at: datetime
    available_seats: int
    fare: FareQuote


@dataclass(frozen=True, slots=True)
class TripOffer:
    summary: TripSummary
    geometry: RouteGeometry
    fare: FareQuote
    pickup: Pickup | None
    ride_minutes: int | None
    vehicle_eta_to_pickup_minutes: int | None
    has_passed_pickup: bool
    reaches_pickup_at: datetime | None


class TripSearchService:
    def __init__(
        self, session: AsyncSession, redis: Redis, settings: Settings | None = None
    ) -> None:
        self._settings = settings or get_settings()
        self._session = session
        self._route_service = RouteService(session, redis, self._settings)
        self._views = TripViewRepository(session)
        self._geometries = RouteGeometryRepository(session)
        self._quotes = FareQuoteService(session, self._settings)
        self._tracking = TrackingService(session, redis, self._settings)
        self._ratings = RatingService(session)
        self._trips = TripRepository(session)
        self._users = UserRepository(session)
        self._drivers = DriverRepository(session)

    async def _summary(self, trip_id: uuid.UUID) -> TripSummary:
        summary = (await self._views.summaries_by_ids([trip_id])).get(trip_id)
        if summary is None:
            raise NotFoundError("Trip not found.")
        return summary

    async def trip_details(self, trip_id: uuid.UUID) -> TripDetails:
        summary = await self._summary(trip_id)
        profile = None
        average, count = None, 0
        phone = None
        verification = VerificationStatus.UNVERIFIED
        if summary.driver_id is not None and summary.driver_user_id is not None:
            driver_user = await self._users.get_by_id(summary.driver_user_id)
            profile = driver_user.profile if driver_user is not None else None
            average, count = await self._ratings.get_driver_average_rating(summary.driver_id)
            driver_row = await self._drivers.get_by_id(summary.driver_id)
            if driver_row is not None:
                # A work number when the driver gave one, else the number
                # they signed up with. The endpoint shows it only to a
                # passenger booked on this trip.
                phone = driver_row.phone_number or (
                    driver_user.phone_number if driver_user is not None else None
                )
                verification = passenger_verification(
                    driver_row.status, driver_row.verification_status
                )
        return TripDetails(
            summary,
            profile,
            average,
            count,
            driver_phone_number=phone,
            driver_verification_status=verification,
        )

    async def next_departures(
        self, journeys: Sequence[tuple[uuid.UUID, uuid.UUID]]
    ) -> dict[tuple[uuid.UUID, uuid.UUID], NextDeparture | None]:
        """For each ``(board at, get off at)`` journey, the soonest trip in
        the next week that still has a free seat, priced for one seat."""
        now = datetime.now(UTC)
        horizon = now + timedelta(days=_NEXT_DEPARTURE_HORIZON_DAYS)
        candidates: dict[tuple[uuid.UUID, uuid.UUID], list[uuid.UUID]] = {}
        for origin, destination in set(journeys):
            trips, _ = await self._trips.search(
                origin_stop_ids=[origin],
                destination_stop_id=destination,
                departure_after=now,
                departure_before=horizon,
                statuses=[TripStatus.SCHEDULED, TripStatus.BOARDING],
                limit=_NEXT_DEPARTURE_CANDIDATES,
                offset=0,
                with_total=False,
            )
            candidates[(origin, destination)] = [trip.id for trip in trips]

        summaries = await self._views.summaries_by_ids(
            {trip_id for ids in candidates.values() for trip_id in ids}
        )
        chosen: dict[tuple[uuid.UUID, uuid.UUID], TripSummary] = {}
        for journey, ids in candidates.items():
            for trip_id in ids:
                summary = summaries.get(trip_id)
                if summary is not None and summary.vehicle_id and summary.available_seats:
                    chosen[journey] = summary
                    break

        geometries = await self._geometries.for_routes({s.route_id for s in chosen.values()})
        requests = [
            QuoteRequest(
                trip_id=summary.trip_id,
                route_id=summary.route_id,
                full_route_fare=summary.fare_amount,
                seats_total=summary.seats_total,
                origin_stop_id=origin,
                destination_stop_id=destination,
            )
            for (origin, destination), summary in chosen.items()
        ]
        # Two favourites can land on the same trip; quote each journey.
        quotes = {
            (request.origin_stop_id, request.destination_stop_id): (
                await self._quotes.quote([request], geometries)
            )[request.trip_id]
            for request in requests
        }
        return {
            journey: (
                NextDeparture(
                    trip_id=summary.trip_id,
                    scheduled_departure_at=summary.scheduled_departure_at,
                    available_seats=summary.available_seats,
                    fare=quotes[journey],
                )
                if (summary := chosen.get(journey)) is not None
                else None
            )
            for journey in candidates
        }

    async def fare_quote(
        self,
        trip_id: uuid.UUID,
        *,
        origin_stop_id: uuid.UUID | None,
        destination_stop_id: uuid.UUID | None,
        seats: int,
    ) -> tuple[FareQuote, uuid.UUID, uuid.UUID]:
        """The price of ``seats`` between two stops of the trip right now --
        the amount a booking made now would be charged. Missing stops mean
        the route's own start and end."""
        summary = await self._summary(trip_id)
        geometry = (await self._geometries.for_routes([summary.route_id]))[summary.route_id]
        origin = origin_stop_id or geometry.origin_stop_id
        destination = destination_stop_id or geometry.destination_stop_id
        order = geometry.order
        for stop_id, role in ((origin, "origin"), (destination, "destination")):
            if stop_id not in order:
                raise StopNotOnRouteError(details={"stop_id": str(stop_id), "role": role})
        if order[origin] >= order[destination]:
            raise StopNotOnRouteError(
                "The pickup must come before the destination on this route.",
                details={"origin_stop_id": str(origin), "destination_stop_id": str(destination)},
            )
        request = QuoteRequest(
            trip_id=trip_id,
            route_id=summary.route_id,
            full_route_fare=summary.fare_amount,
            seats_total=summary.seats_total,
            origin_stop_id=origin,
            destination_stop_id=destination,
            seats=seats,
        )
        quotes = await self._quotes.quote([request], {summary.route_id: geometry})
        return quotes[trip_id], origin, destination

    async def search(
        self,
        *,
        origin_stop_id: uuid.UUID | None,
        destination_stop_id: uuid.UUID | None,
        travel_date: date,
        departure_after: time | None,
        departure_before: time | None,
        pickup_latitude: float | None,
        pickup_longitude: float | None,
        vehicle_type: VehicleType | None,
        sort: SearchSort,
        seats: int,
        limit: int,
        offset: int,
        max_wait_minutes: int | None = None,
    ) -> tuple[list[TripOffer], int]:
        """Matching trips, priced and ranked, one page of them, and how many
        there are. ``max_wait_minutes`` keeps only vehicles known to reach the
        pickup within that long, so not those that have passed it or whose
        arrival there can't be told."""
        manual_stop: Stop | None = None
        candidates: list[tuple[Stop, float]] | None = None
        origin_stop_ids: list[uuid.UUID] | None = None
        if origin_stop_id is not None:
            manual_stop = await self._route_service.find_stop(origin_stop_id)
            origin_stop_ids = [origin_stop_id]
        elif pickup_latitude is not None and pickup_longitude is not None:
            try:
                candidates = await self._route_service.pickup_candidates(
                    latitude=pickup_latitude, longitude=pickup_longitude
                )
            except NoPickupNearbyError:
                # Demand where there is no stop at all: the most telling
                # search of all for the heat map, so it is kept.
                await self._record(
                    travel_date=travel_date,
                    origin_stop_id=None,
                    destination_stop_id=destination_stop_id,
                    latitude=pickup_latitude,
                    longitude=pickup_longitude,
                    offers=[],
                    outcome="no_pickup_nearby",
                )
                keep_writes_on_failure(self._session)
                raise
            origin_stop_ids = [stop.id for stop, _ in candidates]

        statuses = (
            list(SEARCHABLE_TRIP_STATUSES)
            if self._settings.BOOK_MOVING_TRIPS_ENABLED
            else [TripStatus.SCHEDULED, TripStatus.BOARDING]
        )
        trips, _ = await self._route_service.search_trips(
            origin_stop_ids=origin_stop_ids,
            destination_stop_id=destination_stop_id,
            travel_date=travel_date,
            departure_after=departure_after,
            departure_before=departure_before,
            limit=self._settings.TRIP_SEARCH_MAX_CANDIDATES,
            offset=0,
            statuses=statuses,
            with_total=False,
        )
        starts = datetime.combine(travel_date, departure_after or time.min, tzinfo=UTC)
        left_before: dict[uuid.UUID, Trip] = {}
        if departure_after is not None:
            # A vehicle that leaves its first stop before that time may still
            # reach the pickup after it: "now" is on the road already.
            earlier, _ = await self._trips.search(
                origin_stop_ids=origin_stop_ids,
                destination_stop_id=destination_stop_id,
                departure_after=starts - _LONGEST_RIDE,
                departure_before=starts,
                statuses=statuses,
                limit=self._settings.TRIP_SEARCH_MAX_CANDIDATES,
                offset=0,
                with_total=False,
            )
            left_before = {t.id: t for t in earlier if t.id not in {trip.id for trip in trips}}
            trips = [*left_before.values(), *trips]
        found = await self._views.summaries_by_ids([trip.id for trip in trips])
        summaries = [
            found[trip.id]
            for trip in trips
            if trip.id in found
            and (vehicle_type is None or found[trip.id].vehicle_type == vehicle_type)
        ]
        geometries = await self._geometries.for_routes({s.route_id for s in summaries})

        pickups: dict[uuid.UUID, Pickup | None] = {}
        for summary in summaries:
            pickups[summary.trip_id] = self._pickup_for(
                geometries[summary.route_id],
                manual_stop=manual_stop,
                candidates=candidates,
                destination_stop_id=destination_stop_id,
                pickup_latitude=pickup_latitude,
                pickup_longitude=pickup_longitude,
            )

        quotes = await self._quotes.quote(
            [
                QuoteRequest(
                    trip_id=s.trip_id,
                    route_id=s.route_id,
                    full_route_fare=s.fare_amount,
                    seats_total=s.seats_total,
                    origin_stop_id=pickup.stop_id if (pickup := pickups[s.trip_id]) else None,
                    destination_stop_id=destination_stop_id,
                    seats=seats,
                )
                for s in summaries
            ],
            geometries,
        )
        positions = await self._tracking.get_live_locations(
            [s.trip_id for s in summaries if s.status in _ON_THE_ROAD]
        )

        now = datetime.now(UTC)
        offers = [
            self._offer(
                summary,
                geometries[summary.route_id],
                quotes[summary.trip_id],
                pickups[summary.trip_id],
                destination_stop_id,
                positions.get(summary.trip_id),
                now,
            )
            for summary in summaries
        ]
        offers = [
            offer
            for offer in offers
            if (trip := left_before.get(offer.summary.trip_id)) is None
            or _still_to_come(offer, trip, positions.get(trip.id), max(starts, now), now)
        ]
        offers.sort(key=lambda offer: _sort_key(offer, sort))
        await self._record(
            travel_date=travel_date,
            origin_stop_id=origin_stop_id or (candidates[0][0].id if candidates else None),
            destination_stop_id=destination_stop_id,
            latitude=pickup_latitude,
            longitude=pickup_longitude,
            offers=offers,
            outcome="ok",
        )
        if max_wait_minutes is not None:
            # After the search is recorded: the heat maps count the trips there
            # were, whatever wait this passenger would put up with.
            latest = now + timedelta(minutes=max_wait_minutes)
            offers = [
                offer
                for offer in offers
                if offer.reaches_pickup_at is not None and offer.reaches_pickup_at <= latest
            ]
        return offers[offset : offset + limit], len(offers)

    async def onward(
        self, stop_id: uuid.UUID, *, exclude_trip_id: uuid.UUID | None, limit: int
    ) -> list[TripOffer]:
        """Vehicles a passenger who has just got off at ``stop_id`` could
        carry on with: boarding there, not yet past it, with a seat free,
        leaving within ``ONWARD_TRIPS_WINDOW_MINUTES``; soonest first."""
        now = datetime.now(UTC)
        until = now + timedelta(minutes=self._settings.ONWARD_TRIPS_WINDOW_MINUTES)
        crosses_midnight = until.date() != now.date()
        offers = await self._onward_on(
            stop_id, now.date(), None if crosses_midnight else until.time()
        )
        if crosses_midnight:
            # Late at night the window runs into tomorrow: a vehicle leaving
            # just after midnight is still a way on.
            offers += await self._onward_on(stop_id, until.date(), until.time())
        return [
            offer
            for offer in offers
            if offer.summary.trip_id != exclude_trip_id
            and not offer.has_passed_pickup
            and offer.summary.available_seats > 0
        ][:limit]

    async def _onward_on(
        self, stop_id: uuid.UUID, travel_date: date, departure_before: time | None
    ) -> list[TripOffer]:
        """One day's candidates for :meth:`onward`, soonest first."""
        offers, _ = await self.search(
            origin_stop_id=stop_id,
            destination_stop_id=None,
            travel_date=travel_date,
            departure_after=None,
            departure_before=departure_before,
            pickup_latitude=None,
            pickup_longitude=None,
            vehicle_type=None,
            sort="departure",
            seats=1,
            limit=self._settings.TRIP_SEARCH_MAX_CANDIDATES,
            offset=0,
        )
        return offers

    async def _record(
        self,
        *,
        travel_date: date,
        origin_stop_id: uuid.UUID | None,
        destination_stop_id: uuid.UUID | None,
        latitude: float | None,
        longitude: float | None,
        offers: Sequence[TripOffer],
        outcome: str,
    ) -> None:
        """One search, for the funnel and the demand heat maps."""
        bookable = sum(
            1
            for offer in offers
            if offer.summary.vehicle_id
            and offer.summary.available_seats
            and not offer.has_passed_pickup
        )
        self._session.add(
            SearchEvent(
                travel_date=travel_date,
                origin_stop_id=origin_stop_id,
                destination_stop_id=destination_stop_id,
                cell_latitude=_grid_cell(latitude),
                cell_longitude=_grid_cell(longitude),
                results_count=len(offers),
                bookable_count=bookable,
                outcome=outcome,
            )
        )
        await self._session.flush()

    @staticmethod
    def _pickup_for(
        geometry: RouteGeometry,
        *,
        manual_stop: Stop | None,
        candidates: list[tuple[Stop, float]] | None,
        destination_stop_id: uuid.UUID | None,
        pickup_latitude: float | None,
        pickup_longitude: float | None,
    ) -> Pickup | None:
        if manual_stop is not None:
            distance_m = None
            where = wkb_to_latlng(manual_stop.location)
            if pickup_latitude is not None and pickup_longitude is not None and where:
                km = haversine_distance_km(pickup_latitude, pickup_longitude, *where)
                distance_m = round(km * 1000, 1)
            return Pickup(manual_stop.id, manual_stop.name, distance_m, "manual")
        if candidates is not None:
            chosen = nearest_pickup(geometry, candidates, destination_stop_id)
            if chosen is not None:
                stop, distance = chosen
                return Pickup(stop.id, stop.name, round(distance, 1), "gps")
        return None

    def _offer(
        self,
        summary: TripSummary,
        geometry: RouteGeometry,
        fare: FareQuote,
        pickup: Pickup | None,
        destination_stop_id: uuid.UUID | None,
        position: LiveLocation | None,
        now: datetime,
    ) -> TripOffer:
        boards_at = pickup.stop_id if pickup is not None else geometry.origin_stop_id
        eta_minutes: int | None = None
        has_passed = False
        if position is not None and summary.status in _ON_THE_ROAD:
            km = geometry.km_until(boards_at, position.latitude, position.longitude)
            if km is not None:
                has_passed = summary.status == TripStatus.IN_PROGRESS and (
                    km < -PASSED_STOP_TOLERANCE_KM
                )
                fresh = position.age_seconds <= self._settings.NEARBY_VEHICLES_MAX_AGE_SECONDS
                if fresh and not has_passed:
                    eta_minutes = self._minutes_to_cover(max(km, 0.0), position, summary, now)
        return TripOffer(
            summary=summary,
            geometry=geometry,
            fare=fare,
            pickup=pickup,
            ride_minutes=geometry.ride_minutes(
                boards_at, destination_stop_id or geometry.destination_stop_id
            ),
            vehicle_eta_to_pickup_minutes=eta_minutes,
            has_passed_pickup=has_passed,
            reaches_pickup_at=(
                None
                if has_passed
                else _reaches_at(
                    summary,
                    geometry.minutes_from_start(boards_at),
                    eta_minutes,
                    now,
                    late_after=timedelta(minutes=self._settings.TRIP_NOT_STARTED_ALERT_MINUTES),
                )
            ),
        )

    def _minutes_to_cover(
        self, km: float, position: LiveLocation, summary: TripSummary, now: datetime
    ) -> int:
        minutes = travel_minutes(
            km, position.speed_kmh, fallback_kmh=self._settings.PICKUP_ETA_AVERAGE_SPEED_KMH
        )
        if summary.status == TripStatus.BOARDING:
            # Still loading at its first stop: it leaves at departure time.
            wait = (summary.scheduled_departure_at - now).total_seconds() / 60
            minutes += max(math.ceil(wait), 0)
        return minutes


def _grid_cell(coordinate: float | None) -> Decimal | None:
    """The centre of the ~550 m grid cell holding ``coordinate``: where to
    count a search on the heat map, without keeping where anyone stood."""
    if coordinate is None:
        return None
    cells = (Decimal(str(coordinate)) / SEARCH_GRID_DEGREES).to_integral_value()
    return (cells * SEARCH_GRID_DEGREES).quantize(Decimal("0.001"))


def _still_to_come(
    offer: TripOffer,
    trip: Trip,
    position: LiveLocation | None,
    since: datetime,
    now: datetime,
) -> bool:
    """Whether a vehicle that left its first stop before the time searched
    reaches the pickup after it."""
    boards_at = offer.pickup.stop_id if offer.pickup else offer.geometry.origin_stop_id
    where = (position.latitude, position.longitude) if position is not None else None
    if offer.has_passed_pickup or pickup_passed(trip, offer.geometry, boards_at, where):
        return False
    at = offer.reaches_pickup_at
    if at is None and trip.status == TripStatus.IN_PROGRESS:
        at = reaches_stop_at(trip, offer.geometry, boards_at, now)
    return at is not None and at >= since


def _reaches_at(
    summary: TripSummary,
    minutes_from_start: int | None,
    eta_minutes: int | None,
    now: datetime,
    *,
    late_after: timedelta,
) -> datetime | None:
    """When a vehicle that hasn't passed the pickup should be there.

    On the road, its live ETA. Otherwise the timetable: its departure plus
    the route's minutes to that stop (``minutes_from_start``), counted from
    now when it is a little late leaving. None when that can't be told:

    * the route was never timed that far;
    * it is under way with no recent position, and the timetable says it
      should already have been;
    * it is still to leave more than ``late_after`` after its departure
      time (``TRIP_NOT_STARTED_ALERT_MINUTES``, when the operations team is
      alerted), with no recent position: nobody knows when it will go, or
      whether it will at all.
    """
    if eta_minutes is not None:
        return now + timedelta(minutes=eta_minutes)
    if minutes_from_start is None:
        return None
    ride = timedelta(minutes=minutes_from_start)
    departure = summary.scheduled_departure_at
    if summary.status == TripStatus.IN_PROGRESS:
        expected = departure + ride
        return expected if expected >= now else None
    if now - departure > late_after:
        return None
    return max(departure, now) + ride


def _sort_key(offer: TripOffer, sort: SearchSort) -> tuple[object, ...]:
    # A vehicle that has already gone past cannot be caught: always last.
    departure = offer.summary.scheduled_departure_at
    if sort == "cheapest":
        return (offer.has_passed_pickup, offer.fare.current, departure)
    if sort == "fastest":
        minutes = offer.ride_minutes if offer.ride_minutes is not None else math.inf
        return (offer.has_passed_pickup, minutes, departure)
    if sort == "soonest":
        # Those whose arrival can't be told come after those that can.
        reaches = offer.reaches_pickup_at
        return (offer.has_passed_pickup, reaches is None, reaches or departure, departure)
    return (offer.has_passed_pickup, departure)

"""Search results with prices (G20), live pickup state and sorting (G21),
and the price a booking is then charged.

The scenario route is Madina -> Legon -> Circle: 20 km, Legon at 10 km, a
GHS 8.00 fare, a 4-seat minibus. With the default settings a seat alone
on half the route costs 4.00, sharing never takes it below a quarter of
that, and TroSky adds 0.50 a seat.
"""

from __future__ import annotations

import uuid
from datetime import UTC, date, datetime, time, timedelta
from decimal import Decimal

import pytest
from sqlalchemy import update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import ConflictError
from app.core.redis import get_redis_client
from app.models.routes import RouteStop
from app.models.trips import Trip, TripStatus
from app.models.vehicles import VehicleType
from app.schemas.booking import BookingCreateRequest, PassengerInput
from app.services.booking_service import BookingService
from app.services.tracking_service import LiveLocation, TrackingService
from app.services.trip_search_service import TripSearchService
from app.services.trip_service import TripService
from tests.integration.scenarios import TripScenario, book, build_trip_scenario

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]

MADINA, LEGON, CIRCLE = 0, 1, 2


def _service(session: AsyncSession) -> TripSearchService:
    return TripSearchService(session, get_redis_client())


# Searches go by date, so a test's trips must share one whatever the time of
# day the tests run. Two ways of placing them:


def _ahead(minutes: int) -> datetime:
    """Upcoming: ``minutes`` from now or, when trips up to four hours ahead
    would be either side of midnight, from early tomorrow."""
    start = datetime.now(UTC)
    if (start + timedelta(hours=4)).date() != start.date():
        start = datetime.combine(start.date() + timedelta(days=1), time(5, 0), tzinfo=UTC)
    return start + timedelta(minutes=minutes)


def _near(minutes: int) -> datetime:
    """Gone or about to go: ``minutes`` from now, but within today. Close to
    midnight the gaps between a test's trips shrink; their order does not."""
    now = datetime.now(UTC)
    today = datetime.combine(now.date(), time(0, 0), tzinfo=UTC)
    return min(max(now + timedelta(minutes=minutes), today), today + timedelta(days=1, seconds=-1))


async def _scenario(session: AsyncSession, make_user, *, minutes_from_now: int = 120):
    departure = _near(minutes_from_now) if minutes_from_now < 0 else _ahead(minutes_from_now)
    return await build_trip_scenario(session, make_user, departure=departure)


async def _travel_date(session: AsyncSession, scenario: TripScenario) -> date:
    trip = await session.get(Trip, scenario.trip_id)
    assert trip is not None
    return trip.scheduled_departure_at.date()


async def _search(session: AsyncSession, scenario: TripScenario, **options):
    defaults = {
        "origin_stop_id": scenario.stop_ids[LEGON],
        "destination_stop_id": scenario.stop_ids[CIRCLE],
        "travel_date": await _travel_date(session, scenario),
        "departure_after": None,
        "departure_before": None,
        "pickup_latitude": None,
        "pickup_longitude": None,
        "vehicle_type": None,
        "sort": "departure",
        "seats": 1,
        "limit": 20,
        "offset": 0,
    }
    offers, total = await _service(session).search(**{**defaults, **options})
    return offers, total


def _offer_for(offers, scenario: TripScenario):
    return next(offer for offer in offers if offer.summary.trip_id == scenario.trip_id)


class TestFareOnSearchResults:
    async def test_an_empty_bus_shows_the_solo_price_and_how_low_it_can_go(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        scenario = await _scenario(db_session, make_user)

        offers, _ = await _search(db_session, scenario)

        fare = _offer_for(offers, scenario).fare
        assert fare.solo == Decimal("4.00")  # half of 20 km at GHS 8.00
        assert fare.current == Decimal("4.00")  # nobody to share with yet
        # Three more riders on the whole route: 8 x 10 / (10 + 60) = 1.14
        assert fare.minimum == Decimal("1.14")
        assert fare.platform_fee == Decimal("0.50")
        assert fare.total == Decimal("4.50")
        assert fare.riders_count == 0
        assert fare.currency == "GHS"

    async def test_the_price_falls_once_someone_else_books(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        scenario = await _scenario(db_session, make_user)
        await book(db_session, (await make_user()).id, scenario, seat=0)  # whole route

        offers, _ = await _search(db_session, scenario)

        fare = _offer_for(offers, scenario).fare
        assert fare.riders_count == 1
        assert fare.current == Decimal("2.67")  # 8 x 10 / (20 + 10)
        assert fare.solo == Decimal("4.00")

    async def test_the_quoted_price_is_what_a_booking_is_charged(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        scenario = await _scenario(db_session, make_user)
        await book(db_session, (await make_user()).id, scenario, seat=0)
        quote, _, _ = await _service(db_session).fare_quote(
            scenario.trip_id,
            origin_stop_id=scenario.stop_ids[LEGON],
            destination_stop_id=scenario.stop_ids[CIRCLE],
            seats=2,
        )

        booking = await BookingService(db_session).create_booking(
            (await make_user()).id,
            BookingCreateRequest(
                trip_id=scenario.trip_id,
                passengers=[
                    PassengerInput(seat_id=scenario.seat_ids[1], full_name="Esi Boateng"),
                    PassengerInput(seat_id=scenario.seat_ids[2], full_name="Kofi Boateng"),
                ],
                origin_stop_id=scenario.stop_ids[LEGON],
                destination_stop_id=scenario.stop_ids[CIRCLE],
            ),
            idempotency_key=None,
        )

        assert booking.fare_amount == quote.current * 2
        assert booking.platform_fee == quote.platform_fee
        assert booking.total_amount == quote.total
        assert booking.solo_fare_amount == quote.solo * 2

    async def test_boarding_at_the_start_and_leaving_early_pays_for_the_part_ridden(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        """No boarding stop means the route's start, not the whole route:
        Madina to Legon is half the distance, so half the solo fare."""
        scenario = await _scenario(db_session, make_user)

        booking = await book(
            db_session,
            (await make_user()).id,
            scenario,
            seat=0,
            destination=scenario.stop_ids[LEGON],
        )

        assert booking.fare_amount == Decimal("4.00")


class TestSortingAndFilters:
    async def test_cheapest_puts_the_lower_fare_first_even_if_it_leaves_later(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        scenario = await _scenario(db_session, make_user, minutes_from_now=180)
        trips = TripService(db_session)
        pricier = await trips.create_trip(
            route_id=scenario.route_id,
            route_schedule_id=None,
            scheduled_departure_at=_ahead(90),
            scheduled_arrival_at=None,
            fare_amount=Decimal("12.00"),
            created_by=None,
        )
        await trips.assign_vehicle(pricier.id, scenario.vehicle_id, assigned_by=None)

        by_departure, _ = await _search(db_session, scenario, sort="departure")
        cheapest, _ = await _search(db_session, scenario, sort="cheapest")

        mine = {scenario.trip_id, pricier.id}
        assert [o.summary.trip_id for o in by_departure if o.summary.trip_id in mine] == [
            pricier.id,
            scenario.trip_id,
        ]
        assert [o.summary.trip_id for o in cheapest if o.summary.trip_id in mine] == [
            scenario.trip_id,
            pricier.id,
        ]

    async def test_vehicle_type_filter(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        scenario = await _scenario(db_session, make_user)

        minibuses, _ = await _search(db_session, scenario, vehicle_type=VehicleType.MINIBUS)
        buses, _ = await _search(db_session, scenario, vehicle_type=VehicleType.BUS)

        assert scenario.trip_id in {o.summary.trip_id for o in minibuses}
        assert scenario.trip_id not in {o.summary.trip_id for o in buses}

    async def test_ride_minutes_are_for_the_searched_segment(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        scenario = await _scenario(db_session, make_user)

        offers, _ = await _search(db_session, scenario)

        assert _offer_for(offers, scenario).ride_minutes == 20  # half of 40


async def _on_the_road_at(
    session: AsyncSession, scenario: TripScenario, latitude: float, *, speed: str = "30"
) -> None:
    """Start the trip and report the minibus at ``latitude`` on the route
    (Madina 5.6, Legon 5.7, Circle 5.8; all at longitude -1.0)."""
    await TripService(session).start_trip(scenario.trip_id, scenario.driver_user_id)
    await TrackingService(session, get_redis_client()).record_location(
        scenario.trip_id,
        latitude=latitude,
        longitude=-1.0,
        speed_kmh=Decimal(speed),
        heading_degrees=None,
        accuracy_meters=None,
        recorded_at=datetime.now(UTC),
    )


class TestVehiclesAlreadyOnTheRoad:
    async def test_a_bus_short_of_the_pickup_shows_when_it_arrives(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        scenario = await _scenario(db_session, make_user, minutes_from_now=-5)
        await _on_the_road_at(db_session, scenario, 5.65)  # halfway to Legon

        offers, _ = await _search(db_session, scenario, departure_after=None)

        offer = _offer_for(offers, scenario)
        assert offer.has_passed_pickup is False
        # 5 km of the 20 km route at 30 km/h: 10 minutes.
        assert offer.vehicle_eta_to_pickup_minutes == 10

    async def test_a_bus_that_left_before_the_time_searched_is_found(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        """What the app does: search from now, for a stop along the way."""
        scenario = await _scenario(db_session, make_user, minutes_from_now=-5)
        await _on_the_road_at(db_session, scenario, 5.65)  # halfway to Legon
        now = datetime.now(UTC).time().replace(tzinfo=None)

        offers, _ = await _search(db_session, scenario, departure_after=now)
        assert _offer_for(offers, scenario).vehicle_eta_to_pickup_minutes == 10

        # From its first stop, which it has left, it can't be caught.
        offers, total = await _search(
            db_session,
            scenario,
            origin_stop_id=scenario.stop_ids[MADINA],
            departure_after=now,
        )
        assert (offers, total) == ([], 0)

    async def test_a_bus_past_the_pickup_is_flagged_and_listed_last(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        gone = await _scenario(db_session, make_user, minutes_from_now=-10)
        trips = TripService(db_session)
        next_one = await trips.create_trip(
            route_id=gone.route_id,
            route_schedule_id=None,
            scheduled_departure_at=_near(30),
            scheduled_arrival_at=None,
            fare_amount=Decimal("8.00"),
            created_by=None,
        )
        await trips.assign_vehicle(next_one.id, gone.vehicle_id, assigned_by=None)
        await _on_the_road_at(db_session, gone, 5.75)  # between Legon and Circle

        offers, _ = await _search(db_session, gone)

        passed = _offer_for(offers, gone)
        assert passed.has_passed_pickup is True
        assert passed.vehicle_eta_to_pickup_minutes is None
        # It left first, but cannot be caught any more.
        assert [offer.summary.trip_id for offer in offers] == [next_one.id, gone.trip_id]

    async def test_booking_from_a_stop_the_bus_has_passed_is_refused(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        scenario = await _scenario(db_session, make_user, minutes_from_now=-10)
        await _on_the_road_at(db_session, scenario, 5.75)

        with pytest.raises(ConflictError) as refused:
            await book(
                db_session,
                (await make_user()).id,
                scenario,
                seat=0,
                origin=scenario.stop_ids[LEGON],
                confirm=False,
            )

        assert refused.value.code == "PICKUP_ALREADY_PASSED"

    async def test_booking_from_a_stop_still_ahead_works(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        scenario = await _scenario(db_session, make_user, minutes_from_now=-5)
        await _on_the_road_at(db_session, scenario, 5.65)

        booking = await book(
            db_session,
            (await make_user()).id,
            scenario,
            seat=0,
            origin=scenario.stop_ids[LEGON],
            confirm=False,
        )

        assert booking.origin_stop_id == scenario.stop_ids[LEGON]

    async def test_a_moving_bus_cannot_be_booked_from_its_first_stop(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        scenario = await _scenario(db_session, make_user, minutes_from_now=-5)
        await _on_the_road_at(db_session, scenario, 5.65)

        with pytest.raises(ConflictError) as refused:
            await book(db_session, (await make_user()).id, scenario, seat=0, confirm=False)

        assert refused.value.code == "PICKUP_ALREADY_PASSED"


class TestWhenItReachesThePickup:
    """``reaches_pickup_at``, the soonest sort and the longest wait (G42)."""

    async def _another_trip(
        self, session: AsyncSession, scenario: TripScenario, minutes: int
    ) -> uuid.UUID:
        trips = TripService(session)
        trip = await trips.create_trip(
            route_id=scenario.route_id,
            route_schedule_id=None,
            scheduled_departure_at=_near(minutes),
            scheduled_arrival_at=None,
            fare_amount=Decimal("8.00"),
            created_by=None,
        )
        await trips.assign_vehicle(trip.id, scenario.vehicle_id, assigned_by=None)
        return trip.id

    async def test_before_it_leaves_by_the_timetable(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        scenario = await _scenario(db_session, make_user)

        at_legon, _ = await _search(db_session, scenario)
        at_madina, _ = await _search(db_session, scenario, origin_stop_id=scenario.stop_ids[MADINA])

        offer = _offer_for(at_legon, scenario)
        departs = offer.summary.scheduled_departure_at
        # Legon is halfway along a 40-minute route, wherever they get off.
        assert offer.reaches_pickup_at == departs + timedelta(minutes=20)
        assert _offer_for(at_madina, scenario).reaches_pickup_at == departs
        assert offer.vehicle_eta_to_pickup_minutes is None

    async def test_getting_off_early_does_not_change_it(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        """What the app can't work out from ride_minutes by itself."""
        scenario = await _scenario(db_session, make_user)
        offers, _ = await _search(
            db_session,
            scenario,
            origin_stop_id=scenario.stop_ids[MADINA],
            destination_stop_id=scenario.stop_ids[LEGON],
        )
        offer = _offer_for(offers, scenario)
        assert offer.reaches_pickup_at == offer.summary.scheduled_departure_at

    async def test_late_leaving_counts_from_now(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        scenario = await _scenario(db_session, make_user, minutes_from_now=-10)
        before = datetime.now(UTC)
        offers, _ = await _search(db_session, scenario)
        reaches = _offer_for(offers, scenario).reaches_pickup_at
        assert reaches is not None
        assert before <= reaches - timedelta(minutes=20) <= datetime.now(UTC)

    async def test_on_the_road_by_its_position(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        scenario = await _scenario(db_session, make_user, minutes_from_now=-5)
        await _on_the_road_at(db_session, scenario, 5.65)
        before = datetime.now(UTC)
        offers, _ = await _search(db_session, scenario)
        offer = _offer_for(offers, scenario)
        assert offer.vehicle_eta_to_pickup_minutes == 10
        assert offer.reaches_pickup_at is not None
        assert before <= offer.reaches_pickup_at - timedelta(minutes=10) <= datetime.now(UTC)

    async def test_soonest_goes_by_the_pickup_not_the_departure(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        # On the road, 10 minutes from Legon; left first.
        moving = await _scenario(db_session, make_user, minutes_from_now=-30)
        await _on_the_road_at(db_session, moving, 5.65)
        # Already past Legon.
        gone = await self._another_trip(db_session, moving, -40)
        # A few minutes late leaving: counted from now, so 20 minutes from
        # Legon.
        late = await self._another_trip(db_session, moving, -10)
        await db_session.execute(
            update(Trip).where(Trip.id == gone).values(status=TripStatus.IN_PROGRESS)
        )
        await TrackingService(db_session, get_redis_client())._cache_location(
            LiveLocation(
                trip_id=gone,
                latitude=5.75,
                longitude=-1.0,
                speed_kmh=Decimal("30"),
                heading_degrees=None,
                recorded_at=datetime.now(UTC),
                is_stale=False,
            )
        )

        soonest, total = await _search(db_session, moving, sort="soonest")

        assert [o.summary.trip_id for o in soonest] == [moving.trip_id, late, gone]
        assert soonest[-1].reaches_pickup_at is None
        # The order holds across pages, not only within one.
        pages = [
            (await _search(db_session, moving, sort="soonest", limit=1, offset=page))[0]
            for page in range(total)
        ]
        assert [page[0].summary.trip_id for page in pages] == [moving.trip_id, late, gone]

    async def test_max_wait_leaves_out_what_comes_later_or_has_gone(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        moving = await _scenario(db_session, make_user, minutes_from_now=-30)
        await _on_the_road_at(db_session, moving, 5.65)  # 10 minutes away
        late = await self._another_trip(db_session, moving, -10)  # 20 minutes away

        soon, soon_total = await _search(db_session, moving, max_wait_minutes=15)
        longer, longer_total = await _search(db_session, moving, max_wait_minutes=25)
        none, none_total = await _search(db_session, moving, max_wait_minutes=5)
        from_the_start, _ = await _search(
            db_session, moving, origin_stop_id=moving.stop_ids[MADINA], max_wait_minutes=15
        )

        assert ([o.summary.trip_id for o in soon], soon_total) == ([moving.trip_id], 1)
        assert {o.summary.trip_id for o in longer} == {moving.trip_id, late}
        assert longer_total == 2
        assert (none, none_total) == ([], 0)
        # From Madina the moving bus has gone; the late one could leave now.
        assert [o.summary.trip_id for o in from_the_start] == [late]

    async def test_long_late_leaving_cannot_be_told(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        """A trip still to leave long after its time may never come: no time,
        not "now" (staging, 20 Dec)."""
        if datetime.now(UTC).time() < time(1, 0):
            pytest.skip("needs a departure an hour ago, on the same day")
        long_late = await _scenario(db_session, make_user, minutes_from_now=-60)
        on_time = await self._another_trip(db_session, long_late, 30)

        offers, _ = await _search(db_session, long_late, sort="soonest")
        waiting, total = await _search(db_session, long_late, max_wait_minutes=1440)

        assert _offer_for(offers, long_late).reaches_pickup_at is None
        assert [o.summary.trip_id for o in offers] == [on_time, long_late.trip_id]
        assert ([o.summary.trip_id for o in waiting], total) == ([on_time], 1)

    async def test_a_stop_the_route_was_never_timed_to(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        scenario = await _scenario(db_session, make_user)
        await db_session.execute(
            update(RouteStop)
            .where(RouteStop.route_id == scenario.route_id)
            .values(estimated_offset_minutes=None)
        )

        offers, _ = await _search(db_session, scenario, sort="soonest")
        waiting, _ = await _search(db_session, scenario, max_wait_minutes=1440)

        assert _offer_for(offers, scenario).reaches_pickup_at is None
        assert waiting == []


class TestBookingSeesTheLatestPosition:
    async def test_a_ping_not_yet_saved_to_the_database_still_counts(
        self, db_session: AsyncSession, make_user, require_redis: None
    ) -> None:
        """The database keeps a position only every few seconds; the live
        cache has every ping. Search reads the cache, so booking must too,
        or a bus search shows as gone could still be booked."""
        scenario = await _scenario(db_session, make_user, minutes_from_now=-5)
        await _on_the_road_at(db_session, scenario, 5.69)  # saved: just short of Legon
        tracking = TrackingService(db_session, get_redis_client())
        await tracking._cache_location(  # a later ping, cached but not yet saved
            LiveLocation(
                trip_id=scenario.trip_id,
                latitude=5.72,
                longitude=-1.0,
                speed_kmh=Decimal("30"),
                heading_degrees=None,
                recorded_at=datetime.now(UTC),
                is_stale=False,
            )
        )

        with pytest.raises(ConflictError) as refused:
            await BookingService(db_session, get_redis_client()).create_booking(
                (await make_user()).id,
                BookingCreateRequest(
                    trip_id=scenario.trip_id,
                    passengers=[PassengerInput(seat_id=scenario.seat_ids[0], full_name="Esi")],
                    origin_stop_id=scenario.stop_ids[LEGON],
                ),
                idempotency_key=None,
            )

        assert refused.value.code == "PICKUP_ALREADY_PASSED"

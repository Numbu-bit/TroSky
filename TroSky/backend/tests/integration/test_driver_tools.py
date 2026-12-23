"""What a driver's app gained in December 2026: rating passengers, how well
they answer requests, and going offline when their phone falls silent.
Against a real Postgres."""

from __future__ import annotations

from datetime import UTC, datetime, timedelta
from decimal import Decimal

import pytest
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings, get_settings
from app.core.exceptions import ConflictError, NotFoundError
from app.models.bookings import Booking
from app.models.driver_actions import ActedAs, DriverActionKind
from app.models.drivers import Driver
from app.models.notifications import Notification
from app.repositories.driver_action_repository import DriverActionRepository
from app.schemas.booking import BookingCreateRequest, PassengerInput
from app.services.alighting_service import AlightingService
from app.services.booking_acceptance_service import BookingAcceptanceService
from app.services.booking_service import BookingService
from app.services.driver_availability_service import DriverAvailabilityService
from app.services.rating_service import RatingService
from app.services.trip_service import TripService
from tests.integration.scenarios import (
    TripScenario,
    another_trip,
    approved_driver,
    book,
    build_trip_scenario,
    driver_service,
)

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


def _in(**ahead: float) -> datetime:
    return datetime.now(UTC) + timedelta(**ahead)


@pytest.fixture
def accepting() -> Settings:
    return get_settings().model_copy(update={"BOOKING_ACCEPTANCE_REQUIRED": True})


async def _request(
    session: AsyncSession, passenger_id, scenario: TripScenario, settings: Settings, seat: int
) -> Booking:
    return await BookingService(session, settings=settings).create_booking(
        passenger_id,
        BookingCreateRequest(
            trip_id=scenario.trip_id,
            passengers=[PassengerInput(seat_id=scenario.seat_ids[seat], full_name="Ama Owusu")],
        ),
        idempotency_key=None,
    )


class TestRatingAPassenger:
    async def test_once_their_ride_is_over_and_drivers_see_the_average(
        self, db_session: AsyncSession, make_user, accepting: Settings
    ) -> None:
        s = await build_trip_scenario(db_session, make_user, departure=_in(minutes=1))
        passenger = await make_user()
        booking = await book(db_session, passenger.id, s, seat=0)
        trips, ratings = TripService(db_session), RatingService(db_session)
        await trips.start_trip(s.trip_id, s.driver_user_id)

        with pytest.raises(ConflictError) as early:
            await ratings.rate_passenger(
                s.trip_id, booking.id, driver_id=s.driver_id, score=4, comment=None
            )
        assert early.value.code == "BOOKING_NOT_COMPLETED"
        [entry] = await trips.get_manifest(s.trip_id, s.driver_user_id)
        assert (entry.booking_id, entry.can_rate, entry.rated) == (booking.id, False, False)

        await AlightingService(db_session).mark_off(
            s.trip_id, entry.booking_passenger_id, actor_id=s.driver_user_id, as_admin=False
        )
        [entry] = await trips.get_manifest(s.trip_id, s.driver_user_id)
        assert entry.can_rate
        await ratings.rate_passenger(
            s.trip_id, booking.id, driver_id=s.driver_id, score=4, comment="Polite"
        )
        [entry] = await trips.get_manifest(s.trip_id, s.driver_user_id)
        assert (entry.can_rate, entry.rated) == (False, True)
        with pytest.raises(ConflictError) as twice:
            await ratings.rate_passenger(
                s.trip_id, booking.id, driver_id=s.driver_id, score=1, comment=None
            )
        assert twice.value.code == "ALREADY_RATED"

        other = await another_trip(db_session, make_user, s, departure=_in(hours=2))
        await _request(db_session, passenger.id, other, accepting, seat=0)
        await _request(db_session, (await make_user()).id, other, accepting, seat=1)
        requests, _ = await BookingAcceptanceService(
            db_session, settings=accepting
        ).requests_for_driver(other.driver_user_id, trip_id=None, limit=10, offset=0)
        assert {(r.passenger_rating, r.passenger_rating_count) for r in requests} == {
            (Decimal("4.0"), 1),
            (None, 0),
        }

    async def test_not_a_booking_of_another_trip(self, db_session: AsyncSession, make_user) -> None:
        s = await build_trip_scenario(db_session, make_user, departure=_in(hours=1))
        other = await another_trip(db_session, make_user, s, departure=_in(hours=2))
        booking = await book(db_session, (await make_user()).id, s, seat=0)
        with pytest.raises(NotFoundError):
            await RatingService(db_session).rate_passenger(
                other.trip_id, booking.id, driver_id=other.driver_id, score=5, comment=None
            )


class TestPerformance:
    async def test_answers_and_trips_given_back(
        self, db_session: AsyncSession, make_user, accepting: Settings
    ) -> None:
        s = await build_trip_scenario(db_session, make_user, departure=_in(hours=2))
        drivers = driver_service(db_session)
        fresh = await drivers.performance(s.driver_user_id, days=30)
        assert (fresh.acceptance_rate, fresh.cancellation_rate) == (None, None)

        acceptance = BookingAcceptanceService(db_session, settings=accepting)
        admin = await make_user()
        for seat, answer in enumerate(("accept", "decline", "ignore", "admin")):
            booking = await _request(db_session, (await make_user()).id, s, accepting, seat=seat)
            if answer == "accept":
                await acceptance.accept(booking.id, actor_id=s.driver_user_id, as_admin=False)
            elif answer == "decline":
                await acceptance.decline(
                    booking.id, actor_id=s.driver_user_id, as_admin=False, reason="Full boot"
                )
            elif answer == "admin":  # not this driver's doing
                await acceptance.accept(booking.id, actor_id=admin.id, as_admin=True)
            else:
                offer = await acceptance._offers.pending_for_booking(booking.id)
                assert offer is not None
                offer.expires_at = _in(seconds=-1)
                await db_session.flush()
                assert await acceptance.handle_unanswered(booking.id)

        done = await drivers.performance(s.driver_user_id, days=30)
        assert (done.requests_received, done.requests_accepted) == (3, 1)
        assert done.acceptance_rate == 33
        # Accepting a booking took the trip on; then they gave it back.
        assert (done.trips_accepted, done.cancellation_rate) == (1, 0)
        await TripService(db_session).respond(
            s.trip_id,
            actor_id=s.driver_user_id,
            accept=False,
            reason="Vehicle problem",
            as_admin=False,
        )
        assert (await drivers.performance(s.driver_user_id, days=30)).cancellation_rate == 100


class TestSilentPhones:
    async def _online(self, session: AsyncSession, make_user) -> Driver:
        user, _ = await approved_driver(session, make_user)
        return await DriverAvailabilityService(session).set_online(user.id, online=True)

    async def test_goes_offline_and_is_told(self, db_session: AsyncSession, make_user) -> None:
        silent = await self._online(db_session, make_user)
        alive = await self._online(db_session, make_user)
        locked = await self._online(db_session, make_user)
        for driver in (silent, alive, locked):
            driver.last_seen_at = _in(minutes=-31)
        await db_session.flush()
        service = DriverAvailabilityService(db_session)
        await service.seen(alive.user_id)
        trip = await build_trip_scenario(db_session, make_user, departure=_in(hours=2))
        for driver in (silent, alive):
            await DriverActionRepository(db_session).record(
                kind=DriverActionKind.BOOKING_UNANSWERED,
                trip_id=trip.trip_id,
                driver_id=driver.id,
                acted_as=ActedAs.SYSTEM,
                actor_id=None,
            )
        alive.last_seen_at = _in(minutes=1)
        await db_session.flush()

        assert await service.offline_if_silent(minutes=0) == 0
        assert await service.offline_if_silent(minutes=30) >= 1

        await db_session.refresh(silent)
        await db_session.refresh(alive)
        await db_session.refresh(locked)
        # A locked phone with nothing missed stays online.
        assert (silent.is_online, alive.is_online, locked.is_online) == (False, True, True)
        titles = await db_session.scalars(
            select(Notification.title).where(Notification.user_id == silent.user_id)
        )
        assert "You're offline" in titles.all()

    async def test_not_with_a_trip_under_way(self, db_session: AsyncSession, make_user) -> None:
        s = await build_trip_scenario(db_session, make_user, departure=_in(minutes=1))
        await TripService(db_session).start_trip(s.trip_id, s.driver_user_id)
        driver = await db_session.get(Driver, s.driver_id)
        assert driver is not None
        driver.last_seen_at = _in(hours=-3)
        await db_session.flush()
        await DriverAvailabilityService(db_session).offline_if_silent(minutes=30)
        await db_session.refresh(driver)
        assert driver.is_online

    async def test_seen_writes_once_a_minute(self, db_session: AsyncSession, make_user) -> None:
        driver = await self._online(db_session, make_user)
        service = DriverAvailabilityService(db_session)
        first = driver.last_seen_at
        await service.seen(driver.user_id)
        await db_session.refresh(driver)
        assert driver.last_seen_at == first

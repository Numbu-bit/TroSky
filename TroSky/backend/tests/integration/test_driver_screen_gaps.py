"""The driver screens' backend gaps (Figma D2, D4, D6, D8) against a real
Postgres: passengers told of an incident, a ticket reference typed in, a
ride request's length and time, and earnings per trip."""

from __future__ import annotations

import uuid
from datetime import UTC, date, datetime, timedelta
from decimal import Decimal

import pytest
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.exceptions import InvalidStateTransitionError, TicketValidationError
from app.models.notifications import Notification, NotificationTopic
from app.models.payments import WalletReferenceType
from app.models.safety import IncidentType
from app.models.tickets import TicketStatus
from app.repositories.route_geometry import RouteGeometryRepository
from app.repositories.ticket_repository import TicketRepository
from app.schemas.booking import BookingCreateRequest, PassengerInput
from app.services.booking_acceptance_service import BookingAcceptanceService
from app.services.booking_service import BookingService
from app.services.safety_service import SafetyService
from app.services.ticket_service import TicketService
from app.services.wallet_service import WalletService
from tests.integration.scenarios import TripScenario, book, build_trip_scenario

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]

MADINA, LEGON, CIRCLE = 0, 1, 2


async def _scenario(
    session: AsyncSession, make_user, *, departure: datetime | None = None
) -> TripScenario:
    return await build_trip_scenario(
        session, make_user, departure=departure or datetime.now(UTC) + timedelta(hours=2)
    )


async def _incident_notices(session: AsyncSession, user_id: uuid.UUID) -> list[Notification]:
    rows = await session.scalars(select(Notification).where(Notification.user_id == user_id))
    return [note for note in rows if note.data.get("type") == "trip_incident"]


class TestIncidentNews:
    async def _report(
        self, session: AsyncSession, scenario: TripScenario, by: uuid.UUID, kind: IncidentType
    ):
        return await SafetyService(session).report_incident(
            scenario.trip_id,
            reported_by=by,
            incident_type=kind,
            severity=None,
            description="Right front tyre burst near the Circle interchange.",
            latitude=None,
            longitude=None,
        )

    async def test_the_drivers_report_reaches_everyone_booked(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario = await _scenario(db_session, make_user)
        first, second, unpaid = await make_user(), await make_user(), await make_user()
        await book(db_session, first.id, scenario, seat=0)
        await book(db_session, second.id, scenario, seat=1)
        await book(db_session, unpaid.id, scenario, seat=2, confirm=False)

        incident = await self._report(
            db_session, scenario, scenario.driver_user_id, IncidentType.BREAKDOWN
        )

        for passenger in (first, second):
            [notice] = await _incident_notices(db_session, passenger.id)
            assert notice.title == "Your driver reported a breakdown"
            assert notice.topic == NotificationTopic.SAFETY
            # TroSky's words, never the driver's.
            assert "tyre" not in notice.body.lower()
            assert notice.data["incident_id"] == str(incident.id)
        # Not paid, so not on the trip yet.
        assert await _incident_notices(db_session, unpaid.id) == []

    async def test_a_passenger_issue_is_not_told_to_the_others(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario = await _scenario(db_session, make_user)
        passenger = await make_user()
        await book(db_session, passenger.id, scenario, seat=0)

        await self._report(
            db_session, scenario, scenario.driver_user_id, IncidentType.PASSENGER_ISSUE
        )

        assert await _incident_notices(db_session, passenger.id) == []

    async def test_a_passengers_own_report_is_not_told_to_the_others(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario = await _scenario(db_session, make_user)
        reporter, other = await make_user(), await make_user()
        await book(db_session, reporter.id, scenario, seat=0)
        await book(db_session, other.id, scenario, seat=1)

        await self._report(db_session, scenario, reporter.id, IncidentType.SAFETY_CONCERN)

        assert await _incident_notices(db_session, other.id) == []


class TestTypedTicketReference:
    async def test_it_boards_like_a_scan(self, db_session: AsyncSession, make_user) -> None:
        scenario = await _scenario(db_session, make_user)
        booking = await book(db_session, (await make_user()).id, scenario, seat=0)
        [ticket] = await TicketRepository(db_session).list_for_booking(booking.id)
        tickets = TicketService(db_session)
        typed = ticket.ticket_reference.removeprefix("TKT-").lower()

        boarded = await tickets.validate_reference(
            typed, trip_id=scenario.trip_id, validated_by=scenario.driver_user_id
        )

        assert boarded.id == ticket.id
        assert boarded.status == TicketStatus.VALIDATED
        with pytest.raises(InvalidStateTransitionError):
            await tickets.validate_reference(
                typed, trip_id=scenario.trip_id, validated_by=scenario.driver_user_id
            )

    async def test_another_trips_ticket_or_an_unknown_one_is_refused(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario = await _scenario(db_session, make_user)
        other = await _scenario(db_session, make_user)
        booking = await book(db_session, (await make_user()).id, scenario, seat=0)
        [ticket] = await TicketRepository(db_session).list_for_booking(booking.id)
        tickets = TicketService(db_session)

        with pytest.raises(TicketValidationError):
            await tickets.validate_reference(
                ticket.ticket_reference, trip_id=other.trip_id, validated_by=other.driver_user_id
            )
        with pytest.raises(TicketValidationError):
            await tickets.validate_reference(
                "TKT-NOSUCH00", trip_id=scenario.trip_id, validated_by=scenario.driver_user_id
            )


class TestRideRequest:
    async def test_how_far_and_how_long_the_passenger_rides(
        self, db_session: AsyncSession, make_user
    ) -> None:
        accepting = get_settings().model_copy(update={"BOOKING_ACCEPTANCE_REQUIRED": True})
        scenario = await _scenario(db_session, make_user)
        await BookingService(db_session, settings=accepting).create_booking(
            (await make_user()).id,
            BookingCreateRequest(
                trip_id=scenario.trip_id,
                passengers=[PassengerInput(seat_id=scenario.seat_ids[0], full_name="Ama")],
                origin_stop_id=scenario.stop_ids[LEGON],
                destination_stop_id=scenario.stop_ids[CIRCLE],
            ),
            idempotency_key=None,
        )

        requests, _ = await BookingAcceptanceService(db_session, None, accepting).requests(
            driver_id=scenario.driver_id, trip_id=scenario.trip_id, limit=10, offset=0
        )

        [request] = requests
        geometry = (await RouteGeometryRepository(db_session).for_routes([scenario.route_id]))[
            scenario.route_id
        ]
        legon, circle = scenario.stop_ids[LEGON], scenario.stop_ids[CIRCLE]
        assert request.distance_km is not None
        assert request.distance_km > 0
        assert request.distance_km == geometry.ride_km(legon, circle)
        assert request.duration_minutes == geometry.ride_minutes(legon, circle)


def _at(day: str) -> datetime:
    return datetime.fromisoformat(f"{day}T12:00:00+00:00")


async def _earn(
    session: AsyncSession, user_id: uuid.UUID, amount: str, *, booking_id: uuid.UUID, on: datetime
) -> None:
    """A trip earning credited at ``on``, as the end of a ride credits it."""
    transaction = await WalletService(session).credit(
        user_id,
        amount=Decimal(amount),
        reference_type=WalletReferenceType.TRIP_EARNING,
        reference_id=booking_id,
        description="Trip earning",
    )
    transaction.created_at = on
    await session.flush()


class TestEarningsPerTrip:
    async def test_each_trip_and_they_add_up_to_the_summary(
        self, db_session: AsyncSession, make_user
    ) -> None:
        driver = await make_user()
        first = await _scenario(db_session, make_user, departure=_at("2031-03-01"))
        second = await _scenario(db_session, make_user, departure=_at("2031-03-02"))
        on_first = [await book(db_session, (await make_user()).id, first, seat=s) for s in (0, 1)]
        on_second = await book(db_session, (await make_user()).id, second, seat=0)
        await _earn(db_session, driver.id, "10.00", booking_id=on_first[0].id, on=_at("2031-03-03"))
        await _earn(db_session, driver.id, "5.00", booking_id=on_first[1].id, on=_at("2031-03-03"))
        await _earn(db_session, driver.id, "7.50", booking_id=on_second.id, on=_at("2031-03-04"))
        wallets = WalletService(db_session)

        trips, total = await wallets.earnings_per_trip(
            driver.id, start=date(2031, 3, 3), end=date(2031, 3, 4), limit=10, offset=0
        )
        summary = await wallets.earnings_summary(
            driver.id, period="day", start=date(2031, 3, 3), end=date(2031, 3, 4)
        )
        one_day, _ = await wallets.earnings_per_trip(
            driver.id, start=date(2031, 3, 3), end=date(2031, 3, 3), limit=10, offset=0
        )

        # Latest departure first.
        assert total == 2
        assert [(t.trip_id, t.amount, t.passengers) for t in trips] == [
            (second.trip_id, Decimal("7.50"), 1),
            (first.trip_id, Decimal("15.00"), 2),
        ]
        assert trips[1].route_name == first.route_name
        assert (trips[1].origin_stop_name, trips[1].destination_stop_name) == (
            first.stop_names[MADINA],
            first.stop_names[CIRCLE],
        )
        assert trips[1].departure_at == _at("2031-03-01")
        assert sum(t.amount for t in trips) == summary.total
        assert [t.trip_id for t in one_day] == [first.trip_id]

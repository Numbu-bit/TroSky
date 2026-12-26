"""The vehicle came and the passenger wasn't there: no refund, and their
booking moves to the next vehicle on the same stretch, until it has missed the
last one: then the money is split 90/5/5. Against a real
Postgres, on the Madina -> Legon -> Circle scenario (stops ~10 km apart)."""

from __future__ import annotations

import uuid
from datetime import UTC, datetime, timedelta
from decimal import ROUND_DOWN, ROUND_HALF_UP, Decimal
from itertools import pairwise

import pytest
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings, get_settings
from app.core.exceptions import (
    ConflictError,
    ForbiddenError,
    InvalidStateTransitionError,
    NotFoundError,
    TicketValidationError,
)
from app.models.bookings import (
    Booking,
    BookingPassenger,
    BookingStatus,
    CancellationRequest,
    CancellationStatus,
)
from app.models.driver_actions import DriverAction, DriverActionKind
from app.models.notifications import Notification
from app.models.payments import (
    Payment,
    PaymentStatus,
    RefundRequest,
    RefundStatus,
    WalletReferenceType,
)
from app.models.tickets import Ticket, TicketStatus
from app.repositories.booking_repository import BookingRepository
from app.repositories.tracking_repository import TripLocationRepository
from app.repositories.trip_repository import TripRepository
from app.schemas.booking import BookingCreateRequest, PassengerInput
from app.services.alighting_service import AlightingService
from app.services.booking_service import BookingService
from app.services.no_show_service import NoShowService
from app.services.payment_service import PaymentService
from app.services.refund_service import RefundService
from app.services.ticket_service import TicketService
from app.services.trip_service import TripService
from app.services.wallet_service import WalletService
from tests.integration.scenarios import (
    TripScenario,
    another_trip,
    book,
    build_trip_scenario,
    pay_for,
)

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]

MADINA, LEGON, CIRCLE = 0, 1, 2


def _in(**ahead: float) -> datetime:
    return datetime.now(UTC) + timedelta(**ahead)


async def _leaving_soon(session: AsyncSession, make_user) -> TripScenario:
    return await build_trip_scenario(session, make_user, departure=_in(minutes=1))


async def _start(session: AsyncSession, scenario: TripScenario) -> None:
    """On the road, a minute after its departure time."""
    trip = await TripService(session).start_trip(scenario.trip_id, scenario.driver_user_id)
    trip.scheduled_departure_at = _in(minutes=-1)
    await session.flush()


async def _riders(session: AsyncSession, booking: Booking) -> list[BookingPassenger]:
    return await BookingRepository(session).list_passengers(booking.id)


async def _mark(
    session: AsyncSession,
    scenario: TripScenario,
    booking: Booking,
    *,
    rider: int = 0,
    settings: Settings | None = None,
) -> Booking:
    passenger = (await _riders(session, booking))[rider]
    return await NoShowService(session, settings=settings).mark(
        scenario.trip_id, passenger.id, actor_id=scenario.driver_user_id, as_admin=False
    )


async def _titles(session: AsyncSession, user_id: uuid.UUID) -> list[str]:
    return list(
        await session.scalars(select(Notification.title).where(Notification.user_id == user_id))
    )


async def _ticket(session: AsyncSession, booking: Booking) -> Ticket:
    ticket = await session.scalar(select(Ticket).where(Ticket.booking_id == booking.id))
    assert ticket is not None
    return ticket


async def _job(session: AsyncSession) -> dict[str, int]:
    """What the worker does every 30 seconds."""
    counts = await NoShowService(session).find_next_vehicles()
    return {outcome: count for outcome, count in counts.items() if count}


async def _refunds(session: AsyncSession, booking: Booking) -> list[RefundRequest]:
    return list(
        await session.scalars(select(RefundRequest).where(RefundRequest.booking_id == booking.id))
    )


def _part(booking: Booking, percent: str) -> Decimal:
    """Rounded as the code does: the driver's 5% down, the refund half up."""
    how = ROUND_DOWN if percent == "5" else ROUND_HALF_UP
    return (booking.total_amount * Decimal(percent) / 100).quantize(Decimal("0.01"), rounding=how)


async def _taken(session: AsyncSession, scenario: TripScenario) -> set[uuid.UUID]:
    return await BookingRepository(session).list_active_seat_ids_for_trip(scenario.trip_id)


class TestMoved:
    async def test_to_the_next_vehicle_with_the_same_ticket_and_price(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first = await _leaving_soon(db_session, make_user)
        later = await another_trip(db_session, make_user, first, departure=_in(hours=5))
        following = await another_trip(db_session, make_user, first, departure=_in(hours=2))
        passenger = await make_user()
        booking = await book(db_session, passenger.id, first, seat=0)
        paid, reference = (
            booking.total_amount,
            (await _ticket(db_session, booking)).ticket_reference,
        )
        await _start(db_session, first)

        moved = await _mark(db_session, first, booking)

        assert moved.trip_id == following.trip_id != later.trip_id
        assert moved.status == BookingStatus.CONFIRMED
        assert moved.total_amount == paid
        assert (moved.no_show_count, moved.next_vehicle_since) == (1, None)
        [rider] = await _riders(db_session, moved)
        assert rider.no_show_at is None
        assert rider.seat_id in following.seat_ids
        assert await _taken(db_session, first) == set()
        assert await _taken(db_session, following) == {rider.seat_id}
        assert "You're on the next vehicle" in await _titles(db_session, passenger.id)
        assert "Passenger added to your trip" in await _titles(db_session, following.driver_user_id)

        # The ticket boards the new vehicle, and no longer the old one.
        ticket = await _ticket(db_session, moved)
        assert (ticket.ticket_reference, ticket.status) == (reference, TicketStatus.ISSUED)
        tickets = TicketService(db_session)
        with pytest.raises(TicketValidationError):
            await tickets.validate_reference(
                reference, trip_id=first.trip_id, validated_by=first.driver_user_id
            )
        await tickets.validate_reference(
            reference, trip_id=following.trip_id, validated_by=following.driver_user_id
        )

    async def test_the_missed_trip_ending_leaves_the_booking_alone(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first = await _leaving_soon(db_session, make_user)
        booking = await book(db_session, (await make_user()).id, first, seat=0)
        await _start(db_session, first)

        waiting = await _mark(db_session, first, booking)
        assert waiting.next_vehicle_since is not None  # no other vehicle yet
        await TripService(db_session).end_trip(first.trip_id, first.driver_user_id)

        assert waiting.status == BookingStatus.CONFIRMED
        # Nobody rode, so nobody is paid for it.
        assert await WalletService(db_session).get_balance(first.driver_user_id) == 0
        upcoming, _ = await BookingRepository(db_session).list_for_passenger(
            booking.passenger_id, upcoming=True, limit=10, offset=0
        )
        assert [b.id for b in upcoming] == [booking.id]

    async def test_waits_until_a_vehicle_has_room(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first = await _leaving_soon(db_session, make_user)
        passenger = await make_user()
        booking = await book(db_session, passenger.id, first, seat=0)
        await _start(db_session, first)
        await _mark(db_session, first, booking)
        assert "You missed your vehicle" in await _titles(db_session, passenger.id)

        assert await _job(db_session) == {}
        following = await another_trip(db_session, make_user, first, departure=_in(hours=1))
        assert await _job(db_session) == {"moved": 1}
        assert booking.trip_id == following.trip_id
        assert await _job(db_session) == {}

    async def test_not_onto_one_they_cannot_reach_in_time(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first = await _leaving_soon(db_session, make_user)
        await another_trip(db_session, make_user, first, departure=_in(minutes=3))
        reachable = await another_trip(db_session, make_user, first, departure=_in(minutes=40))
        booking = await book(db_session, (await make_user()).id, first, seat=0)
        await _start(db_session, first)
        assert (await _mark(db_session, first, booking)).trip_id == reachable.trip_id

    async def test_a_full_vehicle_is_passed_over(self, db_session: AsyncSession, make_user) -> None:
        first = await _leaving_soon(db_session, make_user)
        full = await another_trip(db_session, make_user, first, departure=_in(hours=1), seats=1)
        await book(db_session, (await make_user()).id, full, seat=0)
        free = await another_trip(db_session, make_user, first, departure=_in(hours=2))
        booking = await book(db_session, (await make_user()).id, first, seat=0)
        await _start(db_session, first)
        assert (await _mark(db_session, first, booking)).trip_id == free.trip_id

    async def test_after_the_longest_wait_the_team_decides_once(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first = await _leaving_soon(db_session, make_user)
        booking = await book(db_session, (await make_user()).id, first, seat=0)
        await _start(db_session, first)
        await _mark(db_session, first, booking)
        booking.next_vehicle_since = _in(hours=-73)
        await db_session.flush()

        assert await _job(db_session) == {"given_up": 1}
        assert await _job(db_session) == {}
        requests, _ = await BookingRepository(db_session).list_cancellation_requests(
            status=CancellationStatus.PENDING, limit=50, offset=0
        )
        assert [r.booking_id for r in requests].count(booking.id) == 1
        assert booking.status == BookingStatus.CONFIRMED


class TestNoRefund:
    async def test_moved_three_times_then_minutes_to_cancel_then_cancelled(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first = await _leaving_soon(db_session, make_user)
        vehicles = [first]
        for hours in range(1, 5):
            vehicles.append(
                await another_trip(db_session, make_user, first, departure=_in(hours=hours))
            )
        passenger = await make_user()
        booking = await book(db_session, passenger.id, first, seat=0)
        await pay_for(db_session, booking)
        for missed, following in pairwise(vehicles[:4]):
            await _start(db_session, missed)
            assert (await _mark(db_session, missed, booking)).trip_id == following.trip_id
        last = vehicles[3]
        await _start(db_session, last)

        asked = await _mark(db_session, last, booking)

        # Not moved to the fifth vehicle; still theirs to cancel for 5 minutes.
        assert (asked.trip_id, asked.status) == (last.trip_id, BookingStatus.CONFIRMED)
        assert asked.no_show_count == 4
        assert asked.no_show_cancel_by is not None
        assert _in(minutes=4) < asked.no_show_cancel_by <= _in(minutes=5)
        assert await _taken(db_session, last) == set()
        assert (await _ticket(db_session, asked)).status == TicketStatus.REVOKED
        assert "Cancel your booking" in await _titles(db_session, passenger.id)
        assert await _job(db_session) == {}
        await TripService(db_session).end_trip(last.trip_id, last.driver_user_id)
        assert asked.status == BookingStatus.CONFIRMED

        asked.no_show_cancel_by = _in(seconds=-1)
        await db_session.flush()
        assert await _job(db_session) == {"cancelled": 1}
        assert await _job(db_session) == {}
        assert asked.status == BookingStatus.REFUND_PENDING
        [refund] = await _refunds(db_session, booking)
        assert (refund.amount, refund.status) == (_part(booking, "90"), RefundStatus.PENDING)
        # The last vehicle's driver is paid for coming, the others aren't.
        wallets = WalletService(db_session)
        assert await wallets.get_balance(last.driver_user_id) == _part(booking, "5")
        for earlier in vehicles[:3]:
            assert await wallets.get_balance(earlier.driver_user_id) == 0
        assert "Your booking was cancelled" in await _titles(db_session, passenger.id)

    async def _out_of_moves(self, session: AsyncSession, make_user) -> tuple[TripScenario, Booking]:
        none = get_settings().model_copy(update={"NO_SHOW_MAX_MOVES": 0})
        first = await _leaving_soon(session, make_user)
        await another_trip(session, make_user, first, departure=_in(hours=1))
        booking = await book(session, (await make_user()).id, first, seat=0)
        await pay_for(session, booking)
        await _start(session, first)
        await _mark(session, first, booking, settings=none)
        assert booking.no_show_cancel_by is not None
        return first, booking

    async def _cancel(self, session: AsyncSession, booking: Booking) -> Booking:
        """What the passenger's cancel button does."""
        cancelled = await BookingService(session).cancel_booking(
            booking.id, requesting_user_id=booking.passenger_id, reason=None
        )
        await PaymentService(session).create_refund_request_for_cancelled_booking(
            cancelled, requested_by=booking.passenger_id
        )
        return cancelled

    async def test_cancelling_in_those_minutes_needs_no_review_and_gives_90_percent_back(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first, booking = await self._out_of_moves(db_session, make_user)
        [view] = await BookingService(db_session).describe([booking])
        assert view.missed_refund == _part(booking, "90")

        cancelled = await self._cancel(db_session, booking)

        assert cancelled.status == BookingStatus.REFUND_PENDING
        cancelled.no_show_cancel_by = _in(seconds=-1)
        await db_session.flush()
        assert await _job(db_session) == {}
        [refund] = await _refunds(db_session, booking)
        assert refund.amount == _part(booking, "90")
        wallets = WalletService(db_session)
        assert await wallets.get_balance(first.driver_user_id) == _part(booking, "5")
        [entry], _ = await wallets.list_transactions(first.driver_user_id, limit=5, offset=0)
        assert entry.reference_type == WalletReferenceType.TRIP_EARNING
        today = datetime.now(UTC).date()
        [earned], _ = await wallets.earnings_per_trip(
            first.driver_user_id, start=today, end=today, limit=5, offset=0
        )
        assert (earned.trip_id, earned.passengers) == (first.trip_id, 0)

    async def test_a_tap_after_the_system_cancelled_it_changes_nothing(
        self, db_session: AsyncSession, make_user
    ) -> None:
        _, booking = await self._out_of_moves(db_session, make_user)
        booking.no_show_cancel_by = _in(seconds=-1)
        await db_session.flush()
        assert await _job(db_session) == {"cancelled": 1}
        with pytest.raises(InvalidStateTransitionError):
            await self._cancel(db_session, booking)
        assert booking.status == BookingStatus.REFUND_PENDING
        [view] = await BookingService(db_session).describe([booking])
        assert view.missed_refund == _part(booking, "90")

    async def test_no_more_than_that_is_ever_paid_out(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first, booking = await self._out_of_moves(db_session, make_user)
        await self._cancel(db_session, booking)
        payments = PaymentService(db_session)
        again = await payments.create_refund_request_for_cancelled_booking(
            booking, requested_by=None
        )
        [refund] = await _refunds(db_session, booking)
        assert again is refund

        admin = await make_user()
        refunds = RefundService(db_session)
        for _ in range(2):
            await refunds.approve_and_process(refund.id, reviewer_id=admin.id, notes=None)

        wallets = WalletService(db_session)
        back, driver = _part(booking, "90"), _part(booking, "5")
        assert await wallets.get_balance(booking.passenger_id) == back
        assert await wallets.get_balance(first.driver_user_id) == driver
        assert booking.status == BookingStatus.REFUNDED
        payment = await db_session.get_one(Payment, refund.payment_id)
        assert payment.status == PaymentStatus.PARTIALLY_REFUNDED
        # TroSky keeps what is left: 5% too, with the pesewa of the rounding.
        assert payment.refunded_amount == back
        assert payment.amount - back - driver - _part(booking, "5") <= Decimal("0.01")
        [view] = await BookingService(db_session).describe([booking])
        assert view.missed_refund == back

    async def test_the_driver_who_came_is_paid_not_who_has_the_trip_since(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first, booking = await self._out_of_moves(db_session, make_user)
        other = await another_trip(db_session, make_user, first, departure=_in(hours=9))
        assignment = await TripRepository(db_session).get_active_driver_assignment(first.trip_id)
        assert assignment is not None
        assignment.is_active = False
        await db_session.flush()
        await self._cancel(db_session, booking)
        wallets = WalletService(db_session)
        assert await wallets.get_balance(first.driver_user_id) == _part(booking, "5")
        assert await wallets.get_balance(other.driver_user_id) == 0

    async def test_a_time_left_behind_by_an_older_worker_does_not_count(
        self, db_session: AsyncSession, make_user
    ) -> None:
        _, booking = await self._out_of_moves(db_session, make_user)
        assert booking.cancel_by == booking.no_show_cancel_by
        booking.next_vehicle_since = None
        assert booking.cancel_by is None

    async def test_the_team_decides_first_when_they_had_asked_to_cancel(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first, booking, request = await self._asked_before_the_last_miss(db_session, make_user)
        titles = await _titles(db_session, booking.passenger_id)
        assert "You missed your vehicle" in titles
        assert "Cancel your booking" not in titles
        assert booking.no_show_cancel_by is None
        assert await _job(db_session) == {}

        await BookingService(db_session).review_cancellation_request(
            request.id,
            reviewer_id=first.driver_user_id,
            approve=False,
            refund_eligible=False,
            notes=None,
        )
        assert await _job(db_session) == {"asked": 1}
        assert booking.trip_id == first.trip_id
        assert booking.no_show_cancel_by is not None

    async def test_the_team_approving_that_request_gives_the_90_percent(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first, booking, request = await self._asked_before_the_last_miss(db_session, make_user)
        await BookingService(db_session).review_cancellation_request(
            request.id,
            reviewer_id=(await make_user()).id,
            approve=True,
            refund_eligible=False,  # forgotten: it is theirs all the same
            notes=None,
        )
        refund = await PaymentService(db_session).create_refund_request_for_cancelled_booking(
            booking, requested_by=None
        )
        assert refund is not None
        assert refund.amount == _part(booking, "90")
        balance = await WalletService(db_session).get_balance(first.driver_user_id)
        assert balance == _part(booking, "5")

    async def _asked_before_the_last_miss(
        self, db_session: AsyncSession, make_user
    ) -> tuple[TripScenario, Booking, CancellationRequest]:
        first = await _leaving_soon(db_session, make_user)
        await another_trip(db_session, make_user, first, departure=_in(hours=1))
        booking = await book(db_session, (await make_user()).id, first, seat=0)
        await pay_for(db_session, booking)
        booking.no_show_count = 3
        await _start(db_session, first)
        request = await BookingRepository(db_session).create_cancellation_request(
            booking_id=booking.id,
            requested_by=booking.passenger_id,
            reason="Ill",
            status=CancellationStatus.PENDING,
            refund_eligible=False,
        )
        await _mark(db_session, first, booking)
        return first, booking, request

    async def test_a_request_left_over_cannot_refund_a_cancelled_booking(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first, booking = await self._out_of_moves(db_session, make_user)
        request = await BookingRepository(db_session).create_cancellation_request(
            booking_id=booking.id,
            requested_by=booking.passenger_id,
            reason="Ill",
            status=CancellationStatus.PENDING,
            refund_eligible=False,
        )
        service = BookingService(db_session)
        await service.cancel_booking(
            booking.id, requesting_user_id=booking.passenger_id, reason=None
        )
        with pytest.raises(InvalidStateTransitionError):
            await service.review_cancellation_request(
                request.id,
                reviewer_id=first.driver_user_id,
                approve=True,
                refund_eligible=True,
                notes=None,
            )
        assert booking.status == BookingStatus.REFUND_PENDING

    async def test_no_moves_can_be_the_limit_and_the_unpaid_have_no_ticket(
        self, db_session: AsyncSession, make_user
    ) -> None:
        once = get_settings().model_copy(update={"NO_SHOW_MAX_MOVES": 0})
        first = await _leaving_soon(db_session, make_user)
        await another_trip(db_session, make_user, first, departure=_in(hours=1))
        paid = await book(db_session, (await make_user()).id, first, seat=0)
        unpaid = await book(db_session, (await make_user()).id, first, seat=1, confirm=False)
        await _start(db_session, first)
        assert (await _mark(db_session, first, paid, settings=once)).no_show_cancel_by is not None
        with pytest.raises(ConflictError) as refused:
            await _mark(db_session, first, unpaid, settings=once)
        assert refused.value.code == "BOOKING_NOT_PAID"

    async def test_cancelling_after_a_move_is_not_a_way_to_a_refund(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first = await _leaving_soon(db_session, make_user)
        await another_trip(db_session, make_user, first, departure=_in(hours=2))
        booking = await book(db_session, (await make_user()).id, first, seat=0)
        await _start(db_session, first)
        await _mark(db_session, first, booking)

        cancelled = await BookingService(db_session).cancel_booking(
            booking.id, requesting_user_id=booking.passenger_id, reason=None
        )
        assert cancelled.status == BookingStatus.CANCELLED

    async def test_a_next_trip_trosky_cancels_is_refunded(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first = await _leaving_soon(db_session, make_user)
        second = await another_trip(db_session, make_user, first, departure=_in(hours=2))
        booking = await book(db_session, (await make_user()).id, first, seat=0)
        await _start(db_session, first)
        await _mark(db_session, first, booking)

        await BookingService(db_session).cancel_all_for_trip(
            second.trip_id, cancelled_by=None, reason="Breakdown"
        )
        assert booking.status == BookingStatus.REFUND_PENDING


class TestWhoAndWhen:
    async def test_not_before_the_trip_is_on_the_road_nor_once_boarded(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first = await _leaving_soon(db_session, make_user)
        booking = await book(db_session, (await make_user()).id, first, seat=0)
        with pytest.raises(ConflictError) as early:
            await _mark(db_session, first, booking)
        assert early.value.code == "TRIP_NOT_ON_THE_ROAD"

        await _start(db_session, first)
        await TicketService(db_session).validate_reference(
            (await _ticket(db_session, booking)).ticket_reference,
            trip_id=first.trip_id,
            validated_by=first.driver_user_id,
        )
        with pytest.raises(ConflictError) as aboard:
            await _mark(db_session, first, booking)
        assert aboard.value.code == "PASSENGER_BOARDED"

    async def test_not_before_the_vehicle_reaches_their_stop(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first = await _leaving_soon(db_session, make_user)
        booking = await book(
            db_session,
            (await make_user()).id,
            first,
            seat=0,
            origin=first.stop_ids[LEGON],
            destination=first.stop_ids[CIRCLE],
        )
        await _start(db_session, first)

        async def at(latitude: float) -> None:
            await TripLocationRepository(db_session).create(
                trip_id=first.trip_id,
                latitude=latitude,
                longitude=-1.0,
                speed_kmh=None,
                heading_degrees=None,
                accuracy_meters=None,
                recorded_at=datetime.now(UTC),
            )

        # No position yet: the timetable says it isn't there.
        with pytest.raises(ConflictError) as unknown:
            await _mark(db_session, first, booking)
        assert unknown.value.code == "NOT_AT_PICKUP_YET"
        await at(5.62)  # just out of Madina
        with pytest.raises(ConflictError) as early:
            await _mark(db_session, first, booking)
        assert early.value.code == "NOT_AT_PICKUP_YET"
        await at(5.7)  # Legon
        assert (await _mark(db_session, first, booking)).no_show_count == 1

    async def test_a_driver_who_left_early_cannot_take_their_seat(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first = await _leaving_soon(db_session, make_user)
        booking = await book(db_session, (await make_user()).id, first, seat=0)
        await TripService(db_session).start_trip(first.trip_id, first.driver_user_id)
        with pytest.raises(ConflictError) as early:
            await _mark(db_session, first, booking)
        assert early.value.code == "NOT_DEPARTURE_TIME_YET"

    async def test_sent_again_after_they_were_moved(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first = await _leaving_soon(db_session, make_user)
        following = await another_trip(db_session, make_user, first, departure=_in(hours=2))
        booking = await book(db_session, (await make_user()).id, first, seat=0)
        await _start(db_session, first)
        assert (await _mark(db_session, first, booking)).trip_id == following.trip_id
        again = await _mark(db_session, first, booking)
        assert (again.trip_id, again.no_show_count) == (following.trip_id, 1)
        stranger = await book(db_session, (await make_user()).id, following, seat=1)
        with pytest.raises(NotFoundError):
            await _mark(db_session, first, stranger)

    async def test_one_who_asked_to_cancel_waits_for_the_team(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first = await _leaving_soon(db_session, make_user)
        await another_trip(db_session, make_user, first, departure=_in(hours=2))
        booking = await book(db_session, (await make_user()).id, first, seat=0)
        await _start(db_session, first)
        await BookingRepository(db_session).create_cancellation_request(
            booking_id=booking.id,
            requested_by=booking.passenger_id,
            reason="Ill",
            status=CancellationStatus.PENDING,
            refund_eligible=False,
        )
        after = await _mark(db_session, first, booking)
        assert after.trip_id == first.trip_id
        assert after.next_vehicle_since is not None

    async def test_only_the_trips_driver(self, db_session: AsyncSession, make_user) -> None:
        first = await _leaving_soon(db_session, make_user)
        other = await another_trip(db_session, make_user, first, departure=_in(hours=2))
        booking = await book(db_session, (await make_user()).id, first, seat=0)
        await _start(db_session, first)
        [rider] = await _riders(db_session, booking)
        with pytest.raises(ForbiddenError):
            await NoShowService(db_session).mark(
                first.trip_id, rider.id, actor_id=other.driver_user_id, as_admin=False
            )

    async def test_it_is_logged_and_a_second_tap_changes_nothing(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first = await _leaving_soon(db_session, make_user)
        booking = await book(db_session, (await make_user()).id, first, seat=0)
        await _start(db_session, first)
        await _mark(db_session, first, booking)
        again = await _mark(db_session, first, booking)
        assert again.no_show_count == 1
        logged = await db_session.scalars(
            select(DriverAction.id).where(
                DriverAction.booking_id == booking.id,
                DriverAction.kind == DriverActionKind.PASSENGER_NO_SHOW,
            )
        )
        assert len(logged.all()) == 1


class TestGroups:
    async def _group(self, session: AsyncSession, make_user, scenario: TripScenario) -> Booking:
        service = BookingService(session)
        booking = await service.create_booking(
            (await make_user()).id,
            BookingCreateRequest(
                trip_id=scenario.trip_id,
                passengers=[
                    PassengerInput(seat_id=scenario.seat_ids[i], full_name=f"Rider {i}")
                    for i in range(2)
                ],
            ),
            idempotency_key=None,
        )
        return await service.confirm_booking(booking.id)

    async def test_the_ones_aboard_ride_on(self, db_session: AsyncSession, make_user) -> None:
        first = await _leaving_soon(db_session, make_user)
        await another_trip(db_session, make_user, first, departure=_in(hours=2))
        booking = await self._group(db_session, make_user, first)
        await _start(db_session, first)

        kept = await _mark(db_session, first, booking, rider=1)
        assert (kept.trip_id, kept.no_show_count) == (first.trip_id, 0)
        aboard, missing = await _riders(db_session, booking)
        assert await _taken(db_session, first) == {aboard.seat_id}

        alighting = AlightingService(db_session)
        with pytest.raises(ConflictError) as gone:
            await alighting.mark_off(
                first.trip_id, missing.id, actor_id=first.driver_user_id, as_admin=False
            )
        assert gone.value.code == "PASSENGER_NO_SHOW"
        _, done = await alighting.mark_off(
            first.trip_id, aboard.id, actor_id=first.driver_user_id, as_admin=False
        )
        assert done.status == BookingStatus.COMPLETED
        assert missing.alighted_at is None

    async def test_all_of_them_missing_move_together(
        self, db_session: AsyncSession, make_user
    ) -> None:
        first = await _leaving_soon(db_session, make_user)
        second = await another_trip(db_session, make_user, first, departure=_in(hours=2))
        booking = await self._group(db_session, make_user, first)
        await _start(db_session, first)
        await _mark(db_session, first, booking, rider=0)
        moved = await _mark(db_session, first, booking, rider=1)
        assert moved.trip_id == second.trip_id
        assert len(await _taken(db_session, second)) == 2
        tickets = await db_session.scalars(select(Ticket).where(Ticket.booking_id == booking.id))
        assert {t.status for t in tickets} == {TicketStatus.ISSUED}


async def test_a_ticket_revoked_for_missing_it_does_not_board(
    db_session: AsyncSession, make_user
) -> None:
    first = await _leaving_soon(db_session, make_user)
    booking = await book(db_session, (await make_user()).id, first, seat=0)
    await _start(db_session, first)
    await _mark(db_session, first, booking)
    with pytest.raises(InvalidStateTransitionError):
        await TicketService(db_session).validate_reference(
            (await _ticket(db_session, booking)).ticket_reference,
            trip_id=first.trip_id,
            validated_by=first.driver_user_id,
        )

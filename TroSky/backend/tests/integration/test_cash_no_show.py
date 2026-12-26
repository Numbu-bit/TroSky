"""Cash bookings whose passengers weren't there when the vehicle came: the
driver neither collects nor owes anything for them. Two seats share the fare of
8.00, and the fee is 0.50 a seat, so together they cost 9.00."""

from __future__ import annotations

import uuid
from datetime import UTC, datetime, timedelta
from decimal import Decimal

import pytest
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.views import booking_response
from app.core.config import Settings, get_settings
from app.core.exceptions import ConflictError
from app.models.bookings import Booking, BookingStatus
from app.models.notifications import Notification
from app.models.payments import PaymentStatus
from app.providers.payments.base import PaymentChannel
from app.repositories.booking_repository import BookingRepository
from app.repositories.driver_repository import DriverRepository
from app.repositories.payment_repository import PaymentRepository
from app.schemas.booking import BookingCreateRequest, PassengerInput
from app.services.booking_service import BookingService
from app.services.cash_service import CashService
from app.services.held_earnings_service import HeldEarningsService
from app.services.no_show_service import NoShowService
from app.services.payment_service import PaymentService
from app.services.receipt_service import ReceiptService
from app.services.trip_service import TripService
from app.services.wallet_service import WalletService
from tests.integration.scenarios import TripScenario, another_trip, build_trip_scenario

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


async def _group(session: AsyncSession, make_user, *, seats: int):
    """A booking to be paid in cash, on a trip a minute past its departure."""
    scenario = await build_trip_scenario(
        session, make_user, departure=datetime.now(UTC) + timedelta(minutes=5)
    )
    booking = await BookingService(session).create_booking(
        (await make_user()).id,
        BookingCreateRequest(
            trip_id=scenario.trip_id,
            passengers=[
                PassengerInput(seat_id=seat, full_name="Ama Mensah")
                for seat in scenario.seat_ids[:seats]
            ],
        ),
        idempotency_key=None,
    )
    payment = await PaymentService(session).pay_for_booking(
        booking.passenger_id,
        booking.id,
        channel=PaymentChannel.CASH,
        payer_phone=None,
        idempotency_key=None,
    )
    trip = await TripService(session).start_trip(scenario.trip_id, scenario.driver_user_id)
    trip.scheduled_departure_at = datetime.now(UTC) - timedelta(minutes=1)
    await session.flush()
    return scenario, booking, payment


async def _miss(
    session: AsyncSession,
    scenario: TripScenario,
    booking: Booking,
    rider: int,
    settings: Settings | None = None,
) -> None:
    passenger = (await BookingRepository(session).list_passengers(booking.id))[rider]
    await NoShowService(session, settings=settings).mark(
        scenario.trip_id, passenger.id, actor_id=scenario.driver_user_id, as_admin=False
    )


async def _cash(
    session: AsyncSession, scenario: TripScenario, booking: Booking, *, received: bool
) -> None:
    await CashService(session).record(
        scenario.trip_id, booking.id, actor_id=scenario.driver_user_id, received=received
    )


async def _told(session: AsyncSession, booking: Booking, title: str) -> str:
    [body] = await session.scalars(
        select(Notification.body).where(
            Notification.user_id == booking.passenger_id, Notification.title == title
        )
    )
    return str(body)


async def test_only_those_who_came_pay(db_session: AsyncSession, make_user) -> None:
    scenario, booking, payment = await _group(db_session, make_user, seats=2)
    assert payment.amount == Decimal("9.00")
    await _miss(db_session, scenario, booking, 1)
    assert payment.amount == Decimal("4.50")
    assert "GHS 4.50" in await _told(db_session, booking, "Less cash to pay")
    [view] = await BookingService(db_session).describe([booking])
    assert booking_response(view).cash_amount == Decimal("4.50")
    [entry] = await TripService(db_session).get_manifest(scenario.trip_id, scenario.driver_user_id)
    assert entry.cash_amount == Decimal("4.50")

    await TripService(db_session).end_trip(scenario.trip_id, scenario.driver_user_id)
    assert booking.status == BookingStatus.COMPLETED
    # Their share of one seat (3.20), less the cash for it.
    balance = await WalletService(db_session).get_balance(scenario.driver_user_id)
    assert balance == Decimal("-1.30")

    details = await ReceiptService(db_session).details(
        booking.id, passenger_id=booking.passenger_id
    )
    assert details.paid_with == "Cash to the driver"
    assert (details.not_ridden, details.total) == (Decimal("4.50"), Decimal("4.50"))


async def test_a_group_who_paid_in_full_before_one_was_missed(
    db_session: AsyncSession, make_user
) -> None:
    scenario, booking, payment = await _group(db_session, make_user, seats=2)
    await _cash(db_session, scenario, booking, received=True)
    await _miss(db_session, scenario, booking, 1)
    assert payment.amount == Decimal("9.00")
    await TripService(db_session).end_trip(scenario.trip_id, scenario.driver_user_id)
    # As in the app: a missed seat isn't refunded, and the driver earns it.
    balance = await WalletService(db_session).get_balance(scenario.driver_user_id)
    assert balance == Decimal("6.40") - Decimal("9.00")


@pytest.mark.parametrize("said_not_paid", [False, True])
async def test_nobody_came_so_the_next_driver_collects(
    db_session: AsyncSession, make_user, said_not_paid: bool
) -> None:
    scenario, booking, payment = await _group(db_session, make_user, seats=2)
    following = await another_trip(
        db_session, make_user, scenario, departure=datetime.now(UTC) + timedelta(hours=2)
    )
    if said_not_paid:
        await _cash(db_session, scenario, booking, received=False)
    await _miss(db_session, scenario, booking, 0)
    await _miss(db_session, scenario, booking, 1)
    assert booking.trip_id == following.trip_id
    assert (payment.status, payment.amount) == (PaymentStatus.PENDING, Decimal("9.00"))
    told = await _told(db_session, booking, "You're on the next vehicle")
    assert "Pay its driver GHS 9.00 in cash." in told

    trips = TripService(db_session)
    await trips.end_trip(scenario.trip_id, scenario.driver_user_id)
    wallets = WalletService(db_session)
    assert await wallets.get_balance(scenario.driver_user_id) == 0
    await trips.start_trip(following.trip_id, following.driver_user_id)
    await trips.end_trip(following.trip_id, following.driver_user_id)
    assert await wallets.get_balance(following.driver_user_id) == Decimal("-2.60")
    assert await wallets.get_balance(scenario.driver_user_id) == 0


async def test_the_last_miss_leaves_nothing_due(db_session: AsyncSession, make_user) -> None:
    scenario, booking, payment = await _group(db_session, make_user, seats=1)
    none = get_settings().model_copy(update={"NO_SHOW_MAX_MOVES": 0, "NO_SHOW_CANCEL_MINUTES": 0})
    await _miss(db_session, scenario, booking, 0, none)
    assert await NoShowService(db_session).find_next_vehicle(booking.id) == "cancelled"
    assert booking.status == BookingStatus.CANCELLED
    assert payment.status == PaymentStatus.CANCELLED
    assert "There is nothing to pay." in await _told(
        db_session, booking, "Your booking was cancelled"
    )
    await TripService(db_session).end_trip(scenario.trip_id, scenario.driver_user_id)
    assert await WalletService(db_session).get_balance(scenario.driver_user_id) == 0


@pytest.mark.parametrize("seats", [1, 2])
async def test_somebody_who_paid_was_there(db_session: AsyncSession, make_user, seats: int) -> None:
    """Or a driver could move cash they hold to a friend's trip, which would
    be paid for it, and a group could ride on for the price of one."""
    scenario, booking, payment = await _group(db_session, make_user, seats=seats)
    if seats == 2:
        await _miss(db_session, scenario, booking, 1)
    await _cash(db_session, scenario, booking, received=True)
    with pytest.raises(ConflictError) as refused:
        await _miss(db_session, scenario, booking, 0)
    assert refused.value.code == "CASH_ALREADY_RECEIVED"
    assert booking.trip_id == scenario.trip_id
    # Said by mistake: put right, they can be marked, and all of it is due.
    await _cash(db_session, scenario, booking, received=False)
    await _miss(db_session, scenario, booking, 0)
    assert (payment.status, payment.amount) == (PaymentStatus.PENDING, booking.total_amount)


async def test_received_by_mistake_then_one_was_missed(db_session: AsyncSession, make_user) -> None:
    scenario, booking, payment = await _group(db_session, make_user, seats=2)
    await _cash(db_session, scenario, booking, received=True)
    await _miss(db_session, scenario, booking, 1)
    await _cash(db_session, scenario, booking, received=False)
    assert payment.amount == Decimal("4.50")
    await _cash(db_session, scenario, booking, received=True)
    await TripService(db_session).end_trip(scenario.trip_id, scenario.driver_user_id)
    balance = await WalletService(db_session).get_balance(scenario.driver_user_id)
    assert balance == Decimal("-1.30")


async def test_the_first_driver_cannot_answer_for_the_next(
    db_session: AsyncSession, make_user
) -> None:
    scenario, booking, payment = await _group(db_session, make_user, seats=1)
    await _miss(db_session, scenario, booking, 0)
    assert booking.next_vehicle_since is not None
    for received in (False, True):
        with pytest.raises(ConflictError) as refused:
            await _cash(db_session, scenario, booking, received=received)
        assert refused.value.code == "CASH_WITH_NEXT_DRIVER"
    assert payment.status == PaymentStatus.PENDING

    # Still the passenger's open cash trip once the vehicle they missed is
    # done, and nothing the driver of it has to answer for.
    await TripService(db_session).end_trip(scenario.trip_id, scenario.driver_user_id)
    payments = PaymentRepository(db_session)
    assert await payments.count_open_cash(booking.passenger_id, except_booking_id=uuid.uuid4()) == 1
    driver = await DriverRepository(db_session).get_by_user_id(scenario.driver_user_id)
    assert driver is not None
    assert await payments.open_cash_of_driver(driver) == (0, 0)


async def test_no_cash_for_a_driver_who_cannot_take_it(db_session: AsyncSession, make_user) -> None:
    scenario, booking, _ = await _group(db_session, make_user, seats=1)
    owing, next_one = [
        await another_trip(
            db_session, make_user, scenario, departure=datetime.now(UTC) + timedelta(hours=hours)
        )
        for hours in (1, 2)
    ]
    wallet = await WalletService(db_session).get_or_create_wallet(owing.driver_user_id)
    wallet.frozen_at = datetime.now(UTC)
    await db_session.flush()
    await _miss(db_session, scenario, booking, 0)
    assert booking.trip_id == next_one.trip_id
    [told] = await db_session.scalars(
        select(Notification.body).where(
            Notification.user_id == next_one.driver_user_id,
            Notification.title == "Passenger added to your trip",
        )
    )
    assert "Collect GHS 8.50 in cash." in told


async def test_a_driver_is_owed_for_those_who_came_only(
    db_session: AsyncSession, make_user
) -> None:
    scenario, booking, _ = await _group(db_session, make_user, seats=2)
    await _miss(db_session, scenario, booking, 1)
    driver = await DriverRepository(db_session).get_by_user_id(scenario.driver_user_id)
    assert driver is not None
    owed = await PaymentRepository(db_session).open_cash_of_driver(driver)
    assert owed == (Decimal("4.50"), Decimal("4.00"))
    now = datetime.now(UTC)
    trips, spent, _ = await BookingRepository(db_session).spending_between(
        booking.passenger_id, start=now - timedelta(days=1), end=now + timedelta(days=1)
    )
    assert (trips, spent) == (1, Decimal("4.50"))


async def test_pay_waits_when_another_driver_has_the_cash(
    db_session: AsyncSession, make_user
) -> None:
    scenario, booking, payment = await _group(db_session, make_user, seats=1)
    await _cash(db_session, scenario, booking, received=True)
    # As after a trip changes hands: the cash stays with who took it.
    first = await make_user()
    payment.collected_by = first.id
    await db_session.flush()
    await TripService(db_session).end_trip(scenario.trip_id, scenario.driver_user_id)
    wallets = WalletService(db_session)
    assert await wallets.get_balance(scenario.driver_user_id) == 0
    assert await wallets.get_balance(first.id) == Decimal("-8.50")
    [held], _ = await HeldEarningsService(db_session).list_all(
        driver_user_id=scenario.driver_user_id, limit=10, offset=0
    )
    assert (held.amount, held.cash_with_other_driver) == (Decimal("6.40"), True)


async def test_missed_cash_trips_turn_cash_off(db_session: AsyncSession, make_user) -> None:
    scenario, booking, _ = await _group(db_session, make_user, seats=1)
    following = await another_trip(
        db_session, make_user, scenario, departure=datetime.now(UTC) + timedelta(hours=2)
    )
    await _miss(db_session, scenario, booking, 0)
    since = datetime.now(UTC) - timedelta(days=1)
    payments = PaymentRepository(db_session)
    assert await payments.count_drivers_not_paid(booking.passenger_id, since=since) == 1
    trip = await TripService(db_session).start_trip(following.trip_id, following.driver_user_id)
    trip.scheduled_departure_at = datetime.now(UTC) - timedelta(minutes=1)
    await db_session.flush()
    await _cash(db_session, following, booking, received=False)
    assert await payments.count_drivers_not_paid(booking.passenger_id, since=since) == 1
    await _miss(db_session, following, booking, 0)
    assert await payments.count_drivers_not_paid(booking.passenger_id, since=since) == 1

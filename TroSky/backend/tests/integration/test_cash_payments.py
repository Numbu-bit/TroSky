"""Paying the driver in cash, the discount for paying any other way, and
TroSky's part of both -- against a real Postgres. The fare is 8.00, the fee
0.50 and the driver's share 80%, so TroSky's part of a ride is 2.10."""

from __future__ import annotations

import asyncio
import json
import uuid
from datetime import UTC, datetime, timedelta
from decimal import Decimal

import pytest
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings, get_settings
from app.core.database import get_session_factory
from app.core.exceptions import (
    ConflictError,
    ForbiddenError,
    InsufficientWalletBalanceError,
    InvalidWebhookSignatureError,
    ValidationAppError,
)
from app.models.bookings import Booking, BookingStatus, CancellationStatus
from app.models.drivers import Driver
from app.models.notifications import Notification
from app.models.payments import PaymentStatus, WalletReferenceType
from app.models.routes import Stop
from app.providers.payments.base import PaymentChannel, PaymentProviderStatus
from app.providers.payments.sandbox import SandboxPaymentProvider
from app.repositories.admin_directory_repository import AdminDirectoryRepository
from app.repositories.admin_finance_repository import AdminFinanceRepository
from app.repositories.booking_repository import BookingRepository
from app.repositories.payment_repository import PaymentRepository
from app.schemas.booking import BookingCreateRequest, PassengerInput
from app.services.account_closure import AccountClosure
from app.services.alighting_service import AlightingService
from app.services.booking_service import BookingService
from app.services.cash_service import CashService
from app.services.driver_account_closure import DriverAccountClosure
from app.services.held_earnings_service import HeldEarningsService
from app.services.payment_service import PaymentService
from app.services.refund_service import RefundService
from app.services.system_settings_service import SystemSettingsService
from app.services.trip_service import TripService
from app.services.wallet_service import WalletService
from app.services.withdrawal_service import WithdrawalService
from app.utilities.geo import wkb_to_latlng
from tests.integration.scenarios import TripScenario, build_trip_scenario, scan_tickets

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]

CASH = PaymentChannel.CASH


def settings(**changes: object) -> Settings:
    return get_settings().model_copy(update={"DIGITAL_DISCOUNT_PERCENT": Decimal("5"), **changes})


async def trip(session: AsyncSession, make_user) -> TripScenario:
    return await build_trip_scenario(
        session, make_user, departure=datetime.now(UTC) + timedelta(hours=1)
    )


async def book(
    session: AsyncSession, scenario: TripScenario, passenger_id: uuid.UUID, *seats: int
) -> Booking:
    return await BookingService(session, settings=settings()).create_booking(
        passenger_id,
        BookingCreateRequest(
            trip_id=scenario.trip_id,
            passengers=[
                PassengerInput(seat_id=scenario.seat_ids[seat], full_name="Ama Mensah")
                for seat in seats or (0,)
            ],
        ),
        idempotency_key=None,
    )


async def pay(
    session: AsyncSession,
    booking: Booking,
    channel: PaymentChannel = CASH,
    *,
    key: uuid.UUID | None = None,
    using: Settings | None = None,
):
    return await PaymentService(session, using or settings()).pay_for_booking(
        booking.passenger_id,
        booking.id,
        channel=channel,
        payer_phone="0244000001" if channel == PaymentChannel.MTN_MOMO else None,
        idempotency_key=key,
    )


async def cash_ride(session: AsyncSession, make_user):
    scenario = await trip(session, make_user)
    booking = await book(session, scenario, (await make_user()).id)
    return scenario, booking, await pay(session, booking)


class TestChoosingCash:
    async def test_confirms_the_booking_with_the_money_still_due(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario, booking, payment = await cash_ride(db_session, make_user)
        assert booking.status == BookingStatus.CONFIRMED
        assert payment.status == PaymentStatus.PENDING
        assert payment.amount == booking.total_amount == booking.fare_amount + booking.platform_fee
        assert booking.discount_amount == 0
        [entry] = await TripService(db_session).get_manifest(
            scenario.trip_id, scenario.driver_user_id
        )
        assert (entry.booking_id, entry.cash_amount, entry.cash_status) == (
            booking.id,
            payment.amount,
            "due",
        )

    async def test_sent_again_returns_the_same_payment(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario = await trip(db_session, make_user)
        booking = await book(db_session, scenario, (await make_user()).id)
        key = uuid.uuid4()
        first = await pay(db_session, booking, key=key)
        assert (await pay(db_session, booking, key=key)).id == first.id

    async def test_one_unpaid_cash_booking_at_a_time(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario, booking, _ = await cash_ride(db_session, make_user)
        second = await book(db_session, scenario, booking.passenger_id, 1)
        with pytest.raises(ConflictError) as refused:
            await pay(db_session, second)
        assert refused.value.code == "CASH_ALREADY_OPEN"
        await BookingService(db_session).cancel_booking(
            booking.id, requesting_user_id=booking.passenger_id, reason=None
        )
        assert (await pay(db_session, second)).status == PaymentStatus.PENDING

    @pytest.mark.parametrize(
        ("changes", "code"),
        [
            ({"CASH_PAYMENTS_ENABLED": False}, "CASH_OFF"),
            ({"CASH_MAX_SEATS": 1}, "CASH_TOO_MANY_SEATS"),
        ],
    )
    async def test_refused(
        self, db_session: AsyncSession, make_user, changes: dict[str, object], code: str
    ) -> None:
        scenario = await trip(db_session, make_user)
        booking = await book(db_session, scenario, (await make_user()).id, 0, 1)
        using = settings(**changes)
        options = await PaymentService(db_session, using).options(booking.passenger_id, booking.id)
        assert options.cash_refusal is not None
        assert options.cash_refusal.code == code
        with pytest.raises(ConflictError) as refused:
            await pay(db_session, booking, using=using)
        assert refused.value.code == code
        assert booking.status == BookingStatus.PENDING

    async def test_no_cash_topups_or_callbacks(self, db_session: AsyncSession, make_user) -> None:
        _, _, payment = await cash_ride(db_session, make_user)
        service = PaymentService(db_session, settings())
        with pytest.raises(ConflictError):
            await service.initiate_wallet_topup(
                payment.user_id,
                amount=Decimal("10"),
                channel=CASH,
                payer_phone=None,
                idempotency_key=None,
            )
        body = json.dumps(
            SandboxPaymentProvider.simulate_webhook_payload(
                payment.internal_reference, PaymentProviderStatus.SUCCESSFUL
            )
        ).encode()
        with pytest.raises(InvalidWebhookSignatureError):
            await service.process_webhook(CASH, {}, body)
        # Nor through another channel, or by the sweep or a sync.
        assert not await service.process_webhook(PaymentChannel.MTN_MOMO, {}, body)
        await service.reconcile_pending_payments(older_than_seconds=-60)
        await service.sync_payment_status(payment.id)
        assert payment.status == PaymentStatus.PENDING


class TestTheDriverAnswers:
    async def test_received_then_settled_once(self, db_session: AsyncSession, make_user) -> None:
        scenario, booking, payment = await cash_ride(db_session, make_user)
        driver = scenario.driver_user_id
        cash = CashService(db_session, settings())
        with pytest.raises(ConflictError) as early:
            await cash.record(scenario.trip_id, booking.id, actor_id=driver, received=True)
        assert early.value.code == "TRIP_NOT_BOARDING"

        trips = TripService(db_session, settings())
        await trips.start_trip(scenario.trip_id, driver)
        for _ in range(2):
            await cash.record(scenario.trip_id, booking.id, actor_id=driver, received=True)
        assert payment.status == PaymentStatus.SUCCESSFUL
        assert payment.collected_by == driver
        # Nothing moves until the ride is over.
        wallets = WalletService(db_session)
        assert await wallets.get_balance(driver) == 0

        await trips.end_trip(scenario.trip_id, driver)
        share = booking.fare_amount * Decimal("0.8")
        owed = booking.total_amount - share
        assert await wallets.get_balance(driver) == -owed
        entries, _ = await wallets.list_transactions(driver, limit=10, offset=0)
        assert {e.reference_type for e in entries} == {
            WalletReferenceType.TRIP_EARNING,
            WalletReferenceType.CASH_COLLECTED,
        }
        # What they earned is the same as on any other ride.
        today = datetime.now(UTC).date()
        summary = await wallets.earnings_summary(driver, period="day", start=today, end=today)
        assert summary.total == share
        with pytest.raises(ConflictError) as late:
            await cash.record(scenario.trip_id, booking.id, actor_id=driver, received=False)
        assert late.value.code == "CASH_ALREADY_SETTLED"

    async def test_ending_the_trip_counts_as_received(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario, booking, payment = await cash_ride(db_session, make_user)
        trips = TripService(db_session, settings())
        await trips.start_trip(scenario.trip_id, scenario.driver_user_id)
        await trips.end_trip(scenario.trip_id, scenario.driver_user_id)
        assert booking.status == BookingStatus.COMPLETED
        assert payment.status == PaymentStatus.SUCCESSFUL
        receipts = await trips.get_receipts(scenario.trip_id, scenario.driver_user_id)
        assert [t.channel for t in receipts.by_channel] == [CASH]

    async def test_not_received_earns_and_owes_nothing(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario, booking, payment = await cash_ride(db_session, make_user)
        driver = scenario.driver_user_id
        trips = TripService(db_session, settings())
        await trips.start_trip(scenario.trip_id, driver)
        cash = CashService(db_session, settings())
        # Tapped the wrong one first.
        await cash.record(scenario.trip_id, booking.id, actor_id=driver, received=True)
        await cash.record(scenario.trip_id, booking.id, actor_id=driver, received=False)
        await trips.end_trip(scenario.trip_id, driver)
        assert payment.status == PaymentStatus.FAILED
        assert payment.collected_by is None
        assert await WalletService(db_session).get_balance(driver) == 0
        # The ride happened, but it brought nothing in.
        row = await trips.get_trip(scenario.trip_id)
        row.scheduled_departure_at = datetime.now(UTC)
        await db_session.flush()
        _, completed, revenue = await AdminDirectoryRepository(db_session).vehicle_activity(
            scenario.vehicle_id, since=datetime.now(UTC) - timedelta(days=1)
        )
        assert (completed, revenue) == (1, 0)
        month = await BookingService(db_session).monthly_summary(
            booking.passenger_id, datetime.now(UTC).date()
        )
        assert month.total_spent == 0
        # Once more and the passenger can't choose cash.
        later = await book(db_session, await trip(db_session, make_user), booking.passenger_id)
        assert await cash.refusal(later) is None
        strict = CashService(db_session, settings(CASH_UNPAID_LIMIT=1))
        refusal = await strict.refusal(later)
        assert refusal is not None
        assert refusal.code == "CASH_UNPAID_BEFORE"

    @pytest.mark.parametrize("arrival", [False, True])
    async def test_can_be_answered_after_getting_off(
        self, db_session: AsyncSession, make_user, arrival: bool
    ) -> None:
        scenario, booking, payment = await cash_ride(db_session, make_user)
        booking.destination_stop_id = scenario.stop_ids[-1]
        driver = scenario.driver_user_id
        trips = TripService(db_session, settings())
        await trips.start_trip(scenario.trip_id, driver)
        await scan_tickets(db_session, booking.id, by=driver)
        alighting = AlightingService(db_session, settings=settings())
        if arrival:
            stop = await db_session.get(Stop, scenario.stop_ids[-1])
            assert stop is not None
            await alighting.on_vehicle_moved(scenario.trip_id, *wkb_to_latlng(stop.location))
        else:
            [passenger] = await BookingRepository(db_session).list_passengers(booking.id)
            await alighting.mark_off(
                scenario.trip_id, passenger.id, actor_id=driver, as_admin=False
            )
        assert booking.status == BookingStatus.COMPLETED
        assert payment.status == PaymentStatus.PENDING
        wallets = WalletService(db_session)
        assert await wallets.get_balance(driver) == 0
        # Still open, so no second trip on credit.
        assert (
            await PaymentRepository(db_session).count_open_cash(
                booking.passenger_id, except_booking_id=uuid.uuid4()
            )
            == 1
        )
        await CashService(db_session, settings()).record(
            scenario.trip_id, booking.id, actor_id=driver, received=False
        )
        await trips.end_trip(scenario.trip_id, driver)
        assert payment.status == PaymentStatus.FAILED
        assert await wallets.get_balance(driver) == 0

    async def test_no_declining_a_trip_with_cash_unanswered(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario, booking, payment = await cash_ride(db_session, make_user)
        driver = scenario.driver_user_id
        trips = TripService(db_session, settings())
        await scan_tickets(db_session, booking.id, by=driver)
        await trips.begin_boarding(scenario.trip_id, reason="First ticket scanned")

        async def decline() -> None:
            await trips.respond(
                scenario.trip_id, actor_id=driver, accept=False, reason="Ill", as_admin=False
            )

        with pytest.raises(ConflictError) as refused:
            await decline()
        assert refused.value.code == "CASH_NOT_ANSWERED"
        await CashService(db_session, settings()).record(
            scenario.trip_id, booking.id, actor_id=driver, received=True
        )
        await decline()

        # What they hold still counts, now in full, and not against whoever
        # drives next.
        other = await trip(db_session, make_user)
        await trips.assign_driver(scenario.trip_id, other.driver_id, assigned_by=None)
        payments = PaymentRepository(db_session)
        first, second = [
            await db_session.get_one(Driver, one.driver_id) for one in (scenario, other)
        ]
        assert await payments.open_cash_of_driver(first) == (payment.amount, 0)
        assert await payments.open_cash_of_driver(second) == (0, 0)

    async def test_an_answer_waits_for_the_same_passenger_boarding(
        self, committed_make_user
    ) -> None:
        """Two sessions: a scan holds the booking and then writes to the
        trip's log, while the driver's answer comes in."""
        factory = get_session_factory()
        async with factory() as session, session.begin():
            scenario, booking, _ = await cash_ride(session, committed_make_user)
            booking_id, driver = booking.id, scenario.driver_user_id
            await TripService(session).begin_boarding(scenario.trip_id, reason="Test")

        async def answer() -> None:
            async with factory() as session, session.begin():
                await CashService(session, settings()).record(
                    scenario.trip_id, booking_id, actor_id=driver, received=True
                )

        async with factory() as session, session.begin():
            await BookingRepository(session).get_for_update(booking_id)
            answering = asyncio.create_task(answer())
            await asyncio.sleep(0.5)  # it has the trip, and waits for the booking
            assert not answering.done()
            await TripService(session).record_ticket_scan(
                scenario.trip_id,
                driver_id=scenario.driver_id,
                actor_id=driver,
                booking_id=booking_id,
                ticket_reference="TKT-1",
                via="driver_code",
            )
        await answering
        async with factory() as session:
            payment = await PaymentRepository(session).cash_for_booking(booking_id)
            assert payment is not None
            assert payment.status == PaymentStatus.SUCCESSFUL

    async def test_told_what_was_counted_when_the_trip_ends_by_itself(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario, _, payment = await cash_ride(db_session, make_user)
        driver = scenario.driver_user_id
        trips = TripService(db_session, settings())
        await trips.start_trip(scenario.trip_id, driver)
        assert await trips.auto_complete(scenario.trip_id, reason="Arrived") is not None
        assert payment.status == PaymentStatus.SUCCESSFUL
        told = await db_session.scalars(
            select(Notification.body).where(
                Notification.user_id == driver, Notification.title == "Cash counted as received"
            )
        )
        [body] = told.all()
        assert "GHS 8.50" in body

    async def test_settled_when_the_trip_is_cancelled_after_they_got_off(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario, booking, payment = await cash_ride(db_session, make_user)
        driver = scenario.driver_user_id
        trips = TripService(db_session, settings())
        await trips.start_trip(scenario.trip_id, driver)
        [passenger] = await BookingRepository(db_session).list_passengers(booking.id)
        await AlightingService(db_session, settings=settings()).mark_off(
            scenario.trip_id, passenger.id, actor_id=driver, as_admin=False
        )
        await trips.cancel_trip(scenario.trip_id, cancelled_by=None, reason="Breakdown")
        assert payment.status == PaymentStatus.SUCCESSFUL
        assert await WalletService(db_session).get_balance(driver) == Decimal("-2.10")

    async def test_a_new_driver_cannot_wipe_out_what_the_first_took(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario, booking, payment = await cash_ride(db_session, make_user)
        first = scenario.driver_user_id
        payment.collected_by = first
        payment.status = PaymentStatus.SUCCESSFUL
        await db_session.flush()
        other = await trip(db_session, make_user)
        trips = TripService(db_session, settings())
        await trips.assign_driver(scenario.trip_id, other.driver_id, assigned_by=None)
        with pytest.raises(ConflictError) as leaving:
            await DriverAccountClosure(db_session).close(first)
        assert leaving.value.code == "DRIVER_ON_TRIP"
        await trips.start_trip(scenario.trip_id, other.driver_user_id)
        with pytest.raises(ConflictError) as refused:
            await CashService(db_session, settings()).record(
                scenario.trip_id, booking.id, actor_id=other.driver_user_id, received=False
            )
        assert refused.value.code == "CASH_WITH_ANOTHER_DRIVER"
        await trips.end_trip(scenario.trip_id, other.driver_user_id)
        wallets = WalletService(db_session)
        assert await wallets.get_balance(first) == -payment.amount
        # Their pay waits for the team, as the first driver has the money.
        assert await wallets.get_balance(other.driver_user_id) == 0
        held = await HeldEarningsService(db_session).held_total(other.driver_user_id)
        assert held == Decimal("6.40")

    async def test_one_driver_alone_cannot_take_cash_away_from_a_passenger(
        self, db_session: AsyncSession, make_user
    ) -> None:
        passenger = (await make_user()).id
        two_open = settings(CASH_MAX_OPEN_BOOKINGS=2)
        for seats, drivers in (((0, 1), 1), ((0,), 2)):
            scenario = await trip(db_session, make_user)
            bookings = [await book(db_session, scenario, passenger, seat) for seat in seats]
            for booking in bookings:
                await pay(db_session, booking, using=two_open)
            await TripService(db_session).start_trip(scenario.trip_id, scenario.driver_user_id)
            for booking in bookings:
                await CashService(db_session, settings()).record(
                    scenario.trip_id, booking.id, actor_id=scenario.driver_user_id, received=False
                )
            reports = await PaymentRepository(db_session).count_drivers_not_paid(
                passenger, since=datetime.now(UTC) - timedelta(days=1)
            )
            assert reports == drivers

    async def test_only_this_trips_driver(self, db_session: AsyncSession, make_user) -> None:
        scenario, booking, _ = await cash_ride(db_session, make_user)
        other = await trip(db_session, make_user)
        await TripService(db_session).start_trip(scenario.trip_id, scenario.driver_user_id)
        cash = CashService(db_session, settings())
        for actor in (other.driver_user_id, booking.passenger_id):
            with pytest.raises(ForbiddenError):
                await cash.record(scenario.trip_id, booking.id, actor_id=actor, received=True)

    async def test_not_for_a_booking_paid_another_way(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario = await trip(db_session, make_user)
        booking = await book(db_session, scenario, (await make_user()).id)
        await BookingService(db_session).confirm_booking(booking.id)
        await TripService(db_session).start_trip(scenario.trip_id, scenario.driver_user_id)
        with pytest.raises(ConflictError) as refused:
            await CashService(db_session).record(
                scenario.trip_id, booking.id, actor_id=scenario.driver_user_id, received=True
            )
        assert refused.value.code == "NOT_A_CASH_BOOKING"


class TestOwingTroSky:
    async def _owing(self, session: AsyncSession, make_user) -> TripScenario:
        scenario, _, _ = await cash_ride(session, make_user)
        trips = TripService(session, settings())
        await trips.start_trip(scenario.trip_id, scenario.driver_user_id)
        await trips.end_trip(scenario.trip_id, scenario.driver_user_id)
        return scenario

    async def test_blocks_cash_payouts_and_closing_the_account(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario = await self._owing(db_session, make_user)
        driver = scenario.driver_user_id
        wallets = WalletService(db_session)
        owed = -await wallets.get_balance(driver)
        assert owed > 0
        assert await AdminFinanceRepository(db_session).owed_by_drivers() >= owed

        with pytest.raises(ConflictError):
            await WithdrawalService(db_session).request_withdrawal(
                driver,
                amount=Decimal("10"),
                channel=PaymentChannel.MTN_MOMO,
                destination_phone_number="0244000001",
            )
        with pytest.raises(InsufficientWalletBalanceError):
            await wallets.debit(
                driver,
                amount=Decimal("1"),
                reference_type=WalletReferenceType.BOOKING_PAYMENT,
                reference_id=None,
                description="A ride",
            )
        for closing in (
            DriverAccountClosure(db_session).close(driver),
            AccountClosure(db_session).refuse_if_money_is_waiting(driver),
        ):
            with pytest.raises(ConflictError) as refused:
                await closing
            assert refused.value.code == "ACCOUNT_OWES_MONEY"

    async def test_over_the_limit_stops_cash_until_paid(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario = await trip(db_session, make_user)
        booking = await book(db_session, scenario, (await make_user()).id)
        wallets = WalletService(db_session)
        await wallets.debit(
            scenario.driver_user_id,
            amount=Decimal("50"),
            reference_type=WalletReferenceType.CASH_COLLECTED,
            reference_id=None,
            description="Cash",
            allow_overdraft=True,
        )
        cash = CashService(db_session, settings())
        refusal = await cash.refusal(booking)
        assert refusal is not None
        assert refusal.code == "CASH_NOT_TAKEN_BY_DRIVER"
        await wallets.credit(
            scenario.driver_user_id,
            amount=Decimal("1"),
            reference_type=WalletReferenceType.WALLET_TOPUP,
            reference_id=None,
            description="Top-up",
        )
        assert await cash.refusal(booking) is None
        wallet = await wallets.get_or_create_wallet(scenario.driver_user_id)
        wallet.frozen_at = datetime.now(UTC)
        frozen = await cash.refusal(booking)
        assert frozen is not None
        assert frozen.code == "CASH_NOT_TAKEN_BY_DRIVER"

    async def test_cash_on_unfinished_trips_counts_towards_the_drivers_limit(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario = await trip(db_session, make_user)
        first, second = [
            await book(db_session, scenario, (await make_user()).id, seat) for seat in (0, 1)
        ]
        low = CashService(db_session, settings(CASH_DRIVER_DEBT_LIMIT_GHS=Decimal("2.10")))
        assert await low.refusal(second) is None
        await pay(db_session, first)
        refusal = await low.refusal(second)
        assert refusal is not None
        assert refusal.code == "CASH_NOT_TAKEN_BY_DRIVER"

    async def test_one_open_booking_also_once_the_driver_has_the_cash(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario, booking, _ = await cash_ride(db_session, make_user)
        other = await book(db_session, await trip(db_session, make_user), booking.passenger_id)
        cash = CashService(db_session, settings())
        trips = TripService(db_session, settings())
        await trips.start_trip(scenario.trip_id, scenario.driver_user_id)
        await cash.record(
            scenario.trip_id, booking.id, actor_id=scenario.driver_user_id, received=True
        )
        refusal = await cash.refusal(other)
        assert refusal is not None
        assert refusal.code == "CASH_ALREADY_OPEN"
        await trips.end_trip(scenario.trip_id, scenario.driver_user_id)
        assert await cash.refusal(other) is None

    async def test_not_once_the_trip_is_over(self, db_session: AsyncSession, make_user) -> None:
        scenario = await trip(db_session, make_user)
        booking = await book(db_session, scenario, (await make_user()).id)
        trips = TripService(db_session, settings())
        await trips.start_trip(scenario.trip_id, scenario.driver_user_id)
        assert await CashService(db_session, settings()).refusal(booking) is None
        await trips.end_trip(scenario.trip_id, scenario.driver_user_id)
        over = await CashService(db_session, settings()).refusal(booking)
        assert over is not None
        assert over.code == "CASH_TRIP_OVER"


class TestCancelling:
    async def test_nothing_to_refund_when_not_handed_over(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario, booking, payment = await cash_ride(db_session, make_user)
        [cancelled] = await BookingService(db_session).cancel_all_for_trip(
            scenario.trip_id, cancelled_by=None, reason=None
        )
        assert cancelled.id == booking.id
        assert cancelled.status == BookingStatus.CANCELLED
        assert payment.status == PaymentStatus.CANCELLED

    async def test_refund_goes_to_the_wallet_from_the_driver_holding_it(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario, booking, payment = await cash_ride(db_session, make_user)
        driver = scenario.driver_user_id
        await TripService(db_session).start_trip(scenario.trip_id, driver)
        await CashService(db_session).record(
            scenario.trip_id, booking.id, actor_id=driver, received=True
        )
        cancelled = await BookingService(db_session).cancel_all_for_trip(
            scenario.trip_id, cancelled_by=None, reason=None
        )
        assert booking.status == BookingStatus.REFUND_PENDING
        [refund] = await PaymentService(db_session).queue_refunds(cancelled, requested_by=None)
        await RefundService(db_session).approve_and_process(
            refund.id, reviewer_id=(await make_user()).id, notes=None
        )
        wallets = WalletService(db_session)
        assert await wallets.get_balance(booking.passenger_id) == payment.amount
        assert await wallets.get_balance(driver) == -payment.amount

    async def test_the_driver_owes_it_all_even_when_no_refund_is_paid(
        self, db_session: AsyncSession, make_user
    ) -> None:
        """Rejected, or never asked for: they still hold the money."""
        scenario, booking, payment = await cash_ride(db_session, make_user)
        driver = scenario.driver_user_id
        await TripService(db_session).start_trip(scenario.trip_id, driver)
        await CashService(db_session).record(
            scenario.trip_id, booking.id, actor_id=driver, received=True
        )
        service = BookingService(db_session)
        await service.cancel_booking(
            booking.id,
            requesting_user_id=booking.passenger_id,
            is_privileged=False,
            reason=None,
        )
        [request], _ = await service.list_cancellation_requests(
            status=CancellationStatus.PENDING, limit=10, offset=0
        )
        await service.review_cancellation_request(
            request.id,
            reviewer_id=(await make_user()).id,
            approve=True,
            refund_eligible=False,
            notes=None,
        )
        assert booking.status == BookingStatus.CANCELLED
        wallets = WalletService(db_session)
        assert await wallets.get_balance(driver) == -payment.amount
        await TripService(db_session, settings()).end_trip(scenario.trip_id, driver)
        assert await wallets.get_balance(driver) == -payment.amount

    async def test_cash_only_presumed_received_is_not_refunded(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario, booking, payment = await cash_ride(db_session, make_user)
        trips = TripService(db_session, settings())
        await trips.start_trip(scenario.trip_id, scenario.driver_user_id)
        service = BookingService(db_session)
        await service.cancel_booking(
            booking.id,
            requesting_user_id=booking.passenger_id,
            is_privileged=False,
            reason=None,
        )
        await trips.end_trip(scenario.trip_id, scenario.driver_user_id)
        assert payment.status == PaymentStatus.SUCCESSFUL
        [request], _ = await service.list_cancellation_requests(
            status=CancellationStatus.PENDING, limit=10, offset=0
        )
        decided, _ = await service.review_cancellation_request(
            request.id,
            reviewer_id=(await make_user()).id,
            approve=True,
            refund_eligible=True,
            notes=None,
        )
        assert decided.refund_eligible is False
        assert booking.status == BookingStatus.CANCELLED


class TestDigitalDiscount:
    async def _with_money(self, session: AsyncSession, make_user) -> tuple[TripScenario, Booking]:
        scenario = await trip(session, make_user)
        booking = await book(session, scenario, (await make_user()).id)
        await WalletService(session).credit(
            booking.passenger_id,
            amount=Decimal("100"),
            reference_type=WalletReferenceType.WALLET_TOPUP,
            reference_id=None,
            description="Top-up",
        )
        return scenario, booking

    async def test_trosky_bears_it_not_the_driver(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario, booking = await self._with_money(db_session, make_user)
        full = booking.fare_amount + booking.platform_fee
        discount = (booking.fare_amount * Decimal("0.05")).quantize(Decimal("0.01"))
        assert discount > 0
        assert booking.total_amount == full
        payment = await pay(db_session, booking, PaymentChannel.WALLET)
        assert payment.amount == booking.total_amount == full - discount
        assert booking.discount_amount == discount
        wallets = WalletService(db_session)
        assert await wallets.get_balance(booking.passenger_id) == 100 - payment.amount
        await scan_tickets(db_session, booking.id, by=scenario.driver_user_id)
        trips = TripService(db_session, settings())
        await trips.start_trip(scenario.trip_id, scenario.driver_user_id)
        await trips.end_trip(scenario.trip_id, scenario.driver_user_id)
        assert await wallets.get_balance(scenario.driver_user_id) == (
            booking.fare_amount * Decimal("0.8")
        )

    async def test_price_shown_is_kept_when_the_setting_changes(
        self, db_session: AsyncSession, make_user
    ) -> None:
        _, booking = await self._with_money(db_session, make_user)
        shown = booking.fare_amount + booking.platform_fee - booking.digital_discount
        payment = await pay(
            db_session,
            booking,
            PaymentChannel.WALLET,
            using=settings(DIGITAL_DISCOUNT_PERCENT=Decimal("0")),
        )
        assert payment.amount == shown

    async def test_lost_when_momo_fails_and_cash_is_chosen(
        self, db_session: AsyncSession, make_user
    ) -> None:
        _, booking = await self._with_money(db_session, make_user)
        momo = await pay(db_session, booking, PaymentChannel.MTN_MOMO)
        body = SandboxPaymentProvider.simulate_webhook_payload(
            momo.internal_reference, PaymentProviderStatus.FAILED
        )
        await PaymentService(db_session, settings()).process_webhook(
            PaymentChannel.MTN_MOMO, {}, json.dumps(body).encode()
        )
        assert booking.status == BookingStatus.PENDING
        assert booking.discount_amount == 0
        cash = await pay(db_session, booking)
        assert cash.amount == booking.fare_amount + booking.platform_fee
        latest = await PaymentRepository(db_session).latest_for_bookings([booking.id])
        assert latest[booking.id].id == cash.id

    async def test_share_and_discount_together_cannot_exceed_the_fare(
        self, db_session: AsyncSession
    ) -> None:
        service = SystemSettingsService(db_session)
        await service.check_settings({"digital_discount_percent": "20"})
        with pytest.raises(ValidationAppError):
            await service.check_settings({"digital_discount_percent": "20.01"})
        with pytest.raises(ValidationAppError):
            await service.check_settings(
                {"digital_discount_percent": "5", "driver_earnings_share_percent": "96"}
            )

    async def test_the_platform_fee_fits_in_troskys_share(self, db_session: AsyncSession) -> None:
        service = SystemSettingsService(db_session)
        await service.check_settings(
            {"platform_fee_percent": "25", "driver_earnings_share_percent": "75"}
        )
        with pytest.raises(ValidationAppError) as refused:
            await service.check_settings(
                {"platform_fee_percent": "25.01", "driver_earnings_share_percent": "75"}
            )
        assert "platform fee" in str(refused.value)


async def test_cash_is_never_held_for_want_of_a_scan(db_session: AsyncSession, make_user) -> None:
    """The driver already has the notes, so TroSky's part is taken at once."""
    scenario, booking, _ = await cash_ride(db_session, make_user)
    driver = scenario.driver_user_id
    trips = TripService(db_session)
    await trips.respond(scenario.trip_id, actor_id=driver, accept=True, reason=None, as_admin=False)
    await trips.start_trip(scenario.trip_id, driver)
    await trips.end_trip(scenario.trip_id, driver)
    assert await HeldEarningsService(db_session).held_total(driver) == 0
    assert await WalletService(db_session).get_balance(driver) == Decimal("-2.10")
    assert booking.status == BookingStatus.COMPLETED

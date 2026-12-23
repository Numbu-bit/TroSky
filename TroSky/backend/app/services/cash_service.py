"""Paying the driver in cash.

A passenger who chooses cash has their booking confirmed at once, with a
``cash`` payment left ``pending``: a confirmed booking is not always a paid
one. The money is received when the driver says so (``record``) or, if they
said nothing, when the trip is over (``settle_trip``): ending a trip counts
as having been paid. A driver who was not paid says so before then, also after
the passenger has got off.

The driver keeps the notes, TroSky's part included, so the driver's wallet
is credited their share of the fare as for any ride and debited the cash
they hold: what is left is TroSky's part, taken from their balance. That may
put the balance below zero, and later earnings or a top-up pay it back. A
driver who owes ``CASH_DRIVER_DEBT_LIMIT_GHS`` gets no more cash passengers
until they do. Cash handed over for a booking that is then cancelled is
TroSky's to refund, so all of it comes out of that balance (``cancel``).

Someone who missed the vehicle (``NoShowService``) pays the driver of the next
one. Cash a driver has said they were handed means somebody was there, so the
last of that booking can't be marked as not there.

Cash pays no discount: ``DIGITAL_DISCOUNT_PERCENT`` is for MoMo, card and
the wallet, which TroSky can track.
"""

from __future__ import annotations

import uuid
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from decimal import Decimal

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings, from_minor_units, get_settings
from app.core.exceptions import ConflictError, ForbiddenError, NotFoundError
from app.core.logging import get_logger
from app.models.bookings import Booking, BookingStatus
from app.models.driver_actions import ActedAs, DriverActionKind
from app.models.notifications import NotificationTopic
from app.models.payments import Payment, PaymentStatus, WalletReferenceType
from app.models.trips import TripStatus
from app.repositories.booking_repository import BookingRepository
from app.repositories.driver_action_repository import DriverActionRepository
from app.repositories.driver_repository import DriverRepository
from app.repositories.payment_repository import CASH_NOT_RECEIVED, PaymentRepository
from app.repositories.trip_repository import TripRepository
from app.repositories.wallet_repository import WalletRepository
from app.services.driver_share import driver_share
from app.services.held_earnings_service import HeldEarningsService
from app.services.notification_service import NotificationService
from app.services.wallet_service import WalletService

logger = get_logger(__name__)

_COLLECTING = (TripStatus.BOARDING, TripStatus.IN_PROGRESS, TripStatus.PAUSED)
_OVER = (TripStatus.COMPLETED, TripStatus.CANCELLED)


@dataclass(frozen=True, slots=True)
class CashRefusal:
    """Why this booking can't be paid in cash, for the app to show."""

    code: str
    message: str


class CashService:
    def __init__(self, session: AsyncSession, settings: Settings | None = None) -> None:
        self._session = session
        self._settings = settings or get_settings()
        self._payments = PaymentRepository(session)
        self._bookings = BookingRepository(session)
        self._trips = TripRepository(session)
        self._drivers = DriverRepository(session)
        self._actions = DriverActionRepository(session)
        self._wallets = WalletService(session)
        self._wallet_rows = WalletRepository(session)
        self._held = HeldEarningsService(session, self._settings)
        self._notifications = NotificationService(session, self._settings)

    # ------------------------------------------------------------------
    # Choosing cash
    # ------------------------------------------------------------------
    async def refusal(self, booking: Booking) -> CashRefusal | None:
        """None when the booking may be paid in cash."""
        settings = self._settings
        if not settings.CASH_PAYMENTS_ENABLED:
            return CashRefusal("CASH_OFF", "Cash isn't available right now.")
        if booking.passenger_count > settings.CASH_MAX_SEATS:
            return CashRefusal(
                "CASH_TOO_MANY_SEATS",
                f"Cash is for up to {settings.CASH_MAX_SEATS} seats at a time.",
            )
        trip = await self._trips.get_by_id(booking.trip_id)
        if trip is None or trip.status in _OVER:
            return CashRefusal("CASH_TRIP_OVER", "This trip is over, so it can't be paid in cash.")
        open_elsewhere = await self._payments.count_open_cash(
            booking.passenger_id, except_booking_id=booking.id
        )
        if open_elsewhere >= settings.CASH_MAX_OPEN_BOOKINGS:
            return CashRefusal(
                "CASH_ALREADY_OPEN",
                "Your other cash trip isn't finished yet. Pay for this one another way.",
            )
        since = datetime.now(UTC) - timedelta(days=settings.CASH_UNPAID_WINDOW_DAYS)
        unpaid = await self._payments.count_drivers_not_paid(booking.passenger_id, since=since)
        if unpaid >= settings.CASH_UNPAID_LIMIT:
            return CashRefusal(
                "CASH_UNPAID_BEFORE",
                "Drivers reported cash trips you missed or didn't pay for, so cash is off for "
                "your account for now.",
            )
        if not await self.driver_takes_cash(booking.trip_id):
            return CashRefusal("CASH_NOT_TAKEN_BY_DRIVER", "This driver can't take cash right now.")
        return None

    async def driver_takes_cash(self, trip_id: uuid.UUID) -> bool:
        """Not when they owe too much from cash trips, or their wallet is
        frozen. A trip without a driver yet is open to cash."""
        driver = await self._trips.get_driver_for_trip(trip_id)
        if driver is None:
            return True
        # Read without a lock: passengers only look at this.
        wallet = await self._wallet_rows.get_by_user_id(driver.user_id)
        if wallet is not None and wallet.frozen_at is not None:
            return False
        balance = from_minor_units(wallet.balance_minor_units if wallet is not None else 0)
        # TroSky's part of the cash trips they haven't finished counts too.
        cash, fares = await self._payments.open_cash_of_driver(driver)
        owing = cash - driver_share(fares, self._settings) - balance
        return owing < self._settings.CASH_DRIVER_DEBT_LIMIT_GHS

    async def assert_available(self, booking: Booking) -> None:
        # One choice of cash at a time per passenger, so two sent together
        # see each other.
        await self._wallets.get_or_create_wallet(booking.passenger_id)
        refusal = await self.refusal(booking)
        if refusal is not None:
            raise ConflictError(refusal.message, code=refusal.code)

    # ------------------------------------------------------------------
    # While the booking is open
    # ------------------------------------------------------------------
    async def unpaid(self, booking_id: uuid.UUID) -> bool:
        """Whether this is a cash booking no driver has said they were paid
        for: one that owes no refund when it is cancelled. Cash only counted
        as received because the trip ended is no proof that it was."""
        payment = await self._payments.cash_for_booking(booking_id)
        if payment is None:
            return False
        if payment.status in (PaymentStatus.PENDING, PaymentStatus.FAILED):
            return True
        return not await self._actions.exists(
            booking_id=booking_id, kind=DriverActionKind.CASH_RECEIVED
        )

    async def cancel(self, booking: Booking) -> None:
        """The booking is cancelled: no cash is expected any more. Cash
        already handed over is TroSky's, whether or not it is refunded, so
        the driver holding it owes all of it. Does nothing to a booking paid
        another way."""
        payment = await self._payments.cash_for_booking(booking.id)
        if payment is None:
            return
        if payment.status == PaymentStatus.PENDING:
            await self._payments.set_status(payment, new_status=PaymentStatus.CANCELLED)
        elif payment.status == PaymentStatus.SUCCESSFUL:
            await self.take_from_holder(payment, booking_reference=booking.booking_reference)

    async def due(self, booking_id: uuid.UUID) -> Decimal | None:
        """Cash the passenger still has to hand over, if any."""
        payment = await self._payments.cash_for_booking(booking_id)
        if payment is None or payment.status != PaymentStatus.PENDING:
            return None
        return payment.amount

    async def received(self, booking_id: uuid.UUID) -> bool:
        """Whether a driver has said they were handed this booking's cash."""
        payment = await self._payments.cash_for_booking(booking_id)
        return payment is not None and payment.status == PaymentStatus.SUCCESSFUL

    async def only_some_there(self, booking: Booking, *, there: int, of: int) -> None:
        """Some of the group weren't there when the vehicle came: only the
        others' part is collected. With nobody there, the whole booking goes
        to another vehicle, so all of it is due again. Cash the driver was
        already handed stays as it is."""
        payment = await self._payments.cash_for_booking(booking.id)
        if payment is None or payment.status not in (PaymentStatus.PENDING, PaymentStatus.FAILED):
            return
        if not there and payment.status == PaymentStatus.FAILED:
            # "Not paid" because they weren't there: the next driver collects.
            await self._payments.set_status(payment, new_status=PaymentStatus.PENDING)
            payment.failure_reason = None
        amount = self._part(booking, there=there, of=of)
        if amount == payment.amount:
            return
        payment.amount = amount
        await self._session.flush()
        if there and payment.status == PaymentStatus.PENDING:
            await self._notifications.notify(
                booking.passenger_id,
                topic=NotificationTopic.PAYMENT,
                title="Less cash to pay",
                body=(
                    f"Not everyone on booking {booking.booking_reference} was there, so pay the "
                    f"driver GHS {amount:.2f} in cash."
                ),
                data={"booking_id": str(booking.id)},
            )

    @staticmethod
    def _part(booking: Booking, *, there: int, of: int) -> Decimal:
        """The cash for those who are there; all of it when nobody is."""
        full = booking.total_amount
        return (full * there / of).quantize(Decimal("0.01")) if there else full

    async def record(
        self, trip_id: uuid.UUID, booking_id: uuid.UUID, *, actor_id: uuid.UUID, received: bool
    ) -> Payment:
        """The trip's driver says the passenger paid, or didn't. Either can be
        put right until the trip is over."""
        # The trip first, as when it ends, so an answer lands before the cash
        # is settled or is refused.
        trip = await self._trips.get_for_share(trip_id)
        booking = await self._bookings.get_for_update(booking_id)
        if booking is None or booking.trip_id != trip_id:
            raise NotFoundError("Booking not found.")
        driver = await self._drivers.get_by_user_id(actor_id)
        assignment = await self._trips.get_active_driver_assignment(trip_id)
        if driver is None or assignment is None or assignment.driver_id != driver.id:
            raise ForbiddenError("You are not the assigned driver for this trip.")
        payment = await self._payments.cash_for_booking(booking_id)
        if payment is None:
            raise ConflictError("This booking isn't paid in cash.", code="NOT_A_CASH_BOOKING")
        wanted = PaymentStatus.SUCCESSFUL if received else PaymentStatus.FAILED
        if payment.status == wanted:
            return payment  # a second tap
        # Completed: the passenger got off, but the trip goes on.
        if (
            trip is None
            or trip.status in _OVER
            or booking.status not in (BookingStatus.CONFIRMED, BookingStatus.COMPLETED)
        ):
            raise ConflictError(
                "This ride is over, so its cash can't be changed here. Contact the TroSky team.",
                code="CASH_ALREADY_SETTLED",
            )
        if booking.next_vehicle_since is not None:
            raise ConflictError(
                "They missed your vehicle, so the driver of their next one collects this cash.",
                code="CASH_WITH_NEXT_DRIVER",
            )
        if trip.status not in _COLLECTING:
            raise ConflictError(
                "Cash can be confirmed once boarding has started.", code="TRIP_NOT_BOARDING"
            )
        if payment.collected_by is not None and payment.collected_by != actor_id:
            # The trip changed hands: they can't wipe out what the first
            # driver owes.
            raise ConflictError(
                "Another driver took this cash before you had the trip.",
                code="CASH_WITH_ANOTHER_DRIVER",
            )

        if received:
            await self._receive(payment, collected_by=actor_id)
        else:
            payment.completed_at = None
            payment.collected_by = None
            # Someone may have been marked as not there after they said
            # received: the others owe their own part only.
            everyone = await self._bookings.list_passengers(booking_id)
            there = sum(p.no_show_at is None for p in everyone)
            payment.amount = self._part(booking, there=there, of=len(everyone))
            await self._payments.set_status(
                payment, new_status=PaymentStatus.FAILED, failure_reason=CASH_NOT_RECEIVED
            )
        await self._actions.record(
            kind=DriverActionKind.CASH_RECEIVED if received else DriverActionKind.CASH_NOT_RECEIVED,
            trip_id=trip_id,
            driver_id=driver.id,
            acted_as=ActedAs.DRIVER,
            actor_id=actor_id,
            booking_id=booking_id,
            details={"amount": str(payment.amount)},
        )
        # Told both ways, so a passenger can object to either.
        await self._notifications.notify(
            booking.passenger_id,
            topic=NotificationTopic.PAYMENT,
            title="Cash received" if received else "Cash not received",
            body=(
                f"Your driver confirmed GHS {payment.amount:.2f} in cash for booking "
                f"{booking.booking_reference}."
                if received
                else f"Your driver says GHS {payment.amount:.2f} for booking "
                f"{booking.booking_reference} hasn't been paid. If you did pay, contact support."
            ),
            data={"booking_id": str(booking.id)},
        )
        logger.info("cash_recorded", booking_id=str(booking_id), received=received)
        return payment

    # ------------------------------------------------------------------
    # The trip is over
    # ------------------------------------------------------------------
    async def settle_trip(
        self, trip_id: uuid.UUID, *, driver_user_id: uuid.UUID | None, told: bool = False
    ) -> None:
        """Settle every cash ride on a trip that has just ended: count the
        money as received unless the driver said it wasn't, credit them their
        share of the fare, and take the cash from whoever holds it. Not as
        each passenger gets off, so the driver can still answer until now.

        The app warns a driver who ends the trip themselves (``told``) about
        cash without an answer; any other is sent what was counted."""
        presumed = Decimal("0.00")
        for booking_id in await self._payments.cash_rides_of_trip(trip_id):
            booking = await self._bookings.get_for_update(booking_id)
            payment = await self._payments.cash_for_booking(booking_id)
            if booking is None or payment is None:
                continue
            if payment.status == PaymentStatus.PENDING:
                await self._receive(payment, collected_by=driver_user_id)
                presumed += payment.amount
            elif payment.status != PaymentStatus.SUCCESSFUL:
                continue  # never paid: nothing earned, nothing owed
            # Less than the whole when some of the group weren't there.
            fare = booking.fare_amount * payment.amount / booking.total_amount
            share = driver_share(fare, self._settings)
            if share > 0 and driver_user_id is not None:
                if payment.collected_by == driver_user_id:
                    # In full, scanned or not: the cash is in their hands.
                    await self._wallets.credit(
                        driver_user_id,
                        amount=share,
                        reference_type=WalletReferenceType.TRIP_EARNING,
                        reference_id=booking.id,
                        description=f"Trip earning for booking {booking.booking_reference}",
                        idempotency_key=f"trip-earning-{booking.id}",
                    )
                else:
                    # TroSky would be paying real money against another
                    # driver's debt, so the team looks at it first.
                    await self._held.hold_for_cash_elsewhere(
                        booking, driver_user_id=driver_user_id, amount=share
                    )
            await self.take_from_holder(payment, booking_reference=booking.booking_reference)
        if presumed > 0 and driver_user_id is not None and not told:
            await self._notifications.notify(
                driver_user_id,
                topic=NotificationTopic.DRIVER_JOBS,
                title="Cash counted as received",
                body=(
                    f"Your trip ended with no answer for GHS {presumed:.2f} in cash, so it counts "
                    "as received. If someone didn't pay you, contact the TroSky team."
                ),
                data={"trip_id": str(trip_id)},
            )

    async def take_from_holder(self, payment: Payment, *, booking_reference: str) -> None:
        """Debit the driver all the cash they were handed. Once per payment,
        whatever calls it."""
        holder = payment.collected_by
        if holder is None:
            return
        limit = -self._settings.CASH_DRIVER_DEBT_LIMIT_GHS
        wallet = await self._wallets.get_or_create_wallet(holder)
        before = from_minor_units(wallet.balance_minor_units)
        await self._wallets.debit(
            holder,
            amount=payment.amount,
            reference_type=WalletReferenceType.CASH_COLLECTED,
            reference_id=payment.booking_id,
            description=f"Cash you collected for booking {booking_reference}",
            idempotency_key=f"cash-collected-{payment.id}",
            allow_overdraft=True,
        )
        after = await self._wallets.get_balance(holder)
        if before > limit >= after:
            await self._notifications.notify(
                holder,
                topic=NotificationTopic.DRIVER_JOBS,
                title="Cash trips paused",
                body=(
                    f"You owe TroSky GHS {-after:.2f} from cash trips. Top up your wallet to get "
                    "cash passengers again. MoMo and card passengers still come through."
                ),
                data={"action": "wallet"},
            )

    async def _receive(self, payment: Payment, *, collected_by: uuid.UUID | None) -> None:
        payment.failure_reason = None
        payment.collected_by = collected_by
        await self._payments.set_status(
            payment, new_status=PaymentStatus.SUCCESSFUL, completed_at=datetime.now(UTC)
        )

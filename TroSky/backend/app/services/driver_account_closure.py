"""What deleting a driver's account needs (``DELETE /users/me``).

Refused while it would cost the driver their earnings or leave passengers
without a driver:

* 409 ``DRIVER_HAS_BALANCE``: money in their wallet, or a withdrawal not paid
  out yet (requested, or approved and waiting for the payout).
* 409 ``DRIVER_ON_TRIP``: a trip of theirs boarding, under way or paused,
  someone aboard who hasn't got off, cash they took on a trip that hasn't
  ended, or a trip they accepted that hasn't
  run yet.

Otherwise they stop working before the account goes: offline, the trips put
to them but not accepted are declined for the operations team to reassign,
booking requests waiting for their answer move to other vehicles at the next
sweep, and their vehicle assignments end.
"""

from __future__ import annotations

import uuid
from datetime import UTC, datetime

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings, from_minor_units, get_settings
from app.core.exceptions import ConflictError
from app.core.logging import get_logger
from app.models.drivers import Driver
from app.models.trips import AssignmentResponse, TripStatus
from app.repositories.booking_offer_repository import BookingOfferRepository
from app.repositories.booking_repository import BookingRepository
from app.repositories.driver_repository import DriverRepository
from app.repositories.payment_repository import PaymentRepository
from app.repositories.trip_repository import TripRepository
from app.repositories.wallet_repository import WalletRepository
from app.services.driver_availability_service import DriverAvailabilityService
from app.services.held_earnings_service import HeldEarningsService
from app.services.trip_service import TripService

logger = get_logger(__name__)

DELETED_REASON = "The driver deleted their account."


class DriverAccountClosure:
    def __init__(self, session: AsyncSession, settings: Settings | None = None) -> None:
        self._session = session
        self._settings = settings or get_settings()
        self._trips = TripRepository(session)

    async def close(self, user_id: uuid.UUID) -> None:
        """Check a driver may delete their account, and stop their work.
        Nothing to do for an account with no driver profile."""
        # Locked as the Online switch locks it, so the driver can't go online
        # or start a trip while the account closes.
        driver = await self._session.scalar(
            select(Driver)
            .where(Driver.user_id == user_id)
            .with_for_update()
            .execution_options(populate_existing=True)
        )
        if driver is None:
            return
        await self._refuse_if_money_is_waiting(user_id)
        await self._refuse_if_on_a_trip(driver)
        await self._stop_work(driver, user_id)
        logger.info("driver_account_closed", driver_id=str(driver.id))

    async def _refuse_if_money_is_waiting(self, user_id: uuid.UUID) -> None:
        wallets = WalletRepository(self._session)
        wallet = await wallets.get_by_user_id(user_id)
        balance = from_minor_units(wallet.balance_minor_units if wallet is not None else 0)
        pending = await wallets.pending_withdrawals_total(user_id)
        details = {"balance": f"{balance:.2f}", "pending_withdrawals": f"{pending:.2f}"}
        if balance < 0:
            raise ConflictError(
                f"You owe TroSky GHS {-balance:.2f} from cash trips. Top up your wallet to pay it "
                "before you delete your account.",
                code="ACCOUNT_OWES_MONEY",
                details=details,
            )
        minimum = self._settings.MIN_WITHDRAWAL_AMOUNT_GHS
        if balance >= minimum:
            raise ConflictError(
                "Withdraw your earnings before you delete your account. "
                f"Your balance is GHS {balance:.2f}.",
                code="DRIVER_HAS_BALANCE",
                details=details,
            )
        if balance > 0:
            # Too little to withdraw: only the team can pay it out.
            raise ConflictError(
                f"Your balance of GHS {balance:.2f} is below the minimum withdrawal of "
                f"GHS {minimum:.2f}. Contact the TroSky team to receive it and close your "
                "account.",
                code="DRIVER_HAS_BALANCE",
                details=details,
            )
        if pending > 0:
            raise ConflictError(
                f"Your withdrawal of GHS {pending:.2f} has not been paid out yet. "
                "You can delete your account once it has.",
                code="DRIVER_HAS_BALANCE",
                details=details,
            )
        held = await HeldEarningsService(self._session, self._settings).held_total(user_id)
        if held > 0:
            raise ConflictError(
                f"The TroSky team is still checking GHS {held:.2f} of your earnings. "
                "You can delete your account once they have.",
                code="DRIVER_HAS_BALANCE",
                details={**details, "held_earnings": f"{held:.2f}"},
            )

    async def _refuse_if_on_a_trip(self, driver: Driver) -> None:
        if await DriverAvailabilityService(self._session).has_work_in_hand(driver.id):
            raise ConflictError(
                "You are on a trip. Finish it, and make sure every passenger has got off, "
                "before you delete your account.",
                code="DRIVER_ON_TRIP",
            )
        if await PaymentRepository(self._session).holds_unsettled_cash(driver.user_id):
            raise ConflictError(
                "You took cash on a trip that hasn't ended yet. You can delete your account once "
                "it has, and the cash is settled.",
                code="DRIVER_ON_TRIP",
            )
        accepted = [
            assignment
            for assignment in await self._trips.driver_assignments_on_trips_in(
                driver.id, [TripStatus.SCHEDULED]
            )
            if assignment.response == AssignmentResponse.ACCEPTED
        ]
        if accepted:
            raise ConflictError(
                "You have accepted a trip that has not run yet. Decline it, or ask the TroSky "
                "team to give it to another driver, before you delete your account.",
                code="DRIVER_ON_TRIP",
                details={"trip_ids": [str(assignment.trip_id) for assignment in accepted]},
            )

    async def _stop_work(self, driver: Driver, user_id: uuid.UUID) -> None:
        now = datetime.now(UTC)
        if driver.is_online:
            driver.is_online = False
            driver.online_changed_at = now

        # Trips put to them and not answered: the operations team sees them
        # declined, with the reason, and reassigns them.
        trips = TripService(self._session, self._settings)
        for assignment in await self._trips.driver_assignments_on_trips_in(
            driver.id, [TripStatus.SCHEDULED]
        ):
            await trips.respond(
                assignment.trip_id,
                actor_id=user_id,
                accept=False,
                reason=DELETED_REASON,
                as_admin=False,
            )

        # Booking requests waiting for them are due at once, as for an
        # offline driver: the next sweep moves each to another vehicle.
        offers = BookingOfferRepository(self._session)
        bookings = BookingRepository(self._session)
        for booking_id in await offers.pending_booking_ids_for_driver(driver.id):
            # Booking, then offer: the order every answer takes them in.
            booking = await bookings.get_for_update(booking_id)
            offer = await offers.pending_for_booking(booking_id)
            if booking is None or offer is None or offer.driver_id != driver.id:
                continue
            offer.expires_at = now
            booking.expires_at = now
            await bookings.set_reservation_expiry(booking_id, now)

        drivers = DriverRepository(self._session)
        for vehicle in await drivers.list_active_assignments_for_driver(driver.id):
            await drivers.deactivate_assignment(vehicle)
        await self._session.flush()

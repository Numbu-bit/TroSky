"""Driver pay for passengers whose ticket was never scanned.

A trip can be ended without anyone having been aboard, so the driver is paid
at once only for passengers whose ticket was scanned (cash rides:
``CashService``). The rest of their share is held, and an admin who has looked
at the trip releases it to the wallet or refuses it. The passenger's money is
not touched either way: a refund is decided on its own.
"""

from __future__ import annotations

import uuid
from datetime import UTC, datetime
from decimal import Decimal

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings, get_settings
from app.core.exceptions import ConflictError, ForbiddenError, NotFoundError
from app.core.logging import get_logger
from app.models.bookings import Booking
from app.models.notifications import NotificationTopic
from app.models.payments import HeldEarning, HeldEarningStatus, WalletReferenceType
from app.models.tickets import TicketStatus
from app.repositories.booking_repository import BookingRepository
from app.repositories.ticket_repository import TicketRepository
from app.services.notification_service import NotificationService
from app.services.wallet_service import WalletService

logger = get_logger(__name__)


class HeldEarningsService:
    def __init__(self, session: AsyncSession, settings: Settings | None = None) -> None:
        self._session = session
        self._settings = settings or get_settings()

    async def split_by_boarding(
        self, booking: Booking, share: Decimal
    ) -> tuple[Decimal, Decimal, int]:
        """``share`` as (to pay now, to hold, passengers not scanned)."""
        if not self._settings.HOLD_UNSCANNED_EARNINGS:
            return share, Decimal("0.00"), 0
        passengers = await BookingRepository(self._session).list_passengers(booking.id)
        aboard = {
            ticket.booking_passenger_id
            for ticket in await TicketRepository(self._session).list_for_booking(booking.id)
            if ticket.status == TicketStatus.VALIDATED
        }
        scanned = sum(passenger.id in aboard for passenger in passengers)
        if not passengers or scanned == len(passengers):
            return share, Decimal("0.00"), 0
        paid = (share * scanned / len(passengers)).quantize(Decimal("0.01"))
        return paid, share - paid, len(passengers) - scanned

    async def hold(
        self, booking: Booking, *, driver_user_id: uuid.UUID, amount: Decimal, passengers: int
    ) -> HeldEarning:
        who = "1 passenger" if passengers == 1 else f"{passengers} passengers"
        return await self._hold(
            booking,
            driver_user_id=driver_user_id,
            amount=amount,
            passengers=passengers,
            why=(
                f"{who} on booking {booking.booking_reference} got no ticket scan, so this part "
                "of your pay waits for the TroSky team. Scan every ticket to be paid at once."
            ),
        )

    async def hold_for_cash_elsewhere(
        self, booking: Booking, *, driver_user_id: uuid.UUID, amount: Decimal
    ) -> HeldEarning:
        """The passengers' cash is with a driver who had the trip before."""
        _, _, not_scanned = await self.split_by_boarding(booking, amount)
        return await self._hold(
            booking,
            driver_user_id=driver_user_id,
            amount=amount,
            passengers=not_scanned,
            cash_with_other_driver=True,
            why=(
                f"Another driver took the cash for booking {booking.booking_reference} before you "
                "had the trip, so your pay for it waits for the TroSky team."
            ),
        )

    async def _hold(
        self,
        booking: Booking,
        *,
        driver_user_id: uuid.UUID,
        amount: Decimal,
        passengers: int,
        why: str,
        cash_with_other_driver: bool = False,
    ) -> HeldEarning:
        held = HeldEarning(
            booking_id=booking.id,
            trip_id=booking.trip_id,
            driver_user_id=driver_user_id,
            amount=amount,
            passengers_not_scanned=passengers,
            cash_with_other_driver=cash_with_other_driver,
        )
        self._session.add(held)
        await self._session.flush()
        await NotificationService(self._session, self._settings).notify(
            driver_user_id,
            topic=NotificationTopic.PAYMENT,
            title=f"GHS {amount:.2f} is being checked",
            body=why,
            data={"type": "earning_held", "trip_id": str(booking.trip_id)},
        )
        logger.info("earning_held", booking_id=str(booking.id), amount=str(amount))
        return held

    async def list_all(
        self,
        *,
        status: HeldEarningStatus | None = None,
        driver_user_id: uuid.UUID | None = None,
        limit: int,
        offset: int,
    ) -> tuple[list[HeldEarning], int]:
        found = select(HeldEarning)
        if status is not None:
            found = found.where(HeldEarning.status == status)
        if driver_user_id is not None:
            found = found.where(HeldEarning.driver_user_id == driver_user_id)
        total = await self._session.scalar(select(func.count()).select_from(found.subquery()))
        rows = await self._session.scalars(
            found.order_by(HeldEarning.created_at.desc(), HeldEarning.id)
            .limit(limit)
            .offset(offset)
        )
        return list(rows), total or 0

    async def held_total(self, driver_user_id: uuid.UUID) -> Decimal:
        total = await self._session.scalar(
            select(func.coalesce(func.sum(HeldEarning.amount), 0)).where(
                HeldEarning.driver_user_id == driver_user_id,
                HeldEarning.status == HeldEarningStatus.HELD,
            )
        )
        return Decimal(total or 0)

    async def decide(
        self, held_id: uuid.UUID, *, release: bool, by: uuid.UUID, note: str | None
    ) -> HeldEarning:
        held = await self._session.scalar(
            select(HeldEarning)
            .where(HeldEarning.id == held_id)
            .with_for_update()
            .execution_options(populate_existing=True)
        )
        if held is None:
            raise NotFoundError("Held earning not found.")
        if held.driver_user_id == by:
            raise ForbiddenError(
                "You can't decide on your own earnings. Another admin has to.",
                code="OWN_WALLET",
            )
        if held.status != HeldEarningStatus.HELD:
            raise ConflictError(
                f"This earning was already {held.status}.",
                code="HELD_EARNING_DECIDED",
                details={"status": held.status},
            )
        held.status = HeldEarningStatus.RELEASED if release else HeldEarningStatus.REFUSED
        held.decided_by, held.decided_at, held.decision_note = by, datetime.now(UTC), note
        await self._session.flush()
        booking = await self._session.get_one(Booking, held.booking_id)
        if release:
            await WalletService(self._session).credit(
                held.driver_user_id,
                amount=held.amount,
                reference_type=WalletReferenceType.TRIP_EARNING,
                reference_id=held.booking_id,
                description=f"Trip earning for booking {booking.booking_reference}",
                idempotency_key=f"held-earning-{held.id}",
            )
        refused = (
            f"The TroSky team didn't pay you for booking {booking.booking_reference}, as another "
            "driver took its cash."
            if held.cash_with_other_driver
            else "The TroSky team could not confirm that the passengers on booking "
            f"{booking.booking_reference} travelled."
        )
        await NotificationService(self._session, self._settings).notify(
            held.driver_user_id,
            topic=NotificationTopic.PAYMENT,
            title=f"GHS {held.amount:.2f} {'added to your wallet' if release else 'not paid'}",
            body=(
                f"The TroSky team checked your pay for booking {booking.booking_reference}."
                if release
                else f"{refused} Contact support if this is wrong."
            ),
            data={"type": "earning_released" if release else "earning_refused"},
        )
        logger.info("held_earning_decided", held_earning_id=str(held.id), status=held.status)
        return held

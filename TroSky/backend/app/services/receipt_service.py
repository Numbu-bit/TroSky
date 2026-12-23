"""Receipts for paid bookings: a numbered PDF, for the passenger who booked."""

from __future__ import annotations

import asyncio
import uuid
from dataclasses import dataclass
from decimal import Decimal

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings, get_settings
from app.core.exceptions import ConflictError, NotFoundError
from app.core.logging import get_logger
from app.models.bookings import BookingStatus
from app.providers.payments.base import PaymentChannel
from app.repositories.booking_repository import BookingRepository
from app.repositories.payment_repository import PaymentRepository
from app.repositories.user_repository import UserRepository
from app.repositories.vehicle_repository import VehicleRepository
from app.services.booking_service import BookingService
from app.services.receipt_pdf import ReceiptDetails, draw_receipt

logger = get_logger(__name__)

_CHANNEL_NAMES = {
    PaymentChannel.MTN_MOMO: "MTN MoMo",
    PaymentChannel.TELECEL_CASH: "Telecel Cash",
    PaymentChannel.AIRTELTIGO_MONEY: "AirtelTigo Money",
    PaymentChannel.CARD: "Card",
    PaymentChannel.WALLET: "TroSky wallet",
    PaymentChannel.CASH: "Cash to the driver",
}


@dataclass(frozen=True, slots=True)
class ReceiptFile:
    number: str
    pdf: bytes

    @property
    def filename(self) -> str:
        return f"TroSky-receipt-{self.number}.pdf"


class ReceiptService:
    def __init__(self, session: AsyncSession, settings: Settings | None = None) -> None:
        self._session = session
        self._settings = settings or get_settings()
        self._bookings = BookingRepository(session)
        self._payments = PaymentRepository(session)
        self._users = UserRepository(session)
        self._vehicles = VehicleRepository(session)

    async def details(self, booking_id: uuid.UUID, *, passenger_id: uuid.UUID) -> ReceiptDetails:
        booking = await self._bookings.get_by_id(booking_id)
        if booking is None or booking.passenger_id != passenger_id:
            raise NotFoundError("Booking not found.")
        payment = await self._payments.latest_paid_for_booking(booking.id)
        if payment is None:
            raise ConflictError(
                "There's a receipt once the booking is paid.", code="BOOKING_NOT_PAID"
            )
        receipt = await self._payments.receipt_for_booking(booking.id)
        [view] = await BookingService(self._session, settings=self._settings).describe([booking])
        seats = await self._vehicles.seat_numbers([p.seat_id for p in view.passengers])
        user = await self._users.get_by_id(passenger_id)
        trip = view.trip
        return ReceiptDetails(
            number=receipt.label,
            issued_at=receipt.issued_at,
            issuer_name=self._settings.RECEIPT_ISSUER_NAME,
            issuer_address=self._settings.RECEIPT_ISSUER_ADDRESS,
            issuer_tin=self._settings.RECEIPT_ISSUER_TIN,
            booking_reference=booking.booking_reference,
            payer_name=user.profile.full_name if user is not None and user.profile else None,
            route=f"{view.boarding_stop_name or '-'} to {view.alighting_stop_name or '-'}",
            departure_at=trip.scheduled_departure_at if trip is not None else None,
            vehicle=trip.vehicle_registration_number if trip is not None else None,
            seats=[seats[p.seat_id] for p in view.passengers if p.seat_id in seats],
            passengers=[p.full_name for p in view.passengers],
            currency=payment.currency,
            fare=booking.fare_amount,
            fee=booking.platform_fee,
            discount=booking.discount_amount,
            # Paid in cash for those of a group who were there.
            not_ridden=booking.total_amount - payment.amount,
            total=payment.amount,
            paid_with=_CHANNEL_NAMES.get(
                payment.channel, payment.channel.value.replace("_", " ").capitalize()
            ),
            paid_at=payment.completed_at,
            payment_reference=payment.internal_reference,
            refunded=payment.refunded_amount or Decimal("0"),
            refund_pending=booking.status == BookingStatus.REFUND_PENDING,
        )

    async def for_booking(self, booking_id: uuid.UUID, *, passenger_id: uuid.UUID) -> ReceiptFile:
        details = await self.details(booking_id, passenger_id=passenger_id)
        # Reading the font and laying the page out is work for the CPU, so
        # off the event loop.
        pdf = await asyncio.to_thread(draw_receipt, details)
        logger.info("receipt_issued", booking_id=str(booking_id), number=details.number)
        return ReceiptFile(number=details.number, pdf=pdf)

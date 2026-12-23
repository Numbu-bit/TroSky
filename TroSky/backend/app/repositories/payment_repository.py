"""Database access for payments, the inbound-webhook audit/dedupe log, and
refund requests.

``record_webhook_event`` mirrors ``BookingRepository.create_seat_reservation``:
the INSERT runs inside a ``SAVEPOINT`` so a unique-constraint violation (this
exact ``(channel, provider_reference, event_status)`` tuple already exists —
a genuine replayed delivery) can be caught and translated into "this is a
duplicate, don't reprocess it" without poisoning the caller's outer
transaction.
"""

from __future__ import annotations

import secrets
import uuid
from collections.abc import Collection
from datetime import UTC, datetime
from decimal import Decimal
from typing import Any

from sqlalchemy import ColumnElement, Select, and_, distinct, func, or_, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.bookings import Booking, BookingStatus
from app.models.driver_actions import DriverAction, DriverActionKind
from app.models.drivers import Driver
from app.models.payments import (
    Payment,
    PaymentPurpose,
    PaymentStatus,
    PaymentWebhookEvent,
    Receipt,
    RefundRequest,
    RefundStatus,
    WithdrawalRequest,
    WithdrawalStatus,
)
from app.models.tickets import Ticket, TicketStatus
from app.models.trips import Trip, TripDriverAssignment, TripStatus
from app.providers.payments.base import PaymentChannel


def generate_internal_reference() -> str:
    return f"PAY-{secrets.token_hex(8).upper()}"


# ``Payment.failure_reason`` of cash the driver says never came.
CASH_NOT_RECEIVED = "cash_not_received"


def cash_not_received() -> ColumnElement[bool]:
    return and_(
        Payment.channel == PaymentChannel.CASH,
        Payment.status == PaymentStatus.FAILED,
        Payment.failure_reason == CASH_NOT_RECEIVED,
    )


def unpaid_cash_bookings() -> Select[tuple[uuid.UUID]]:
    """Bookings ridden without paying, to leave out of money totals. (A null
    among them would make ``NOT IN`` match nothing.)"""
    return select(Payment.booking_id).where(  # type: ignore[return-value]
        cash_not_received(), Payment.booking_id.is_not(None)
    )


# What a booking's payment is of its whole price: less than 1 for cash when
# some of the group weren't there (joined to Payment).
PAID_PART = Payment.amount / func.nullif(Booking.total_amount, 0)

# Cash on a trip that isn't over, or of a booking waiting for its next vehicle
# (joined to Booking and Trip).
_OPEN_CASH = and_(
    Payment.channel == PaymentChannel.CASH,
    Payment.status.in_((PaymentStatus.PENDING, PaymentStatus.SUCCESSFUL)),
    # Completed: got off, but the trip goes on.
    Booking.status.in_((BookingStatus.CONFIRMED, BookingStatus.COMPLETED)),
    or_(
        Trip.status.not_in((TripStatus.COMPLETED, TripStatus.CANCELLED)),
        Booking.next_vehicle_since.is_not(None),
    ),
)


class PaymentRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    # ------------------------------------------------------------------
    # Payments
    # ------------------------------------------------------------------
    async def create_payment(
        self,
        *,
        user_id: uuid.UUID,
        booking_id: uuid.UUID | None,
        purpose: PaymentPurpose,
        channel: PaymentChannel,
        amount: Decimal,
        payer_phone_number: str | None,
        internal_reference: str,
        idempotency_key: uuid.UUID | None,
        idempotency_request_hash: str | None,
        status: PaymentStatus = PaymentStatus.PENDING,
    ) -> Payment:
        payment = Payment(
            user_id=user_id,
            booking_id=booking_id,
            purpose=purpose,
            channel=channel,
            amount=amount,
            payer_phone_number=payer_phone_number,
            internal_reference=internal_reference,
            idempotency_key=idempotency_key,
            idempotency_request_hash=idempotency_request_hash,
            status=status,
            initiated_at=datetime.now(UTC),
        )
        self._session.add(payment)
        await self._session.flush()
        return payment

    async def get_by_id(self, payment_id: uuid.UUID) -> Payment | None:
        result = await self._session.execute(select(Payment).where(Payment.id == payment_id))
        return result.scalar_one_or_none()

    async def get_for_update(self, payment_id: uuid.UUID) -> Payment | None:
        result = await self._session.execute(
            select(Payment).where(Payment.id == payment_id).with_for_update()
        )
        return result.scalar_one_or_none()

    async def get_by_internal_reference_for_update(self, reference: str) -> Payment | None:
        result = await self._session.execute(
            select(Payment).where(Payment.internal_reference == reference).with_for_update()
        )
        return result.scalar_one_or_none()

    async def get_by_idempotency_key(
        self, user_id: uuid.UUID, idempotency_key: uuid.UUID
    ) -> Payment | None:
        result = await self._session.execute(
            select(Payment).where(
                Payment.user_id == user_id, Payment.idempotency_key == idempotency_key
            )
        )
        return result.scalar_one_or_none()

    async def list_successful_for_booking(self, booking_id: uuid.UUID) -> list[Payment]:
        result = await self._session.execute(
            select(Payment)
            .where(Payment.booking_id == booking_id, Payment.status == PaymentStatus.SUCCESSFUL)
            .order_by(Payment.completed_at.desc())
        )
        return list(result.scalars().all())

    async def latest_paid_for_booking(self, booking_id: uuid.UUID) -> Payment | None:
        """The payment that paid for the booking, refunded since or not."""
        result = await self._session.execute(
            select(Payment)
            .where(
                Payment.booking_id == booking_id,
                Payment.status.in_(
                    (
                        PaymentStatus.SUCCESSFUL,
                        PaymentStatus.PARTIALLY_REFUNDED,
                        PaymentStatus.REFUNDED,
                    )
                ),
            )
            .order_by(Payment.completed_at.desc().nulls_last(), Payment.created_at.desc())
            .limit(1)
        )
        return result.scalar_one_or_none()

    async def receipt_for_booking(self, booking_id: uuid.UUID) -> Receipt:
        """The booking's receipt number, given out on first use. Two requests
        at once get the same one."""
        existing = select(Receipt).where(Receipt.booking_id == booking_id)
        receipt = (await self._session.execute(existing)).scalar_one_or_none()
        if receipt is None:
            await self._session.execute(
                insert(Receipt)
                .values(booking_id=booking_id, issued_at=datetime.now(UTC))
                .on_conflict_do_nothing(constraint="uq_receipts_booking_id")
            )
            receipt = (await self._session.execute(existing)).scalar_one()
        return receipt

    async def cash_for_booking(self, booking_id: uuid.UUID) -> Payment | None:
        """The booking's cash payment, row-locked. A booking has at most one:
        choosing cash confirms it, and a confirmed booking isn't paid again."""
        result = await self._session.execute(
            select(Payment)
            .where(Payment.booking_id == booking_id, Payment.channel == PaymentChannel.CASH)
            .order_by(Payment.created_at.desc())
            .limit(1)
            .with_for_update()
        )
        return result.scalar_one_or_none()

    async def latest_for_bookings(
        self, booking_ids: Collection[uuid.UUID]
    ) -> dict[uuid.UUID, Payment]:
        """Each booking's most recent payment."""
        if not booking_ids:
            return {}
        result = await self._session.execute(
            select(Payment)
            .where(Payment.booking_id.in_(list(booking_ids)))
            .order_by(Payment.booking_id, Payment.initiated_at.desc().nulls_last())
            .distinct(Payment.booking_id)
        )
        return {p.booking_id: p for p in result.scalars() if p.booking_id is not None}

    async def count_open_cash(
        self, passenger_id: uuid.UUID, *, except_booking_id: uuid.UUID
    ) -> int:
        """The passenger's other cash bookings on trips that aren't over,
        handed over or not: nothing is settled until then."""
        result = await self._session.execute(
            select(func.count(Payment.id))
            .join(Booking, Booking.id == Payment.booking_id)
            .join(Trip, Trip.id == Booking.trip_id)
            .where(
                Payment.user_id == passenger_id,
                _OPEN_CASH,
                Booking.id != except_booking_id,
            )
        )
        return result.scalar_one()

    async def open_cash_of_driver(self, driver: Driver) -> tuple[Decimal, Decimal]:
        """Cash on trips that aren't over, so not in the driver's balance
        yet: ``(cash, fares)``, the cash they were handed or still have to
        collect, and the fares of it they earn a share of. Cash they took on
        a trip that went to another driver since earns them nothing."""
        theirs = TripDriverAssignment.id.is_not(None)
        result = await self._session.execute(
            select(
                func.coalesce(func.sum(Payment.amount), 0),
                func.coalesce(func.sum(Booking.fare_amount * PAID_PART).filter(theirs), 0),
            )
            .select_from(Payment)
            .join(Booking, Booking.id == Payment.booking_id)
            .join(Trip, Trip.id == Booking.trip_id)
            .outerjoin(
                TripDriverAssignment,
                and_(
                    TripDriverAssignment.trip_id == Trip.id,
                    TripDriverAssignment.driver_id == driver.id,
                    TripDriverAssignment.is_active.is_(True),
                ),
            )
            .where(
                _OPEN_CASH,
                or_(
                    Payment.collected_by == driver.user_id,
                    # Not of someone who missed their vehicle: another
                    # driver will collect it.
                    and_(
                        theirs,
                        Payment.status == PaymentStatus.PENDING,
                        Booking.next_vehicle_since.is_(None),
                    ),
                ),
            )
        )
        cash, fares = result.one()
        return Decimal(cash), Decimal(fares).quantize(Decimal("0.01"))

    async def has_unanswered_cash_aboard(self, trip_id: uuid.UUID) -> bool:
        """Whether someone scanned onto the trip owes cash the driver hasn't
        answered for."""
        result = await self._session.execute(
            select(Payment.id)
            .join(Booking, Booking.id == Payment.booking_id)
            .join(Ticket, Ticket.booking_id == Booking.id)
            .where(
                Booking.trip_id == trip_id,
                Booking.status == BookingStatus.CONFIRMED,
                Payment.channel == PaymentChannel.CASH,
                Payment.status == PaymentStatus.PENDING,
                Ticket.status == TicketStatus.VALIDATED,
            )
            .limit(1)
        )
        return result.scalar_one_or_none() is not None

    async def count_drivers_not_paid(self, passenger_id: uuid.UUID, *, since: datetime) -> int:
        """How many different drivers say this passenger's cash never came, or
        that nobody was there for a booking to be paid in cash: one driver's
        word alone, however often, is one. A booking counts for the driver who
        said so last."""
        reports = (
            select(DriverAction.driver_id)
            .join(Payment, Payment.booking_id == DriverAction.booking_id)
            .join(Booking, Booking.id == Payment.booking_id)
            .where(
                Payment.user_id == passenger_id,
                Payment.channel == PaymentChannel.CASH,
                Payment.created_at >= since,
                or_(
                    and_(
                        cash_not_received(),
                        DriverAction.kind == DriverActionKind.CASH_NOT_RECEIVED,
                    ),
                    # Counted once the whole group missed it.
                    and_(
                        Booking.no_show_count > 0,
                        DriverAction.kind == DriverActionKind.PASSENGER_NO_SHOW,
                    ),
                ),
            )
            .distinct(DriverAction.booking_id)
            .order_by(DriverAction.booking_id, DriverAction.created_at.desc())
            .subquery()
        )
        result = await self._session.execute(select(func.count(distinct(reports.c.driver_id))))
        return result.scalar_one()

    async def cash_rides_of_trip(self, trip_id: uuid.UUID) -> list[uuid.UUID]:
        """The trip's completed bookings with cash received or still due."""
        result = await self._session.execute(
            select(Booking.id)
            .join(Payment, Payment.booking_id == Booking.id)
            .where(
                Booking.trip_id == trip_id,
                Booking.status == BookingStatus.COMPLETED,
                Payment.channel == PaymentChannel.CASH,
                Payment.status.in_((PaymentStatus.PENDING, PaymentStatus.SUCCESSFUL)),
            )
            .order_by(Booking.id)
        )
        return list(result.scalars())

    async def holds_unsettled_cash(self, driver_user_id: uuid.UUID) -> bool:
        """Whether they took cash on a trip that hasn't ended, so it isn't in
        their balance yet -- also when the trip has another driver now."""
        result = await self._session.execute(
            select(Payment.id)
            .join(Booking, Booking.id == Payment.booking_id)
            .join(Trip, Trip.id == Booking.trip_id)
            .where(
                _OPEN_CASH,
                Payment.status == PaymentStatus.SUCCESSFUL,
                Payment.collected_by == driver_user_id,
            )
            .limit(1)
        )
        return result.scalar_one_or_none() is not None

    async def find_stale_processing_payments(
        self, *, older_than: datetime, limit: int
    ) -> list[Payment]:
        """Row-locks (``FOR UPDATE SKIP LOCKED``) a batch of payments still
        ``PENDING``/``PROCESSING`` well past when a webhook should have
        arrived — the reconciliation sweep's candidate set."""
        stmt = (
            select(Payment)
            .where(
                Payment.status.in_([PaymentStatus.PENDING, PaymentStatus.PROCESSING]),
                Payment.created_at < older_than,
                # Neither has a provider to ask.
                Payment.channel.not_in([PaymentChannel.WALLET, PaymentChannel.CASH]),
            )
            .limit(limit)
            .with_for_update(skip_locked=True)
        )
        result = await self._session.execute(stmt)
        return list(result.scalars().all())

    async def list_for_user(
        self, user_id: uuid.UUID, *, limit: int, offset: int
    ) -> tuple[list[Payment], int]:
        count_result = await self._session.execute(
            select(Payment.id).where(Payment.user_id == user_id)
        )
        total = len(count_result.scalars().all())
        result = await self._session.execute(
            select(Payment)
            .where(Payment.user_id == user_id)
            .order_by(Payment.created_at.desc())
            .limit(limit)
            .offset(offset)
        )
        return list(result.scalars().all()), total

    async def set_status(
        self,
        payment: Payment,
        *,
        new_status: PaymentStatus,
        failure_reason: str | None = None,
        completed_at: datetime | None = None,
        provider_reference: str | None = None,
    ) -> None:
        payment.status = new_status
        if failure_reason is not None:
            payment.failure_reason = failure_reason
        if completed_at is not None:
            payment.completed_at = completed_at
        if provider_reference is not None:
            payment.provider_reference = provider_reference
        await self._session.flush()

    # ------------------------------------------------------------------
    # Webhook events (idempotent record-or-detect-duplicate)
    # ------------------------------------------------------------------
    async def record_webhook_event(
        self,
        *,
        channel: PaymentChannel,
        provider_reference: str,
        event_status: str,
        signature_valid: bool,
        raw_payload: dict[str, Any],
    ) -> tuple[PaymentWebhookEvent, bool]:
        """Returns ``(event, is_new)``. ``is_new=False`` means this exact
        event was already recorded — the caller must not reprocess it."""
        event = PaymentWebhookEvent(
            channel=channel,
            provider_reference=provider_reference,
            event_status=event_status,
            signature_valid=signature_valid,
            raw_payload=raw_payload,
        )
        try:
            async with self._session.begin_nested():
                self._session.add(event)
                await self._session.flush()
        except IntegrityError:
            result = await self._session.execute(
                select(PaymentWebhookEvent).where(
                    PaymentWebhookEvent.channel == channel,
                    PaymentWebhookEvent.provider_reference == provider_reference,
                    PaymentWebhookEvent.event_status == event_status,
                )
            )
            existing = result.scalar_one()
            return existing, False
        return event, True

    async def mark_webhook_event_processed(
        self, event: PaymentWebhookEvent, *, payment_id: uuid.UUID | None
    ) -> None:
        event.processed_at = datetime.now(UTC)
        event.payment_id = payment_id
        await self._session.flush()

    # ------------------------------------------------------------------
    # Refund requests
    # ------------------------------------------------------------------
    async def create_refund_request(
        self,
        *,
        payment_id: uuid.UUID,
        booking_id: uuid.UUID | None,
        requested_by: uuid.UUID | None,
        amount: Decimal,
        reason: str | None,
    ) -> RefundRequest:
        refund_request = RefundRequest(
            payment_id=payment_id,
            booking_id=booking_id,
            requested_by=requested_by,
            amount=amount,
            reason=reason,
        )
        self._session.add(refund_request)
        await self._session.flush()
        return refund_request

    async def get_refund_request_by_id(self, refund_id: uuid.UUID) -> RefundRequest | None:
        result = await self._session.execute(
            select(RefundRequest).where(RefundRequest.id == refund_id)
        )
        return result.scalar_one_or_none()

    async def get_refund_request_for_update(self, refund_id: uuid.UUID) -> RefundRequest | None:
        result = await self._session.execute(
            select(RefundRequest).where(RefundRequest.id == refund_id).with_for_update()
        )
        return result.scalar_one_or_none()

    async def list_refund_requests_for_payment(self, payment_id: uuid.UUID) -> list[RefundRequest]:
        result = await self._session.execute(
            select(RefundRequest).where(RefundRequest.payment_id == payment_id)
        )
        return list(result.scalars().all())

    async def list_refund_requests(
        self, *, status: RefundStatus | None, limit: int, offset: int
    ) -> tuple[list[RefundRequest], int]:
        stmt = select(RefundRequest)
        if status is not None:
            stmt = stmt.where(RefundRequest.status == status)
        count_result = await self._session.execute(
            select(func.count()).select_from(stmt.subquery())
        )
        total = count_result.scalar_one()
        result = await self._session.execute(
            stmt.order_by(RefundRequest.created_at.desc()).limit(limit).offset(offset)
        )
        return list(result.scalars().all()), total

    # ------------------------------------------------------------------
    # Withdrawal requests
    # ------------------------------------------------------------------
    async def create_withdrawal_request(
        self,
        *,
        user_id: uuid.UUID,
        amount: Decimal,
        channel: PaymentChannel,
        destination_phone_number: str,
        idempotency_key: uuid.UUID | None = None,
        idempotency_request_hash: str | None = None,
    ) -> WithdrawalRequest:
        withdrawal = WithdrawalRequest(
            user_id=user_id,
            amount=amount,
            channel=channel,
            destination_phone_number=destination_phone_number,
            idempotency_key=idempotency_key,
            idempotency_request_hash=idempotency_request_hash,
        )
        self._session.add(withdrawal)
        await self._session.flush()
        return withdrawal

    async def get_withdrawal_by_idempotency_key(
        self, user_id: uuid.UUID, idempotency_key: uuid.UUID
    ) -> WithdrawalRequest | None:
        result = await self._session.execute(
            select(WithdrawalRequest).where(
                WithdrawalRequest.user_id == user_id,
                WithdrawalRequest.idempotency_key == idempotency_key,
            )
        )
        return result.scalar_one_or_none()

    async def get_withdrawal_request_by_id(
        self, withdrawal_id: uuid.UUID
    ) -> WithdrawalRequest | None:
        result = await self._session.execute(
            select(WithdrawalRequest).where(WithdrawalRequest.id == withdrawal_id)
        )
        return result.scalar_one_or_none()

    async def get_withdrawal_request_for_update(
        self, withdrawal_id: uuid.UUID
    ) -> WithdrawalRequest | None:
        result = await self._session.execute(
            select(WithdrawalRequest).where(WithdrawalRequest.id == withdrawal_id).with_for_update()
        )
        return result.scalar_one_or_none()

    async def list_withdrawal_requests_for_user(
        self, user_id: uuid.UUID, *, limit: int, offset: int
    ) -> tuple[list[WithdrawalRequest], int]:
        count_result = await self._session.execute(
            select(WithdrawalRequest.id).where(WithdrawalRequest.user_id == user_id)
        )
        total = len(count_result.scalars().all())
        result = await self._session.execute(
            select(WithdrawalRequest)
            .where(WithdrawalRequest.user_id == user_id)
            .order_by(WithdrawalRequest.created_at.desc())
            .limit(limit)
            .offset(offset)
        )
        return list(result.scalars().all()), total

    async def list_all_withdrawal_requests(
        self, *, status: WithdrawalStatus | None, limit: int, offset: int
    ) -> tuple[list[WithdrawalRequest], int]:
        stmt = select(WithdrawalRequest)
        if status is not None:
            stmt = stmt.where(WithdrawalRequest.status == status)
        count_result = await self._session.execute(
            select(func.count()).select_from(stmt.subquery())
        )
        total = count_result.scalar_one()
        result = await self._session.execute(
            stmt.order_by(WithdrawalRequest.created_at.desc()).limit(limit).offset(offset)
        )
        return list(result.scalars().all()), total

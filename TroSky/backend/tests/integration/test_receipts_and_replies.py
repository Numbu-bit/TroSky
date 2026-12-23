"""After the trip: a numbered receipt for a paid booking (G62), lost items
(G60), and writing back to support on a report (G61)."""

from __future__ import annotations

import uuid
from datetime import UTC, datetime, timedelta
from decimal import Decimal

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import ConflictError, NotFoundError
from app.models.bookings import Booking
from app.models.feedback import Complaint, ComplaintCategory, ComplaintNoteKind, ComplaintStatus
from app.models.payments import WalletReferenceType
from app.providers.payments.base import PaymentChannel
from app.repositories.payment_repository import PaymentRepository
from app.services.complaint_service import ComplaintService
from app.services.payment_service import PaymentService
from app.services.receipt_service import ReceiptService
from app.services.wallet_service import WalletService
from tests.integration.scenarios import book, build_trip_scenario

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


async def _booking(session: AsyncSession, make_user, passenger_id: uuid.UUID) -> Booking:
    scenario = await build_trip_scenario(
        session, make_user, departure=datetime.now(UTC) + timedelta(hours=2)
    )
    return await book(session, passenger_id, scenario, seat=1, name="Afɛ Mɔnsa", confirm=False)


async def _pay(session: AsyncSession, booking: Booking) -> None:
    await WalletService(session).credit(
        booking.passenger_id,
        amount=Decimal("50.00"),
        reference_type=WalletReferenceType.WALLET_TOPUP,
        reference_id=None,
        description="Test top-up",
    )
    await PaymentService(session).pay_for_booking(
        booking.passenger_id,
        booking.id,
        channel=PaymentChannel.WALLET,
        payer_phone=None,
        idempotency_key=None,
    )


class TestReceipt:
    async def test_a_paid_booking_has_one_with_a_lasting_number(
        self, db_session: AsyncSession, make_user
    ) -> None:
        passenger = await make_user()
        booking = await _booking(db_session, make_user, passenger.id)
        await _pay(db_session, booking)
        receipts = ReceiptService(db_session)

        first = await receipts.for_booking(booking.id, passenger_id=passenger.id)
        again = await receipts.for_booking(booking.id, passenger_id=passenger.id)
        details = await receipts.details(booking.id, passenger_id=passenger.id)

        assert first.pdf.startswith(b"%PDF-")
        assert first.number.startswith(f"TSR-{datetime.now(UTC).year}-")
        assert again.number == first.number
        assert details.fare + details.fee == details.total == booking.total_amount
        assert details.seats == ["A2"]
        assert details.paid_with == "TroSky wallet"

    async def test_two_bookings_get_different_numbers(
        self, db_session: AsyncSession, make_user
    ) -> None:
        passenger = await make_user()
        numbers = set()
        for _ in range(2):
            booking = await _booking(db_session, make_user, passenger.id)
            await _pay(db_session, booking)
            receipt = await PaymentRepository(db_session).receipt_for_booking(booking.id)
            numbers.add(receipt.number)
        assert len(numbers) == 2

    async def test_it_shows_what_was_refunded(self, db_session: AsyncSession, make_user) -> None:
        passenger = await make_user()
        booking = await _booking(db_session, make_user, passenger.id)
        await _pay(db_session, booking)
        payment = await PaymentRepository(db_session).latest_paid_for_booking(booking.id)
        assert payment is not None
        payment.refunded_amount = Decimal("1.00")

        details = await ReceiptService(db_session).details(booking.id, passenger_id=passenger.id)

        assert details.refunded == Decimal("1.00")

    async def test_not_before_payment(self, db_session: AsyncSession, make_user) -> None:
        passenger = await make_user()
        booking = await _booking(db_session, make_user, passenger.id)
        with pytest.raises(ConflictError) as refused:
            await ReceiptService(db_session).for_booking(booking.id, passenger_id=passenger.id)
        assert refused.value.code == "BOOKING_NOT_PAID"

    async def test_not_for_anyone_else(self, db_session: AsyncSession, make_user) -> None:
        booking = await _booking(db_session, make_user, (await make_user()).id)
        await _pay(db_session, booking)
        with pytest.raises(NotFoundError):
            await ReceiptService(db_session).for_booking(
                booking.id, passenger_id=(await make_user()).id
            )


async def _report(session: AsyncSession, filed_by: uuid.UUID) -> Complaint:
    return await ComplaintService(session).file_complaint(
        filed_by,
        booking_id=None,
        trip_id=None,
        category=ComplaintCategory.LOST_ITEM,
        subject="Black bag",
        description="I left it under seat A2.",
    )


class TestWritingBackToSupport:
    async def test_the_conversation_reads_in_order_without_internal_notes(
        self, db_session: AsyncSession, make_user
    ) -> None:
        passenger, admin = await make_user(), await make_user()
        service = ComplaintService(db_session)
        report = await _report(db_session, passenger.id)
        for kind in (ComplaintNoteKind.MESSAGE, ComplaintNoteKind.INTERNAL):
            await service.add_note(report.id, author_id=admin.id, kind=kind, body="Which colour?")
        for _ in range(2):  # the second: sent again, the answer was lost
            await service.reply(report.id, author_id=passenger.id, body="Black, with a red strap.")

        messages = await service.list_messages(report.id, requesting_user_id=passenger.id)

        assert [m.kind for m in messages] == [ComplaintNoteKind.MESSAGE, ComplaintNoteKind.REPLY]
        assert report.status == ComplaintStatus.OPEN

    async def test_writing_on_a_resolved_report_opens_it_again(
        self, db_session: AsyncSession, make_user
    ) -> None:
        passenger, admin = await make_user(), await make_user()
        service = ComplaintService(db_session)
        report = await _report(db_session, passenger.id)
        await service.resolve(report.id, reviewer_id=admin.id, notes="Handed back.")

        await service.reply(report.id, author_id=passenger.id, body="It wasn't my bag.")

        assert report.status == ComplaintStatus.IN_REVIEW
        assert report.resolved_at is None
        await service.resolve(report.id, reviewer_id=admin.id, notes="Found the right one.")

    async def test_a_dismissed_report_stays_closed(
        self, db_session: AsyncSession, make_user
    ) -> None:
        passenger, admin = await make_user(), await make_user()
        service = ComplaintService(db_session)
        report = await _report(db_session, passenger.id)
        await service.dismiss(report.id, reviewer_id=admin.id, notes=None)
        with pytest.raises(ConflictError) as refused:
            await service.reply(report.id, author_id=passenger.id, body="Please look again.")
        assert refused.value.code == "COMPLAINT_CLOSED"

    async def test_only_the_person_who_filed_it(self, db_session: AsyncSession, make_user) -> None:
        report = await _report(db_session, (await make_user()).id)
        with pytest.raises(NotFoundError):
            await ComplaintService(db_session).reply(
                report.id, author_id=(await make_user()).id, body="Hello"
            )

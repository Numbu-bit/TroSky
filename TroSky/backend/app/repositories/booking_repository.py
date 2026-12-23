"""Database access for bookings, booking passengers, seat reservations,
status history, and cancellation requests.

``create_seat_reservation`` is the concurrency-critical operation: it
attempts the INSERT inside a ``SAVEPOINT`` (``session.begin_nested()``) so
that a unique-constraint violation — another request having already won
the same seat — can be caught and translated without poisoning the rest of
the (possibly multi-seat) booking transaction.
"""

from __future__ import annotations

import uuid
from collections.abc import Collection
from datetime import UTC, datetime
from decimal import Decimal

from sqlalchemy import and_, func, not_, or_, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.bookings import (
    Booking,
    BookingPassenger,
    BookingStatus,
    BookingStatusHistory,
    CancellationRequest,
    CancellationStatus,
    ReservationStatus,
    SeatReservation,
)
from app.models.payments import Payment
from app.models.trips import Trip, TripStatus
from app.providers.payments.base import PaymentChannel
from app.repositories.payment_repository import unpaid_cash_bookings
from app.repositories.seat_holds import (
    HOLDING_STATUSES,
    booking_aboard,
    lapsed_hold,
    seat_taken,
)
from app.repositories.trip_view_repository import ACTIVE_TRIP_STATUSES
from app.utilities.references import readable_code


class SeatAlreadyReservedError(Exception):
    """Raised when a seat's active reservation already exists (another
    request won the race). Caught by the service layer and translated to
    the client-facing ``SeatNotAvailableError``."""


class BookingRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    def generate_booking_reference(self) -> str:
        return f"TRK-{readable_code()}"

    async def create_booking(
        self,
        *,
        passenger_id: uuid.UUID,
        trip_id: uuid.UUID,
        passenger_count: int,
        origin_stop_id: uuid.UUID | None,
        destination_stop_id: uuid.UUID | None,
        fare_amount: Decimal,
        platform_fee: Decimal,
        total_amount: Decimal,
        expires_at: datetime | None,
        idempotency_key: uuid.UUID | None,
        idempotency_request_hash: str | None,
        solo_fare_amount: Decimal | None = None,
        digital_discount: Decimal = Decimal("0.00"),
        status: BookingStatus = BookingStatus.PENDING,
    ) -> Booking:
        booking = Booking(
            booking_reference=self.generate_booking_reference(),
            status=status,
            passenger_id=passenger_id,
            trip_id=trip_id,
            passenger_count=passenger_count,
            origin_stop_id=origin_stop_id,
            destination_stop_id=destination_stop_id,
            fare_amount=fare_amount,
            platform_fee=platform_fee,
            total_amount=total_amount,
            solo_fare_amount=solo_fare_amount,
            digital_discount=digital_discount,
            expires_at=expires_at,
            idempotency_key=idempotency_key,
            idempotency_request_hash=idempotency_request_hash,
        )
        self._session.add(booking)
        await self._session.flush()
        return booking

    async def get_by_id(self, booking_id: uuid.UUID) -> Booking | None:
        result = await self._session.execute(select(Booking).where(Booking.id == booking_id))
        return result.scalar_one_or_none()

    async def get_for_update(self, booking_id: uuid.UUID) -> Booking | None:
        result = await self._session.execute(
            select(Booking).where(Booking.id == booking_id).with_for_update()
        )
        return result.scalar_one_or_none()

    async def get_by_reference(self, booking_reference: str) -> Booking | None:
        result = await self._session.execute(
            select(Booking).where(Booking.booking_reference == booking_reference)
        )
        return result.scalar_one_or_none()

    async def get_by_idempotency_key(
        self, passenger_id: uuid.UUID, idempotency_key: uuid.UUID
    ) -> Booking | None:
        result = await self._session.execute(
            select(Booking).where(
                Booking.passenger_id == passenger_id, Booking.idempotency_key == idempotency_key
            )
        )
        return result.scalar_one_or_none()

    async def list_for_passenger(
        self,
        passenger_id: uuid.UUID,
        *,
        statuses: Collection[BookingStatus] | None = None,
        upcoming: bool | None = None,
        limit: int,
        offset: int,
    ) -> tuple[list[Booking], int]:
        """A passenger's bookings, optionally narrowed to some statuses and
        to trips still ahead (``upcoming=True``) or behind them (``False``).

        "Upcoming" means the trip has not finished: it departs now or later,
        or is under way (boarding, in progress, paused). So is a booking that
        missed its trip and waits for the next vehicle. Upcoming bookings
        come soonest first, past ones most recent first, and unfiltered ones
        newest booking first.
        """
        stmt = select(Booking).where(Booking.passenger_id == passenger_id)
        if statuses:
            stmt = stmt.where(Booking.status.in_(list(statuses)))
        order_by = [Booking.created_at.desc()]
        if upcoming is not None:
            stmt = stmt.join(Trip, Trip.id == Booking.trip_id)
            ahead = or_(
                Trip.scheduled_departure_at >= datetime.now(UTC),
                Trip.status.in_(ACTIVE_TRIP_STATUSES),
                # Missed that trip, and still to ride on the next one.
                and_(
                    Booking.next_vehicle_since.is_not(None),
                    Booking.status == BookingStatus.CONFIRMED,
                ),
            )
            stmt = stmt.where(ahead if upcoming else not_(ahead))
            departure = Trip.scheduled_departure_at
            order_by = [departure.asc() if upcoming else departure.desc(), *order_by]
        # COUNT(*) in the database: fetching every matching id just to len()
        # them costs memory and transfer proportional to the whole history.
        total = (
            await self._session.execute(select(func.count()).select_from(stmt.subquery()))
        ).scalar_one()
        result = await self._session.execute(stmt.order_by(*order_by).limit(limit).offset(offset))
        return list(result.scalars().all()), total

    async def list_all(
        self, *, status: BookingStatus | None, limit: int, offset: int
    ) -> tuple[list[Booking], int]:
        stmt = select(Booking)
        if status is not None:
            stmt = stmt.where(Booking.status == status)
        total = (
            await self._session.execute(select(func.count()).select_from(stmt.subquery()))
        ).scalar_one()
        result = await self._session.execute(
            stmt.order_by(Booking.created_at.desc()).limit(limit).offset(offset)
        )
        return list(result.scalars().all()), total

    async def record_creation(self, booking: Booking, *, created_by: uuid.UUID | None) -> None:
        self._session.add(
            BookingStatusHistory(
                booking_id=booking.id,
                from_status=None,
                to_status=booking.status,
                changed_by=created_by,
                reason="Booking created",
            )
        )
        await self._session.flush()

    async def set_status(
        self,
        booking: Booking,
        *,
        new_status: BookingStatus,
        changed_by: uuid.UUID | None,
        reason: str | None,
    ) -> None:
        previous = booking.status
        booking.status = new_status
        self._session.add(
            BookingStatusHistory(
                booking_id=booking.id,
                from_status=previous,
                to_status=new_status,
                changed_by=changed_by,
                reason=reason,
            )
        )
        await self._session.flush()

    async def add_passenger(
        self, *, booking_id: uuid.UUID, seat_id: uuid.UUID, full_name: str, phone_number: str | None
    ) -> BookingPassenger:
        passenger = BookingPassenger(
            booking_id=booking_id, seat_id=seat_id, full_name=full_name, phone_number=phone_number
        )
        self._session.add(passenger)
        await self._session.flush()
        return passenger

    async def list_passengers(self, booking_id: uuid.UUID) -> list[BookingPassenger]:
        result = await self._session.execute(
            select(BookingPassenger)
            .where(BookingPassenger.booking_id == booking_id)
            .order_by(BookingPassenger.created_at, BookingPassenger.id)
        )
        return list(result.scalars().all())

    async def get_passenger(self, passenger_id: uuid.UUID) -> BookingPassenger | None:
        return await self._session.get(BookingPassenger, passenger_id)

    async def list_riding_for_trip(self, trip_id: uuid.UUID) -> list[tuple[uuid.UUID, uuid.UUID]]:
        """``(booking_id, destination_stop_id)`` for paid bookings on the trip
        going to a named stop with someone still aboard: whom the vehicle's
        arrival at a stop can concern. Ids only, so a caller locking one then
        reads it afresh."""
        still_aboard = (
            select(BookingPassenger.id)
            .where(
                BookingPassenger.booking_id == Booking.id,
                BookingPassenger.alighted_at.is_(None),
                BookingPassenger.no_show_at.is_(None),
            )
            .exists()
        )
        result = await self._session.execute(
            select(Booking.id, Booking.destination_stop_id).where(
                Booking.trip_id == trip_id,
                Booking.status == BookingStatus.CONFIRMED,
                Booking.destination_stop_id.is_not(None),
                still_aboard,
            )
        )
        return [tuple(row) for row in result.all()]

    # ------------------------------------------------------------------
    # Seat reservations (concurrency-critical)
    # ------------------------------------------------------------------
    async def list_passengers_for_bookings(
        self, booking_ids: Collection[uuid.UUID]
    ) -> dict[uuid.UUID, list[BookingPassenger]]:
        """Passengers for a page of bookings, in one query."""
        grouped: dict[uuid.UUID, list[BookingPassenger]] = {
            booking_id: [] for booking_id in booking_ids
        }
        if not grouped:
            return grouped
        result = await self._session.execute(
            select(BookingPassenger)
            .where(BookingPassenger.booking_id.in_(list(grouped)))
            .order_by(BookingPassenger.created_at, BookingPassenger.id)
        )
        for passenger in result.scalars().all():
            grouped[passenger.booking_id].append(passenger)
        return grouped

    async def create_seat_reservation(
        self,
        *,
        trip_id: uuid.UUID,
        seat_id: uuid.UUID,
        booking_id: uuid.UUID,
        expires_at: datetime | None,
    ) -> SeatReservation:
        reservation = SeatReservation(
            trip_id=trip_id, seat_id=seat_id, booking_id=booking_id, expires_at=expires_at
        )
        try:
            async with self._session.begin_nested():
                self._session.add(reservation)
                await self._session.flush()
        except IntegrityError as exc:
            raise SeatAlreadyReservedError(str(seat_id)) from exc
        return reservation

    async def spending_between(
        self, passenger_id: uuid.UUID, *, start: datetime, end: datetime
    ) -> tuple[int, Decimal, Decimal]:
        """``(trips, amount paid, amount saved)`` for the passenger's paid
        trips departing in ``[start, end)``. Saved is the unshared price less
        the fare paid, for bookings that recorded one."""
        saved = func.greatest(
            func.coalesce(Booking.solo_fare_amount, Booking.fare_amount) - Booking.fare_amount, 0
        )
        row = (
            await self._session.execute(
                select(
                    func.count(Booking.id),
                    # Cash: what was asked for, less than the price when some
                    # of the group weren't there.
                    func.coalesce(func.sum(func.coalesce(Payment.amount, Booking.total_amount)), 0),
                    func.coalesce(func.sum(saved), 0),
                )
                .join(Trip, Trip.id == Booking.trip_id)
                .outerjoin(
                    Payment,
                    and_(
                        Payment.booking_id == Booking.id,
                        Payment.channel == PaymentChannel.CASH,
                    ),
                )
                .where(
                    Booking.passenger_id == passenger_id,
                    Booking.status.in_([BookingStatus.CONFIRMED, BookingStatus.COMPLETED]),
                    Booking.id.not_in(unpaid_cash_bookings()),
                    Trip.scheduled_departure_at >= start,
                    Trip.scheduled_departure_at < end,
                )
            )
        ).one()
        return int(row[0]), Decimal(row[1]), Decimal(row[2])

    async def occupying_seats_for_trips(
        self, trip_ids: Collection[uuid.UUID]
    ) -> dict[uuid.UUID, list[tuple[uuid.UUID | None, uuid.UUID | None, int]]]:
        """Per trip, ``(boards_at, alights_at, seat_count)`` for every booking
        holding seats on it: what the trip's fare is shared between."""
        found: dict[uuid.UUID, list[tuple[uuid.UUID | None, uuid.UUID | None, int]]] = {
            trip_id: [] for trip_id in trip_ids
        }
        if not found:
            return found
        rows = await self._session.execute(
            select(
                Booking.trip_id,
                Booking.origin_stop_id,
                Booking.destination_stop_id,
                Booking.passenger_count,
            ).where(Booking.trip_id.in_(list(found)), booking_aboard(datetime.now(UTC)))
        )
        for row in rows:
            found[row.trip_id].append(
                (row.origin_stop_id, row.destination_stop_id, row.passenger_count)
            )
        return found

    async def list_active_seat_ids_for_trip(self, trip_id: uuid.UUID) -> set[uuid.UUID]:
        """Seats taken on the trip: paid for, or held and not yet lapsed."""
        result = await self._session.execute(
            select(SeatReservation.seat_id).where(
                SeatReservation.trip_id == trip_id, seat_taken(datetime.now(UTC))
            )
        )
        return set(result.scalars().all())

    async def bookings_with_lapsed_holds(
        self, trip_id: uuid.UUID, seat_ids: Collection[uuid.UUID]
    ) -> list[uuid.UUID]:
        """Bookings whose hold on any of ``seat_ids`` has run out but which
        the sweep has not yet marked expired."""
        result = await self._session.execute(
            select(SeatReservation.booking_id)
            .where(
                SeatReservation.trip_id == trip_id,
                SeatReservation.seat_id.in_(list(seat_ids)),
                lapsed_hold(datetime.now(UTC)),
            )
            .distinct()
        )
        return list(result.scalars().all())

    async def list_reservations_for_booking(self, booking_id: uuid.UUID) -> list[SeatReservation]:
        result = await self._session.execute(
            select(SeatReservation).where(SeatReservation.booking_id == booking_id)
        )
        return list(result.scalars().all())

    async def confirm_reservations_for_booking(self, booking_id: uuid.UUID) -> None:
        reservations = await self.list_reservations_for_booking(booking_id)
        now = datetime.now(UTC)
        for reservation in reservations:
            if reservation.status == ReservationStatus.HELD:
                reservation.status = ReservationStatus.CONFIRMED
                reservation.confirmed_at = now
                reservation.expires_at = None
        await self._session.flush()

    async def set_reservation_expiry(self, booking_id: uuid.UUID, expires_at: datetime) -> None:
        for reservation in await self.list_reservations_for_booking(booking_id):
            if reservation.status == ReservationStatus.HELD:
                reservation.expires_at = expires_at
        await self._session.flush()

    async def complete_reservation(self, booking_id: uuid.UUID, seat_id: uuid.UUID) -> None:
        """The passenger in ``seat_id`` got off: the seat is free again."""
        now = datetime.now(UTC)
        for reservation in await self.list_reservations_for_booking(booking_id):
            if reservation.seat_id == seat_id and reservation.status in (
                ReservationStatus.HELD,
                ReservationStatus.CONFIRMED,
            ):
                reservation.status = ReservationStatus.COMPLETED
                reservation.released_at = now
        await self._session.flush()

    async def release_seat(self, booking_id: uuid.UUID, seat_id: uuid.UUID) -> None:
        """One passenger's seat is given up; the booking's others stay."""
        now = datetime.now(UTC)
        for reservation in await self.list_reservations_for_booking(booking_id):
            if reservation.seat_id == seat_id and reservation.status in (
                ReservationStatus.HELD,
                ReservationStatus.CONFIRMED,
            ):
                reservation.status = ReservationStatus.RELEASED
                reservation.released_at = now
        await self._session.flush()

    async def release_reservations_for_booking(
        self, booking_id: uuid.UUID, *, new_status: ReservationStatus
    ) -> None:
        reservations = await self.list_reservations_for_booking(booking_id)
        now = datetime.now(UTC)
        for reservation in reservations:
            if reservation.status in (ReservationStatus.HELD, ReservationStatus.CONFIRMED):
                reservation.status = new_status
                reservation.released_at = now
        await self._session.flush()

    async def list_open_for_trip_for_update(self, trip_id: uuid.UUID) -> list[Booking]:
        """Bookings still holding seats on the trip (awaiting acceptance,
        unpaid, awaiting payment or paid), locked for the caller's
        transaction. One that missed the trip and waits for the next vehicle
        is no longer on it."""
        result = await self._session.execute(
            select(Booking)
            .where(
                Booking.trip_id == trip_id,
                Booking.status.in_(
                    [
                        BookingStatus.AWAITING_ACCEPTANCE,
                        BookingStatus.PENDING,
                        BookingStatus.PAYMENT_PENDING,
                        BookingStatus.CONFIRMED,
                    ]
                ),
                Booking.next_vehicle_since.is_(None),
            )
            .order_by(Booking.created_at)
            .with_for_update()
        )
        return list(result.scalars().all())

    async def unpaid_holds(self, passenger_id: uuid.UUID) -> list[Booking]:
        """The person's bookings holding seats without being paid for."""
        result = await self._session.execute(
            select(Booking)
            .where(
                Booking.passenger_id == passenger_id,
                Booking.status.in_(HOLDING_STATUSES),
                or_(Booking.expires_at.is_(None), Booking.expires_at > datetime.now(UTC)),
            )
            .order_by(Booking.created_at)
        )
        return list(result.scalars().all())

    async def open_for_passenger(self, passenger_id: uuid.UUID) -> list[Booking]:
        """Bookings the passenger still has something to gain or lose from:
        any on a trip that isn't over, and refunds on their way. One left
        confirmed on a trip that ended doesn't count."""
        result = await self._session.execute(
            select(Booking)
            .join(Trip, Trip.id == Booking.trip_id)
            .where(
                Booking.passenger_id == passenger_id,
                or_(
                    Booking.status == BookingStatus.REFUND_PENDING,
                    and_(
                        Booking.status.in_(
                            [
                                BookingStatus.AWAITING_ACCEPTANCE,
                                BookingStatus.PENDING,
                                BookingStatus.PAYMENT_PENDING,
                                BookingStatus.CONFIRMED,
                            ]
                        ),
                        or_(
                            Trip.status.not_in([TripStatus.COMPLETED, TripStatus.CANCELLED]),
                            Booking.next_vehicle_since.is_not(None),
                        ),
                    ),
                ),
            )
            .order_by(Booking.created_at)
        )
        return list(result.scalars().all())

    async def list_confirmed_for_trip(self, trip_id: uuid.UUID) -> list[Booking]:
        """Paid bookings riding on the trip. One that missed it and waits for
        the next vehicle is not: the trip ending must not complete it."""
        result = await self._session.execute(
            select(Booking).where(
                Booking.trip_id == trip_id,
                Booking.status == BookingStatus.CONFIRMED,
                Booking.next_vehicle_since.is_(None),
            )
        )
        return list(result.scalars().all())

    async def list_waiting_for_next_vehicle(self, *, limit: int) -> list[uuid.UUID]:
        """Paid bookings that missed their vehicle and wait for the next, the
        longest wait first. Not locked: the caller locks each, then re-reads
        it."""
        result = await self._session.execute(
            select(Booking.id)
            .where(
                Booking.next_vehicle_since.is_not(None),
                Booking.status == BookingStatus.CONFIRMED,
            )
            .order_by(Booking.next_vehicle_since)
            .limit(limit)
        )
        return list(result.scalars().all())

    async def has_pending_cancellation(self, booking_id: uuid.UUID) -> bool:
        found = await self._session.scalar(
            select(CancellationRequest.id)
            .where(
                CancellationRequest.booking_id == booking_id,
                CancellationRequest.status == CancellationStatus.PENDING,
            )
            .limit(1)
        )
        return found is not None

    async def find_expirable_bookings(self, *, limit: int) -> list[Booking]:
        """Row-locks (``FOR UPDATE SKIP LOCKED``) a batch of expired,
        still-pending bookings so multiple concurrent sweep workers never
        double-process the same booking."""
        now = datetime.now(UTC)
        stmt = (
            select(Booking)
            .where(
                Booking.status.in_([BookingStatus.PENDING, BookingStatus.PAYMENT_PENDING]),
                Booking.expires_at.is_not(None),
                Booking.expires_at < now,
            )
            .limit(limit)
            .with_for_update(skip_locked=True)
        )
        result = await self._session.execute(stmt)
        return list(result.scalars().all())

    # ------------------------------------------------------------------
    # Cancellation requests
    # ------------------------------------------------------------------
    async def create_cancellation_request(
        self,
        *,
        booking_id: uuid.UUID,
        requested_by: uuid.UUID | None,
        reason: str | None,
        status: CancellationStatus,
        refund_eligible: bool,
        decided_by: uuid.UUID | None = None,
        decided_at: datetime | None = None,
        decision_notes: str | None = None,
    ) -> CancellationRequest:
        request = CancellationRequest(
            booking_id=booking_id,
            requested_by=requested_by,
            reason=reason,
            status=status,
            refund_eligible=refund_eligible,
            decided_by=decided_by,
            decided_at=decided_at,
            decision_notes=decision_notes,
        )
        self._session.add(request)
        await self._session.flush()
        return request

    async def get_cancellation_request_for_update(
        self, request_id: uuid.UUID
    ) -> CancellationRequest | None:
        result = await self._session.execute(
            select(CancellationRequest)
            .where(CancellationRequest.id == request_id)
            .with_for_update()
        )
        return result.scalar_one_or_none()

    async def list_cancellation_requests(
        self, *, status: CancellationStatus | None, limit: int, offset: int
    ) -> tuple[list[CancellationRequest], int]:
        stmt = select(CancellationRequest)
        if status is not None:
            stmt = stmt.where(CancellationRequest.status == status)
        count_result = await self._session.execute(
            select(func.count()).select_from(stmt.subquery())
        )
        total = count_result.scalar_one()
        result = await self._session.execute(
            stmt.order_by(CancellationRequest.created_at.desc()).limit(limit).offset(offset)
        )
        return list(result.scalars().all()), total

    async def decide_cancellation_request(
        self,
        request: CancellationRequest,
        *,
        status: CancellationStatus,
        refund_eligible: bool,
        decided_by: uuid.UUID | None,
        decided_at: datetime,
        decision_notes: str | None,
    ) -> None:
        request.status = status
        request.refund_eligible = refund_eligible
        request.decided_by = decided_by
        request.decided_at = decided_at
        request.decision_notes = decision_notes
        await self._session.flush()

    async def user_has_boarding_booking(self, *, user_id: uuid.UUID, trip_id: uuid.UUID) -> bool:
        """``True`` when ``user_id`` holds a confirmed/completed booking on
        ``trip_id`` — the access gate for the driver phone number on
        ``TripDriverResponse``. ``COMPLETED`` keeps the number visible
        until the booking is archived so a just-finished trip still lets
        the passenger call the driver about a lost item."""
        row = await self._session.execute(
            select(Booking.id)
            .where(
                Booking.passenger_id == user_id,
                Booking.trip_id == trip_id,
                Booking.status.in_((BookingStatus.CONFIRMED, BookingStatus.COMPLETED)),
            )
            .limit(1)
        )
        return row.first() is not None

"""Booking lifecycle business logic: concurrency-safe seat reservation,
idempotent creation, cancellation (with a simple MVP refund-eligibility
policy), and the expiration sweep.

Concurrency model (see the module docstring in ``app.models.bookings`` and
``app.repositories.booking_repository`` for the database-level guarantee):
Postgres — via a partial unique index — is the sole authority on seat
ownership. Redis is used only to short-circuit an obviously-taken seat
before a database round trip; every write still goes through the database
constraint, so a Redis outage degrades performance, never correctness.
"""

from __future__ import annotations

import hashlib
import uuid
from collections.abc import Awaitable, Collection, Sequence
from dataclasses import dataclass
from datetime import UTC, date, datetime, timedelta
from decimal import Decimal
from typing import cast

from redis.asyncio import Redis
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.admin_events import announce
from app.core.config import Settings, get_settings
from app.core.exceptions import (
    AccountNotVerifiedError,
    ConflictError,
    IdempotencyConflictError,
    InvalidStateTransitionError,
    NoPickupNearbyError,
    NotFoundError,
    SeatNotAvailableError,
    SeatNotInZoneError,
    StopNotOnRouteError,
)
from app.core.logging import get_logger
from app.core.telemetry import BOOKING_EVENTS_TOTAL, RESERVATION_EXPIRATIONS_TOTAL
from app.models.bookings import (
    Booking,
    BookingPassenger,
    BookingStatus,
    CancellationRequest,
    CancellationStatus,
    ReservationStatus,
)
from app.models.notifications import NotificationTopic
from app.models.payments import Payment, PaymentStatus
from app.models.trips import Trip, TripStatus
from app.repositories.booking_offer_repository import BookingOfferRepository
from app.repositories.booking_repository import BookingRepository, SeatAlreadyReservedError
from app.repositories.payment_repository import PaymentRepository
from app.repositories.route_geometry import (
    PASSED_STOP_TOLERANCE_KM,
    RouteGeometry,
    RouteGeometryRepository,
)
from app.repositories.route_repository import StopRepository
from app.repositories.trip_repository import TripRepository
from app.repositories.trip_view_repository import TripSummary, TripViewRepository
from app.repositories.user_repository import UserRepository
from app.repositories.vehicle_repository import VehicleRepository
from app.schemas.booking import BookingCreateRequest
from app.services.booking_acceptance_service import BookingAcceptanceService
from app.services.cash_service import CashService
from app.services.fare_quote_service import FareQuote, FareQuoteService, QuoteRequest
from app.services.fare_service import FareService
from app.services.no_show_refund import missed_last_vehicle, split_missed
from app.services.notification_service import NotificationService
from app.services.seat_zones import passenger_zone, seats_outside_zone
from app.services.ticket_service import TicketService
from app.services.vehicle_position import latest_position

logger = get_logger(__name__)

_TERMINAL_BOOKING_STATUSES = frozenset(
    {
        BookingStatus.CANCELLED,
        BookingStatus.EXPIRED,
        BookingStatus.COMPLETED,
        # A refund on its way: a second tap, or one just after the system
        # cancelled it, must not make it look as if nothing came back.
        BookingStatus.REFUND_PENDING,
        BookingStatus.REFUNDED,
    }
)


@dataclass(frozen=True, slots=True)
class MonthlySpending:
    month: date
    currency: str
    trips_count: int
    total_spent: Decimal
    average_fare: Decimal
    total_saved: Decimal


# A trip already on the road stays bookable from stops it has not reached;
# see ``BookingService._assert_pickup_ahead``.
_BOOKABLE_TRIP_STATUSES = (TripStatus.SCHEDULED, TripStatus.BOARDING, TripStatus.IN_PROGRESS)


def _held_seats_key(trip_id: uuid.UUID) -> str:
    return f"trip:{trip_id}:held_seats"


@dataclass(frozen=True, slots=True)
class BookingView:
    """A booking with what a booking card shows alongside it."""

    booking: Booking
    passengers: list[BookingPassenger]
    trip: TripSummary | None
    boarding_stop_name: str | None
    alighting_stop_name: str | None
    # The latest attempt to pay for it, if any.
    payment: Payment | None
    # What comes back of it because its last vehicle was missed.
    missed_refund: Decimal | None


class BookingService:
    def __init__(
        self, session: AsyncSession, redis: Redis | None = None, settings: Settings | None = None
    ) -> None:
        self._session = session
        self._redis = redis
        self._settings = settings or get_settings()
        self._bookings = BookingRepository(session)
        self._trips = TripRepository(session)
        self._geometries = RouteGeometryRepository(session)
        self._stops = StopRepository(session)
        self._quotes = FareQuoteService(session, self._settings)
        self._vehicles = VehicleRepository(session)
        self._users = UserRepository(session)
        self._tickets = TicketService(session, self._settings)
        self._notifications = NotificationService(session, self._settings)
        self._offers = BookingOfferRepository(session)
        self._payments = PaymentRepository(session)
        self._cash = CashService(session, self._settings)

    @staticmethod
    def _hash_request(request: BookingCreateRequest) -> str:
        seat_ids = sorted(str(p.seat_id) for p in request.passengers)
        raw = f"{request.trip_id}:{','.join(seat_ids)}"
        return hashlib.sha256(raw.encode("utf-8")).hexdigest()

    async def _resolve_segment(
        self, geometry: RouteGeometry, request: BookingCreateRequest
    ) -> tuple[uuid.UUID | None, uuid.UUID | None]:
        """Where this booking boards and alights, as stops on the trip's route.

        Pickup precedence: a stop the passenger chose by hand, then the
        device's GPS position, then (neither given) the whole route. GPS is
        snapped to the nearest stop *this trip serves* within walking
        distance, so the price is always for a real segment of the route.

        Named stops are checked against the route here because the fare
        engine would otherwise price a stop it cannot place as the whole
        route, charging a full fare without telling anyone why.
        """
        order = geometry.order

        destination = request.destination_stop_id
        if destination is not None and destination not in order:
            raise StopNotOnRouteError(details={"stop_id": str(destination), "role": "destination"})
        alight_at = order[destination] if destination is not None else max(order.values())

        origin: uuid.UUID | None = None
        if request.origin_stop_id is not None:
            origin = request.origin_stop_id
            if origin not in order:
                raise StopNotOnRouteError(details={"stop_id": str(origin), "role": "origin"})
        elif request.pickup_latitude is not None and request.pickup_longitude is not None:
            candidates = await self._stops.find_nearby(
                latitude=request.pickup_latitude,
                longitude=request.pickup_longitude,
                radius_m=self._settings.PICKUP_MAX_WALK_METERS,
                limit=self._settings.PICKUP_NEARBY_LIMIT,
                stop_ids=order.keys(),
            )
            origin = next(
                (
                    stop.id
                    for stop, _ in candidates
                    if order[stop.id] < alight_at and stop.id != destination
                ),
                None,
            )
            if origin is None:
                raise NoPickupNearbyError(
                    "None of this trip's stops is within walking distance of your location.",
                    details={
                        "max_walk_meters": self._settings.PICKUP_MAX_WALK_METERS,
                        "hint": "Choose a pickup stop on this route instead.",
                    },
                )

        if origin is not None and order[origin] >= alight_at:
            raise StopNotOnRouteError(
                "The pickup must come before the destination on this route.",
                details={"origin_stop_id": str(origin), "destination_stop_id": str(destination)},
            )
        return origin, destination

    async def _quote_segment(
        self,
        *,
        trip: Trip,
        geometry: RouteGeometry,
        seats_total: int,
        origin_stop_id: uuid.UUID | None,
        destination_stop_id: uuid.UUID | None,
        seat_count: int,
    ) -> FareQuote:
        """Price the seats on the part of the route this booking rides, the
        same way search results and the fare-quote endpoint do (see
        ``FareQuoteService``)."""
        request = QuoteRequest(
            trip_id=trip.id,
            route_id=trip.route_id,
            full_route_fare=trip.fare_amount,
            seats_total=seats_total,
            origin_stop_id=origin_stop_id,
            destination_stop_id=destination_stop_id,
            seats=seat_count,
        )
        quotes = await self._quotes.quote([request], {trip.route_id: geometry})
        return quotes[trip.id]

    async def _assert_pickup_ahead(
        self, trip: Trip, geometry: RouteGeometry, origin_stop_id: uuid.UUID | None
    ) -> None:
        """A trip already on the road can still be booked from a stop it has
        not reached yet -- the trotro way -- but not from one behind it."""
        if trip.status != TripStatus.IN_PROGRESS:
            return
        if origin_stop_id is None or origin_stop_id == geometry.origin_stop_id:
            raise ConflictError(
                "This vehicle has already left its first stop. Choose a pickup further along "
                "the route.",
                code="PICKUP_ALREADY_PASSED",
            )
        where = await latest_position(self._session, self._redis, self._settings, trip.id)
        if where is None:
            # No position reported yet: nothing says the stop is behind it.
            return
        km = geometry.km_until(origin_stop_id, *where)
        if km is not None and km < -PASSED_STOP_TOLERANCE_KM:
            raise ConflictError(
                "This vehicle has already passed your pickup.",
                code="PICKUP_ALREADY_PASSED",
                details={"stop_id": str(origin_stop_id)},
            )

    async def _refuse_too_many_unpaid(self, passenger_id: uuid.UUID) -> None:
        held = await self._bookings.unpaid_holds(passenger_id)
        limit = self._settings.UNPAID_BOOKINGS_MAX_PER_USER
        if len(held) >= limit:
            raise ConflictError(
                f"You already have {len(held)} bookings waiting to be paid. "
                "Pay for one or cancel it before you book again.",
                code="TOO_MANY_HELD_BOOKINGS",
                details={
                    "limit": limit,
                    "booking_ids": [str(b.id) for b in held],
                    "booking_references": [b.booking_reference for b in held],
                },
            )

    async def create_booking(
        self,
        passenger_id: uuid.UUID,
        request: BookingCreateRequest,
        *,
        idempotency_key: uuid.UUID | None,
    ) -> Booking:
        if self._settings.REQUIRE_VERIFIED_ACCOUNT:
            account = await self._users.get_by_id(passenger_id)
            if account is not None and not account.is_verified:
                raise AccountNotVerifiedError(
                    "Verify your account with the code sent to you before booking."
                )
        request_hash = self._hash_request(request)

        # One at a time per person, so two sent together count each other.
        await self._users.lock(passenger_id)
        if idempotency_key is not None:
            existing = await self._bookings.get_by_idempotency_key(passenger_id, idempotency_key)
            if existing is not None:
                if existing.idempotency_request_hash != request_hash:
                    raise IdempotencyConflictError()
                return existing
        await self._refuse_too_many_unpaid(passenger_id)

        trip = await self._trips.get_by_id(request.trip_id)
        if trip is None:
            raise NotFoundError("Trip not found.")
        bookable = (
            _BOOKABLE_TRIP_STATUSES
            if self._settings.BOOK_MOVING_TRIPS_ENABLED
            else (TripStatus.SCHEDULED, TripStatus.BOARDING)
        )
        if trip.status not in bookable:
            raise ConflictError(
                "This trip is not currently open for booking.", code="TRIP_NOT_BOOKABLE"
            )

        vehicle = await self._trips.get_vehicle_for_trip(trip.id)
        if vehicle is None:
            raise ConflictError("This trip has no vehicle assigned yet.")
        if not await self._vehicles.in_service(vehicle.id):
            raise ConflictError(
                "This vehicle is switched off by its owner, so it takes no new trips or bookings.",
                code="VEHICLE_OUT_OF_SERVICE",
            )
        layout = await self._vehicles.get_seat_layout(vehicle.id)
        if layout is None:
            raise ConflictError("No seat layout has been configured for this trip's vehicle.")
        valid_seats = {s.id: s for s in await self._vehicles.list_seats(layout.id)}

        requested_seat_ids = [p.seat_id for p in request.passengers]
        for seat_id in requested_seat_ids:
            if seat_id not in valid_seats:
                raise NotFoundError(f"Seat {seat_id} does not belong to this trip's vehicle.")

        # A hold that has run out frees its seats at once, whether or not
        # the sweep has been round (on a small server the worker may sleep).
        await self._free_lapsed_holds(trip.id, requested_seat_ids)

        # Redis pre-check: an acceleration/stampede-reduction hint only —
        # a miss here does NOT mean the seat is available (the database
        # constraint below is what actually decides that). A hit is checked
        # against the database before refusing: the set can outlive a hold.
        if self._redis is not None:
            held_key = _held_seats_key(trip.id)
            taken: set[uuid.UUID] | None = None
            for seat_id in requested_seat_ids:
                is_held = await cast(
                    Awaitable[object], self._redis.sismember(held_key, str(seat_id))
                )
                if not is_held:
                    continue
                if taken is None:
                    taken = await self._bookings.list_active_seat_ids_for_trip(trip.id)
                if seat_id in taken:
                    raise SeatNotAvailableError(details={"seat_id": str(seat_id)})
                await cast(Awaitable[object], self._redis.srem(held_key, str(seat_id)))

        # Waiting for the driver to accept it, or (acceptance switched off)
        # for payment: the seats are held as long as that may take.
        needs_acceptance = self._settings.BOOKING_ACCEPTANCE_REQUIRED
        hold_seconds = (
            self._settings.BOOKING_ACCEPT_TIMEOUT_SECONDS
            if needs_acceptance
            else self._settings.SEAT_RESERVATION_HOLD_SECONDS
        )
        expires_at = datetime.now(UTC) + timedelta(seconds=hold_seconds)
        seat_count = len(request.passengers)
        geometry = (await self._geometries.for_routes([trip.route_id]))[trip.route_id]
        origin_stop_id, destination_stop_id = await self._resolve_segment(geometry, request)
        await self._assert_pickup_ahead(trip, geometry, origin_stop_id)
        if self._settings.SEAT_ZONES_ENFORCED:
            zone = passenger_zone(
                geometry,
                origin_stop_id,
                destination_stop_id,
                near_share=self._settings.SEAT_ZONE_NEAR_SHARE,
            )
            outside = seats_outside_zone(
                requested_seat_ids,
                seats=list(valid_seats.values()),
                taken=await self._bookings.list_active_seat_ids_for_trip(trip.id),
                zone=zone,
            )
            if outside:
                raise SeatNotInZoneError(
                    details={
                        "seat_ids": [str(seat_id) for seat_id in outside],
                        "passenger_zone": zone.value,
                    }
                )
        quote = await self._quote_segment(
            trip=trip,
            geometry=geometry,
            seats_total=layout.total_seats,
            origin_stop_id=origin_stop_id,
            destination_stop_id=destination_stop_id,
            seat_count=seat_count,
        )
        fare_amount: Decimal = quote.current * seat_count
        platform_fee = quote.platform_fee
        total_amount: Decimal = quote.total

        booking = await self._bookings.create_booking(
            passenger_id=passenger_id,
            trip_id=trip.id,
            passenger_count=seat_count,
            origin_stop_id=origin_stop_id,
            destination_stop_id=destination_stop_id,
            fare_amount=fare_amount,
            platform_fee=platform_fee,
            platform_fee_in_fare=FareService(self._settings).platform_fee_in_fare(fare_amount),
            total_amount=total_amount,
            solo_fare_amount=quote.solo * seat_count,
            digital_discount=quote.digital_discount,
            expires_at=expires_at,
            idempotency_key=idempotency_key,
            idempotency_request_hash=request_hash,
            status=(
                BookingStatus.AWAITING_ACCEPTANCE if needs_acceptance else BookingStatus.PENDING
            ),
        )
        await self._bookings.record_creation(booking, created_by=passenger_id)

        try:
            for passenger in request.passengers:
                await self._bookings.create_seat_reservation(
                    trip_id=trip.id,
                    seat_id=passenger.seat_id,
                    booking_id=booking.id,
                    expires_at=expires_at,
                )
                await self._bookings.add_passenger(
                    booking_id=booking.id,
                    seat_id=passenger.seat_id,
                    full_name=passenger.full_name,
                    phone_number=passenger.phone_number,
                )
        except SeatAlreadyReservedError as exc:
            # Raising here lets the request-scoped session roll back the
            # *entire* transaction (the booking row included) — all-or-
            # nothing, per the spec's booking-concurrency requirement.
            logger.info("seat_reservation_conflict", trip_id=str(trip.id), seat_id=str(exc))
            raise SeatNotAvailableError(details={"seat_id": str(exc)}) from exc

        if self._redis is not None:
            held_key = _held_seats_key(trip.id)
            for seat_id in requested_seat_ids:
                await cast(Awaitable[object], self._redis.sadd(held_key, str(seat_id)))
            await self._redis.expire(held_key, hold_seconds)

        if needs_acceptance:
            await BookingAcceptanceService(self._session, self._redis, self._settings).open(booking)

        BOOKING_EVENTS_TOTAL.labels(outcome="created").inc()
        announce(
            self._session,
            "booking.created",
            booking_id=booking.id,
            trip_id=trip.id,
            status=booking.status.value,
            seats=len(requested_seat_ids),
        )
        logger.info(
            "booking_created",
            booking_id=str(booking.id),
            trip_id=str(trip.id),
            passenger_id=str(passenger_id),
            seat_count=len(requested_seat_ids),
        )
        return booking

    async def get_booking(
        self, booking_id: uuid.UUID, *, requesting_user_id: uuid.UUID, is_privileged: bool = False
    ) -> Booking:
        booking = await self._bookings.get_by_id(booking_id)
        if booking is None:
            raise NotFoundError("Booking not found.")
        if not is_privileged and booking.passenger_id != requesting_user_id:
            raise NotFoundError("Booking not found.")
        return booking

    async def ride_end_stop(self, booking: Booking) -> uuid.UUID:
        """Where the booking's ride ends or ended: where its passengers got
        off, else the stop it was booked to, else the end of the route."""
        for passenger in await self._bookings.list_passengers(booking.id):
            if passenger.alighted_stop_id is not None:
                return passenger.alighted_stop_id
        if booking.destination_stop_id is not None:
            return booking.destination_stop_id
        trip = await self._trips.get_by_id(booking.trip_id)
        if trip is None:
            raise NotFoundError("Trip not found.")
        geometry = (await self._geometries.for_routes([trip.route_id]))[trip.route_id]
        return geometry.destination_stop_id

    async def list_own_bookings(
        self,
        passenger_id: uuid.UUID,
        *,
        statuses: Collection[BookingStatus] | None = None,
        upcoming: bool | None = None,
        limit: int,
        offset: int,
    ) -> tuple[list[Booking], int]:
        return await self._bookings.list_for_passenger(
            passenger_id, statuses=statuses, upcoming=upcoming, limit=limit, offset=offset
        )

    async def monthly_summary(self, passenger_id: uuid.UUID, month: date) -> MonthlySpending:
        """Trips taken (paid, departing that month), what they cost and what
        sharing saved, for the Trip History card."""
        start = datetime(month.year, month.month, 1, tzinfo=UTC)
        end = datetime(month.year + month.month // 12, month.month % 12 + 1, 1, tzinfo=UTC)
        trips, spent, saved = await self._bookings.spending_between(
            passenger_id, start=start, end=end
        )
        cent = Decimal("0.01")
        average = (spent / trips).quantize(cent) if trips else Decimal("0.00")
        return MonthlySpending(
            month=start.date(),
            currency=self._settings.PAYMENTS_DEFAULT_CURRENCY,
            trips_count=trips,
            total_spent=spent.quantize(cent),
            average_fare=average,
            total_saved=saved.quantize(cent),
        )

    async def describe(self, bookings: Sequence[Booking]) -> list[BookingView]:
        """Passengers, trip summary and boarding/alighting stop names for a
        page of bookings -- four queries however long the page is."""
        passengers = await self._bookings.list_passengers_for_bookings([b.id for b in bookings])
        payments = await self._payments.latest_for_bookings([b.id for b in bookings])
        trips = await TripViewRepository(self._session).summaries_by_ids(
            {b.trip_id for b in bookings}
        )
        stop_ids = {
            stop_id
            for b in bookings
            for stop_id in (b.origin_stop_id, b.destination_stop_id)
            if stop_id is not None
        }
        names = await self._stops.names_by_ids(stop_ids)
        views = []
        for booking in bookings:
            trip = trips.get(booking.trip_id)
            views.append(
                BookingView(
                    booking=booking,
                    passengers=passengers.get(booking.id, []),
                    trip=trip,
                    payment=payments.get(booking.id),
                    missed_refund=await self._missed_refund(booking),
                    boarding_stop_name=(
                        names.get(booking.origin_stop_id)
                        if booking.origin_stop_id is not None
                        else trip.origin_stop_name
                        if trip is not None
                        else None
                    ),
                    alighting_stop_name=(
                        names.get(booking.destination_stop_id)
                        if booking.destination_stop_id is not None
                        else trip.destination_stop_name
                        if trip is not None
                        else None
                    ),
                )
            )
        return views

    async def _missed_refund(self, booking: Booking) -> Decimal | None:
        if not missed_last_vehicle(booking, self._settings):
            return None  # nearly every booking, so no query for those
        payment = await self._payments.latest_paid_for_booking(booking.id)
        if payment is None:
            return None
        if booking.status == BookingStatus.REFUNDED:
            return payment.refunded_amount
        if (
            booking.status in (BookingStatus.CONFIRMED, BookingStatus.REFUND_PENDING)
            and payment.status == PaymentStatus.SUCCESSFUL
        ):
            # What was queued, should the percentage have changed since.
            for request in await self._payments.list_refund_requests_for_payment(payment.id):
                return request.amount
            return split_missed(payment.amount, self._settings).passenger
        return None

    async def list_all_bookings(
        self, *, status: BookingStatus | None, limit: int, offset: int
    ) -> tuple[list[Booking], int]:
        return await self._bookings.list_all(status=status, limit=limit, offset=offset)

    async def get_booking_passengers(self, booking_id: uuid.UUID) -> list[BookingPassenger]:
        return await self._bookings.list_passengers(booking_id)

    # ------------------------------------------------------------------
    # Confirmation — called by Phase 6's payment-success handler, never
    # exposed directly over the API (a client can never self-report
    # "payment succeeded").
    # ------------------------------------------------------------------
    async def confirm_booking(
        self, booking_id: uuid.UUID, *, cash_due: Decimal | None = None
    ) -> Booking:
        """``cash_due``: confirmed on the promise of this much in cash."""
        booking = await self._bookings.get_for_update(booking_id)
        if booking is None:
            raise NotFoundError("Booking not found.")
        if booking.status == BookingStatus.CONFIRMED:
            await self._tickets.issue_tickets_for_booking(booking)  # idempotent, belt-and-braces
            return booking  # idempotent
        if booking.status not in (BookingStatus.PENDING, BookingStatus.PAYMENT_PENDING):
            raise InvalidStateTransitionError(
                f"Cannot confirm a booking in status '{booking.status.value}'."
            )
        await self._bookings.confirm_reservations_for_booking(booking.id)
        await self._bookings.set_status(
            booking,
            new_status=BookingStatus.CONFIRMED,
            changed_by=None,
            reason="Payment verified" if cash_due is None else "To be paid in cash",
        )
        await self._tickets.issue_tickets_for_booking(booking)
        if self._redis is not None:
            await self._redis.delete(_held_seats_key(booking.trip_id))
        await self._notifications.notify(
            booking.passenger_id,
            topic=NotificationTopic.BOOKING_UPDATES,
            title="Booking confirmed",
            body=(
                f"Your booking {booking.booking_reference} is confirmed. Have a safe trip!"
                if cash_due is None
                else f"Your booking {booking.booking_reference} is confirmed. Pay your driver "
                f"GHS {cash_due:.2f} in cash."
            ),
            data={"booking_id": str(booking.id)},
        )
        BOOKING_EVENTS_TOTAL.labels(outcome="confirmed").inc()
        announce(self._session, "booking.confirmed", booking_id=booking.id, trip_id=booking.trip_id)
        logger.info("booking_confirmed", booking_id=str(booking.id))
        return booking

    # ------------------------------------------------------------------
    # Cancellation
    # ------------------------------------------------------------------
    async def cancel_booking(
        self,
        booking_id: uuid.UUID,
        *,
        requesting_user_id: uuid.UUID,
        reason: str | None,
        is_privileged: bool = False,
    ) -> Booking:
        booking = await self._bookings.get_for_update(booking_id)
        if booking is None:
            raise NotFoundError("Booking not found.")
        if not is_privileged and booking.passenger_id != requesting_user_id:
            raise NotFoundError("Booking not found.")
        if booking.status in _TERMINAL_BOOKING_STATUSES:
            raise InvalidStateTransitionError(
                f"A booking in status '{booking.status.value}' cannot be cancelled."
            )

        trip = await self._trips.get_by_id(booking.trip_id)
        trip_not_started = trip is not None and trip.status == TripStatus.SCHEDULED
        was_paid = await self._is_paid(booking)
        # One moved here because nobody was there for its first vehicle was
        # not refunded then, and cancelling now doesn't change that -- unless it
        # missed the last one too: then most of the money comes back
        # (``no_show_refund``).
        refund_eligible = was_paid and (
            missed_last_vehicle(booking, self._settings)
            or (trip_not_started and not booking.no_show_count)
        )

        # MVP cancellation policy: auto-approve while the trip hasn't
        # started; anything after boarding/departure needs admin review --
        # except a booking no driver has accepted yet, which has cost nobody
        # anything, and one that missed its last vehicle and is asked to
        # cancel.
        auto_decide = (
            trip_not_started
            or booking.status == BookingStatus.AWAITING_ACCEPTANCE
            or booking.cancel_by is not None
        )
        now = datetime.now(UTC)
        await self._bookings.create_cancellation_request(
            booking_id=booking.id,
            requested_by=requesting_user_id,
            reason=reason,
            status=CancellationStatus.APPROVED if auto_decide else CancellationStatus.PENDING,
            refund_eligible=refund_eligible,
            decided_by=requesting_user_id if auto_decide else None,
            decided_at=now if auto_decide else None,
        )

        if auto_decide:
            await self._offers.withdraw_pending(booking.id, reason="Cancelled by the passenger")
            await self._bookings.release_reservations_for_booking(
                booking.id, new_status=ReservationStatus.RELEASED
            )
            new_status = (
                BookingStatus.REFUND_PENDING if refund_eligible else BookingStatus.CANCELLED
            )
            await self._bookings.set_status(
                booking, new_status=new_status, changed_by=requesting_user_id, reason=reason
            )
            await self._cash.cancel(booking)
            await self._tickets.revoke_tickets_for_booking(booking.id, reason="Booking cancelled")
            if self._redis is not None:
                await self._redis.delete(_held_seats_key(booking.trip_id))
            BOOKING_EVENTS_TOTAL.labels(outcome="cancelled").inc()
            announce(
                self._session,
                "booking.cancelled",
                booking_id=booking.id,
                trip_id=booking.trip_id,
                status=new_status.value,
                refund_eligible=refund_eligible,
            )
            logger.info(
                "booking_cancelled", booking_id=str(booking.id), refund_eligible=refund_eligible
            )
        else:
            announce(
                self._session,
                "cancellation.requested",
                booking_id=booking.id,
                trip_id=booking.trip_id,
            )
            logger.info("booking_cancellation_pending_review", booking_id=str(booking.id))

        return booking

    async def _is_paid(self, booking: Booking) -> bool:
        """Whether money has come in for it: confirmed, and not on the
        promise of cash still to be handed over."""
        return booking.status == BookingStatus.CONFIRMED and not await self._cash.unpaid(booking.id)

    async def cancel_all_for_trip(
        self, trip_id: uuid.UUID, *, cancelled_by: uuid.UUID | None, reason: str | None
    ) -> list[Booking]:
        """Cancel every booking still holding seats on a trip the operator
        has cancelled; returns them.

        Paid bookings become ``refund_pending`` whatever stage the trip had
        reached: the passenger did nothing wrong. Unpaid ones (and those
        awaiting a mobile money payment) are simply cancelled; a payment that
        succeeds afterwards is refunded on arrival
        (``PaymentService._apply_provider_status``). Every passenger is told.
        """
        bookings = await self._bookings.list_open_for_trip_for_update(trip_id)
        why = reason or "The trip was cancelled by the operator."
        now = datetime.now(UTC)
        for booking in bookings:
            paid = await self._is_paid(booking)
            cash_due = not paid and await self._cash.unpaid(booking.id)
            await self._bookings.create_cancellation_request(
                booking_id=booking.id,
                requested_by=cancelled_by,
                reason=why,
                status=CancellationStatus.APPROVED,
                refund_eligible=paid,
                decided_by=cancelled_by,
                decided_at=now,
            )
            await self._offers.withdraw_pending(booking.id, reason="Trip cancelled")
            await self._bookings.release_reservations_for_booking(
                booking.id, new_status=ReservationStatus.RELEASED
            )
            await self._bookings.set_status(
                booking,
                new_status=BookingStatus.REFUND_PENDING if paid else BookingStatus.CANCELLED,
                changed_by=cancelled_by,
                reason=why,
            )
            await self._cash.cancel(booking)
            await self._tickets.revoke_tickets_for_booking(booking.id, reason="Trip cancelled")
            await self._notifications.notify(
                booking.passenger_id,
                topic=NotificationTopic.BOOKING_UPDATES,
                title="Trip cancelled",
                body=(
                    f"Your trip for booking {booking.booking_reference} was cancelled. "
                    + (
                        "Your payment will be refunded."
                        if paid
                        else "If you already paid the driver in cash, contact support."
                        if cash_due
                        else "You have not been charged."
                    )
                ),
                data={"booking_id": str(booking.id), "trip_id": str(trip_id)},
            )
            BOOKING_EVENTS_TOTAL.labels(outcome="cancelled").inc()
        if bookings and self._redis is not None:
            await self._redis.delete(_held_seats_key(trip_id))
        logger.info("trip_bookings_cancelled", trip_id=str(trip_id), count=len(bookings))
        return bookings

    # ------------------------------------------------------------------
    # Admin review of a post-boarding cancellation request (the ``auto_decide
    # = False`` branch of ``cancel_booking`` above leaves one of these
    # ``PENDING`` for exactly this method to resolve).
    # ------------------------------------------------------------------
    async def review_cancellation_request(
        self,
        request_id: uuid.UUID,
        *,
        reviewer_id: uuid.UUID,
        approve: bool,
        refund_eligible: bool,
        notes: str | None,
    ) -> tuple[CancellationRequest, Booking]:
        request = await self._bookings.get_cancellation_request_for_update(request_id)
        if request is None:
            raise NotFoundError("Cancellation request not found.")
        if request.status != CancellationStatus.PENDING:
            raise InvalidStateTransitionError(
                f"Cannot review a cancellation request in status '{request.status.value}'."
            )

        booking = await self._bookings.get_for_update(request.booking_id)
        if booking is None:
            raise NotFoundError("Booking not found.")
        if approve and booking.status in {
            BookingStatus.CANCELLED,
            BookingStatus.EXPIRED,
            BookingStatus.REFUND_PENDING,
            BookingStatus.REFUNDED,
        }:
            raise InvalidStateTransitionError(
                f"This booking is already '{booking.status.value}': turn the request down."
            )

        now = datetime.now(UTC)
        # A rejected request keeps the booking exactly as it was — the
        # passenger's booking simply was not cancelled.
        # Cash no driver says they were handed leaves nothing to refund,
        # whatever was ticked. One that missed its last vehicle always gets its
        # part back (``no_show_refund``).
        effective_refund_eligible = (
            approve
            and (refund_eligible or missed_last_vehicle(booking, self._settings))
            and not await self._cash.unpaid(booking.id)
        )
        await self._bookings.decide_cancellation_request(
            request,
            status=CancellationStatus.APPROVED if approve else CancellationStatus.REJECTED,
            refund_eligible=effective_refund_eligible,
            decided_by=reviewer_id,
            decided_at=now,
            decision_notes=notes,
        )

        if approve:
            await self._bookings.release_reservations_for_booking(
                booking.id, new_status=ReservationStatus.RELEASED
            )
            new_status = (
                BookingStatus.REFUND_PENDING
                if effective_refund_eligible
                else BookingStatus.CANCELLED
            )
            await self._bookings.set_status(
                booking, new_status=new_status, changed_by=reviewer_id, reason=notes
            )
            await self._cash.cancel(booking)
            await self._tickets.revoke_tickets_for_booking(
                booking.id, reason="Booking cancellation approved"
            )
            if self._redis is not None:
                await self._redis.delete(_held_seats_key(booking.trip_id))
            logger.info(
                "booking_cancellation_approved",
                booking_id=str(booking.id),
                refund_eligible=effective_refund_eligible,
            )
        else:
            logger.info("booking_cancellation_rejected", booking_id=str(booking.id))

        return request, booking

    async def list_cancellation_requests(
        self, *, status: CancellationStatus | None, limit: int, offset: int
    ) -> tuple[list[CancellationRequest], int]:
        return await self._bookings.list_cancellation_requests(
            status=status, limit=limit, offset=offset
        )

    # ------------------------------------------------------------------
    # Expiration sweep (Celery beat)
    # ------------------------------------------------------------------
    async def expire_stale_bookings(self, *, batch_size: int = 100) -> int:
        expired_count = 0
        candidates = await self._bookings.find_expirable_bookings(limit=batch_size)
        for booking in candidates:
            expired_count += await self._expire_hold(booking)
        if expired_count:
            logger.info("bookings_expired", count=expired_count)
        return expired_count

    async def _expire_hold(self, booking: Booking) -> bool:
        """Expire an unpaid booking (held under the caller's row lock) whose
        hold has run out, freeing its seats. False if it no longer needs it."""
        # Re-check under the row lock: another request may have
        # confirmed/cancelled it between the query and now.
        if booking.status not in (BookingStatus.PENDING, BookingStatus.PAYMENT_PENDING):
            return False
        if booking.expires_at is None or booking.expires_at > datetime.now(UTC):
            return False
        await self._bookings.release_reservations_for_booking(
            booking.id, new_status=ReservationStatus.EXPIRED
        )
        await self._bookings.set_status(
            booking,
            new_status=BookingStatus.EXPIRED,
            changed_by=None,
            reason="Reservation hold expired",
        )
        if self._redis is not None:
            await self._redis.delete(_held_seats_key(booking.trip_id))
        RESERVATION_EXPIRATIONS_TOTAL.inc()
        announce(self._session, "booking.expired", booking_id=booking.id, trip_id=booking.trip_id)
        return True

    async def _free_lapsed_holds(self, trip_id: uuid.UUID, seat_ids: list[uuid.UUID]) -> None:
        """Resolve the lapsed holds on ``seat_ids`` the way the background
        tasks would: an unpaid booking expires, and one its driver never
        answered goes to another vehicle (or ends)."""
        for booking_id in await self._bookings.bookings_with_lapsed_holds(trip_id, seat_ids):
            booking = await self._bookings.get_for_update(booking_id)
            if booking is None:
                continue
            if booking.status == BookingStatus.AWAITING_ACCEPTANCE:
                await BookingAcceptanceService(
                    self._session, self._redis, self._settings
                ).handle_unanswered(booking_id)
            else:
                await self._expire_hold(booking)
            logger.info("lapsed_hold_freed", booking_id=str(booking_id), trip_id=str(trip_id))

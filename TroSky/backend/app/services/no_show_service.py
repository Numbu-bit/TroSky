"""The vehicle came and the passenger wasn't there.

The driver (or an admin) marks them, once the vehicle is at their pickup or
past it. Their seat is free from then on and their ticket stops working on
this trip. There is no refund: TroSky's rule is that the ride they paid for
moves to the next vehicle on the same stretch. Only one that missed its last
vehicle gets most of the money back (``no_show_refund``).

* When everyone on the booking missed it, the booking moves to the next
  vehicle that has a driver and seats and reaches the pickup at least
  ``NO_SHOW_MIN_GAP_MINUTES`` from now. It stays paid, at the price paid,
  and the passenger is told which vehicle it is.
* With no such vehicle yet, it waits (``Booking.next_vehicle_since``) and
  ``find_next_vehicle`` keeps looking. After ``NO_SHOW_WAIT_HOURS`` the
  operations team is asked to decide about the money: TroSky could not offer
  the ride.
* A booking is moved ``NO_SHOW_MAX_MOVES`` times at most. Miss the last one
  too and the passenger has ``NO_SHOW_CANCEL_MINUTES`` to cancel
  (``Booking.no_show_cancel_by``); then ``find_next_vehicle`` does it for
  them. Either way ``no_show_refund`` says who gets what part of the money.
* When only some of a group missed it, the others ride on and the booking
  stays with them; the missing passengers lose their seats. A booking to be
  paid in cash then owes only the others' part (``CashService``).
* Cash the driver was handed means somebody was there: the last of that
  booking can't be marked, and rides (or not) on this trip.

A trip cancelled by its driver or by TroSky is not a no-show: it is refunded
as before.
"""

from __future__ import annotations

import uuid
from collections import Counter
from datetime import UTC, datetime, timedelta

from redis.asyncio import Redis
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.admin_events import announce
from app.core.config import Settings, get_settings
from app.core.exceptions import ConflictError, ForbiddenError, NotFoundError
from app.core.logging import get_logger
from app.models.bookings import (
    Booking,
    BookingPassenger,
    BookingStatus,
    CancellationStatus,
    ReservationStatus,
)
from app.models.driver_actions import ActedAs, DriverActionKind
from app.models.notifications import NotificationTopic
from app.models.routes import Stop
from app.models.tickets import TicketStatus
from app.models.trips import Trip, TripStatus
from app.repositories.booking_repository import BookingRepository
from app.repositories.driver_action_repository import DriverActionRepository
from app.repositories.driver_repository import DriverRepository
from app.repositories.payment_repository import PaymentRepository
from app.repositories.route_geometry import RouteGeometryRepository
from app.repositories.ticket_repository import TicketRepository
from app.repositories.trip_repository import TripRepository
from app.services.booking_acceptance_service import BookingAcceptanceService
from app.services.cash_service import CashService
from app.services.no_show_refund import split_missed
from app.services.notification_service import NotificationService
from app.services.payment_service import PaymentService
from app.services.ticket_service import TicketService
from app.services.vehicle_position import (
    has_reached,
    latest_position,
    long_overdue,
    reaches_stop_at,
)

logger = get_logger(__name__)

_ON_THE_ROAD = (TripStatus.IN_PROGRESS, TripStatus.PAUSED)
# Vehicles looked at for one booking, the soonest first.
_CANDIDATES = 50
# A vehicle already on the road left its first stop at most this long ago.
_LONGEST_RIDE = timedelta(hours=12)


class NoShowService:
    def __init__(
        self, session: AsyncSession, redis: Redis | None = None, settings: Settings | None = None
    ) -> None:
        self._session = session
        self._redis = redis
        self._settings = settings or get_settings()
        self._bookings = BookingRepository(session)
        self._trips = TripRepository(session)
        self._drivers = DriverRepository(session)
        self._tickets = TicketRepository(session)
        self._geometries = RouteGeometryRepository(session)
        self._actions = DriverActionRepository(session)
        self._cash = CashService(session, self._settings)
        self._seating = BookingAcceptanceService(session, redis, self._settings)
        self._ticketing = TicketService(session, self._settings)
        self._payments = PaymentRepository(session)
        self._refunds = PaymentService(session, self._settings)
        self._notifications = NotificationService(session, self._settings)

    async def mark(
        self,
        trip_id: uuid.UUID,
        booking_passenger_id: uuid.UUID,
        *,
        actor_id: uuid.UUID,
        as_admin: bool,
    ) -> Booking:
        """This passenger wasn't there. Returns their booking as it is now:
        moved to the next vehicle, waiting for one, out of moves with a few
        minutes to cancel, or (some of the group are aboard, or not marked
        yet) still on this trip."""
        passenger = await self._bookings.get_passenger(booking_passenger_id)
        booking = (
            await self._bookings.get_for_update(passenger.booking_id)
            if passenger is not None
            else None
        )
        trip = await self._trips.get_by_id(trip_id)
        if passenger is None or booking is None or trip is None:
            raise NotFoundError("Passenger not found on this trip.")
        if not as_admin:
            await self._assert_assigned_driver(trip_id, actor_id)
        if booking.trip_id != trip_id:
            if await self._actions.marked_not_there(trip_id, booking.id, passenger.id):
                return booking  # sent again after they were moved
            raise NotFoundError("Passenger not found on this trip.")
        await self._session.refresh(passenger)  # as it is now that the booking is locked
        if passenger.no_show_at is not None:
            return booking  # a second tap
        await self._assert_missed(trip, booking, passenger, as_admin=as_admin)

        others = [
            p
            for p in await self._bookings.list_passengers(booking.id)
            if p.id != passenger.id and p.no_show_at is None
        ]
        if not others and await self._cash.received(booking.id):
            raise ConflictError(
                "The driver said they received this booking's cash, so someone was there. If "
                "nobody paid, the driver has to answer Not paid first.",
                code="CASH_ALREADY_RECEIVED",
            )

        now = datetime.now(UTC)
        passenger.no_show_at = now
        passenger.no_show_by = actor_id
        await self._bookings.release_seat(booking.id, passenger.seat_id)
        ticket = await self._tickets.get_for_passenger(passenger.id)
        if ticket is not None:
            await self._tickets.set_status(
                ticket, new_status=TicketStatus.REVOKED, revoked_reason="Not there at the pickup"
            )
        await self._forget_held_seats(trip_id)
        assignment = await self._trips.get_active_driver_assignment(trip_id)
        await self._actions.record(
            kind=DriverActionKind.PASSENGER_NO_SHOW,
            trip_id=trip_id,
            driver_id=assignment.driver_id if assignment is not None else None,
            acted_as=ActedAs.ADMIN if as_admin else ActedAs.DRIVER,
            actor_id=actor_id,
            booking_id=booking.id,
            details={"passenger_ids": [str(passenger.id)]},
        )
        announce(
            self._session,
            "passenger.no_show",
            trip_id=trip_id,
            booking_id=booking.id,
            by="admin" if as_admin else "driver",
        )
        logger.info(
            "passenger_no_show",
            trip_id=str(trip_id),
            booking_id=str(booking.id),
            as_admin=as_admin,
        )

        everyone = await self._bookings.list_passengers(booking.id)
        there = sum(p.no_show_at is None for p in everyone)
        await self._cash.only_some_there(booking, there=there, of=len(everyone))
        if there:
            return booking  # the others are aboard, or not looked for yet
        booking.no_show_count += 1
        booking.next_vehicle_since = now
        await self._session.flush()
        if await self._bookings.has_pending_cancellation(booking.id):
            await self._tell_deciding(booking)  # so does ``find_next_vehicle``
        elif self._out_of_moves(booking):
            await self._ask_to_cancel(booking, now)
        elif not await self._move(booking, trip):
            await self._tell_waiting(booking)
        return booking

    async def find_next_vehicles(self, *, batch_size: int = 500) -> dict[str, int]:
        """``find_next_vehicle`` for each booking that may need it."""
        counts = Counter(moved=0, given_up=0)
        for booking_id in await self.waiting_bookings(limit=batch_size):
            outcome = await self.find_next_vehicle(booking_id)
            if outcome is not None:
                counts[outcome] += 1
        return dict(counts)

    async def waiting_bookings(self, *, limit: int = 500) -> list[uuid.UUID]:
        return await self._bookings.list_missed(now=datetime.now(UTC), limit=limit)

    def _out_of_moves(self, booking: Booking) -> bool:
        return booking.no_show_count > self._settings.NO_SHOW_MAX_MOVES

    async def find_next_vehicle(self, booking_id: uuid.UUID) -> str | None:
        """Look again for one waiting booking: ``moved``, ``given_up``, or
        None when it goes on waiting. With no moves left it is ``asked`` to
        cancel, and ``cancelled`` once the time for that is over."""
        booking = await self._bookings.get_for_update(booking_id)
        now = datetime.now(UTC)
        if (
            booking is None
            or booking.next_vehicle_since is None
            or booking.status != BookingStatus.CONFIRMED
            or await self._bookings.has_pending_cancellation(booking_id)
        ):
            return None  # it changed meanwhile, or the team is deciding
        if booking.no_show_cancel_by is not None:
            if booking.no_show_cancel_by > now:
                return None
            await self._end(booking)
            return "cancelled"
        if self._out_of_moves(booking):  # the team turned their request down
            await self._ask_to_cancel(booking, now)
            return "asked"
        trip = await self._trips.get_by_id(booking.trip_id)
        if trip is None:
            return None
        if await self._move(booking, trip):
            return "moved"
        waited = now - booking.next_vehicle_since
        if waited > timedelta(hours=self._settings.NO_SHOW_WAIT_HOURS):
            await self._give_up(booking)
            return "given_up"
        return None

    # ------------------------------------------------------------------
    async def _assert_missed(
        self, trip: Trip, booking: Booking, passenger: BookingPassenger, *, as_admin: bool
    ) -> None:
        if trip.status not in _ON_THE_ROAD:
            raise ConflictError(
                "Passengers can only be marked as not there once the trip is on the road.",
                code="TRIP_NOT_ON_THE_ROAD",
            )
        if booking.status != BookingStatus.CONFIRMED:
            raise ConflictError(
                "Only a passenger with a confirmed booking can be marked as not there.",
                code="BOOKING_NOT_PAID",
            )
        ticket = await self._tickets.get_for_passenger(passenger.id)
        if passenger.alighted_at is not None or (
            ticket is not None and ticket.status == TicketStatus.VALIDATED
        ):
            raise ConflictError("This passenger has boarded.", code="PASSENGER_BOARDED")
        geometry = (await self._geometries.for_routes([trip.route_id]))[trip.route_id]
        pickup = booking.origin_stop_id or geometry.origin_stop_id
        now = datetime.now(UTC)
        if pickup == geometry.origin_stop_id:
            # On the road, it has left its first stop; but a driver who left
            # early can't take the seat of someone who still had time.
            if not as_admin and now < trip.scheduled_departure_at:
                raise ConflictError(
                    f"They have until {trip.scheduled_departure_at:%H:%M} to be there.",
                    code="NOT_DEPARTURE_TIME_YET",
                )
            return
        where = await latest_position(self._session, self._redis, self._settings, trip.id)
        if where is not None:
            reached = has_reached(geometry, pickup, where)
        else:
            # Nothing says where it is: the timetable, or the team, decides.
            reached = as_admin or reaches_stop_at(trip, geometry, pickup, now) <= now
        if not reached:
            raise ConflictError(
                "The vehicle hasn't reached this passenger's stop yet.", code="NOT_AT_PICKUP_YET"
            )

    async def _move(self, booking: Booking, missed: Trip) -> bool:
        """Put the booking on the next vehicle, when there is one."""
        geometry = (await self._geometries.for_routes([missed.route_id]))[missed.route_id]
        boards_at = booking.origin_stop_id or geometry.origin_stop_id
        alights_at = booking.destination_stop_id or geometry.destination_stop_id
        in_cash = await self._cash.due(booking.id) is not None
        for trip in await self._next_trips(booking, boards_at, alights_at):
            if in_cash and not await self._cash.driver_takes_cash(trip.id):
                continue
            if await self._seating.seat_on(booking, trip, boards_at, alights_at):
                await self._moved(booking, missed, trip, boards_at)
                return True
        return False

    async def _next_trips(
        self, booking: Booking, boards_at: uuid.UUID, alights_at: uuid.UUID
    ) -> list[Trip]:
        """Trips on the same stretch that reach the pickup late enough for
        them to get there, the soonest first."""
        now = datetime.now(UTC)
        statuses = [TripStatus.SCHEDULED, TripStatus.BOARDING]
        if self._settings.BOOK_MOVING_TRIPS_ENABLED:
            statuses.append(TripStatus.IN_PROGRESS)
        trips, _ = await self._trips.search(
            origin_stop_ids=[boards_at],
            destination_stop_id=alights_at,
            departure_after=now - _LONGEST_RIDE,
            departure_before=now + timedelta(hours=self._settings.NO_SHOW_WAIT_HOURS),
            statuses=statuses,
            limit=_CANDIDATES,
            offset=0,
            with_total=False,
        )
        geometries = await self._geometries.for_routes([trip.route_id for trip in trips])
        earliest = now + timedelta(minutes=self._settings.NO_SHOW_MIN_GAP_MINUTES)
        reaches: list[tuple[datetime, Trip]] = []
        for trip in trips:
            if trip.id == booking.trip_id or long_overdue(trip, now, self._settings):
                continue
            at = reaches_stop_at(trip, geometries[trip.route_id], boards_at, now)
            if at >= earliest:
                reaches.append((at, trip))
        return [trip for _, trip in sorted(reaches, key=lambda pair: pair[0])]

    async def _moved(
        self, booking: Booking, missed: Trip, trip: Trip, boards_at: uuid.UUID
    ) -> None:
        booking.next_vehicle_since = None
        booking.no_show_cancel_by = None
        for passenger in await self._bookings.list_passengers(booking.id):
            passenger.no_show_at = None
            passenger.no_show_by = None
        await self._bookings.confirm_reservations_for_booking(booking.id)
        await self._ticketing.move_tickets(booking, trip)
        await self._bookings.set_status(
            booking,
            new_status=BookingStatus.CONFIRMED,
            changed_by=None,
            reason="Missed the vehicle: moved to the next one",
        )

        vehicle = await self._trips.get_vehicle_for_trip(trip.id)
        stop = await self._session.get(Stop, boards_at)
        pickup = stop.name if stop is not None else "your stop"
        leaves = (
            "already on its way"
            if trip.status == TripStatus.IN_PROGRESS
            else f"leaving on {trip.scheduled_departure_at:%d %b at %H:%M}"
        )
        last_chance = (
            " This is the last time we can move it."
            if booking.no_show_count >= self._settings.NO_SHOW_MAX_MOVES
            else ""
        )
        await self._notifications.notify(
            booking.passenger_id,
            topic=NotificationTopic.BOOKING_UPDATES,
            title="You're on the next vehicle",
            body=(
                f"You weren't at {pickup} when your vehicle came, so booking "
                f"{booking.booking_reference} is now on "
                f"{vehicle.registration_number if vehicle is not None else 'the next vehicle'}, "
                f"{leaves}. {await self._to_pay(booking)}{last_chance}"
            ),
            data={"booking_id": str(booking.id), "trip_id": str(trip.id), "action": "moved"},
        )
        driver = await self._trips.get_driver_for_trip(trip.id)
        if driver is not None:
            seats = booking.passenger_count
            due = await self._cash.due(booking.id)
            collect = f" Collect GHS {due:.2f} in cash." if due is not None else ""
            await self._notifications.notify(
                driver.user_id,
                topic=NotificationTopic.DRIVER_JOBS,
                title="Passenger added to your trip",
                body=(
                    f"{seats} seat{'s' if seats > 1 else ''}, already booked "
                    f"({booking.booking_reference}), boarding at {pickup}. They missed "
                    f"another vehicle.{collect}"
                ),
                data={"trip_id": str(trip.id), "action": "passenger_added"},
            )
        announce(
            self._session,
            "booking.moved",
            booking_id=booking.id,
            from_trip_id=missed.id,
            to_trip_id=trip.id,
            why="nobody was there when the vehicle came",
        )
        logger.info(
            "no_show_booking_moved",
            booking_id=str(booking.id),
            from_trip_id=str(missed.id),
            to_trip_id=str(trip.id),
        )

    async def _to_pay(self, booking: Booking) -> str:
        due = await self._cash.due(booking.id)
        if due is None:
            return "There's nothing more to pay."
        return f"Pay its driver GHS {due:.2f} in cash."

    async def _tell_deciding(self, booking: Booking) -> None:
        await self._notifications.notify(
            booking.passenger_id,
            topic=NotificationTopic.BOOKING_UPDATES,
            title="You missed your vehicle",
            body=(
                f"You weren't there when it came for booking {booking.booking_reference}. "
                "You asked to cancel it, and our team is still deciding. We'll tell you."
            ),
            data={"booking_id": str(booking.id), "action": "awaiting_next_vehicle"},
        )
        announce(self._session, "booking.awaiting_next_vehicle", booking_id=booking.id)

    async def _tell_waiting(self, booking: Booking) -> None:
        await self._notifications.notify(
            booking.passenger_id,
            topic=NotificationTopic.BOOKING_UPDATES,
            title="You missed your vehicle",
            body=(
                f"You weren't there when it came for booking {booking.booking_reference}. "
                "We'll put you on the next vehicle going your way with a free seat, and tell "
                f"you which one. {await self._to_pay(booking)}"
            ),
            data={"booking_id": str(booking.id), "action": "awaiting_next_vehicle"},
        )
        announce(self._session, "booking.awaiting_next_vehicle", booking_id=booking.id)

    async def _ask_to_cancel(self, booking: Booking, now: datetime) -> None:
        minutes = self._settings.NO_SHOW_CANCEL_MINUTES
        booking.no_show_cancel_by = now + timedelta(minutes=minutes)
        await self._session.flush()
        await self._notifications.notify(
            booking.passenger_id,
            topic=NotificationTopic.BOOKING_UPDATES,
            title="Cancel your booking",
            body=(
                f"You missed the last vehicle we could move booking {booking.booking_reference} "
                f"to. Please cancel it by {booking.no_show_cancel_by:%H:%M}, or we cancel it for "
                f"you. {await self._money_back(booking)}"
            ),
            data={"booking_id": str(booking.id), "action": "cancel_by"},
        )
        logger.info("no_show_booking_out_of_moves", booking_id=str(booking.id))

    async def _money_back(self, booking: Booking) -> str:
        if await self._cash.unpaid(booking.id):
            return "There is nothing to pay."
        paid = await self._payments.latest_paid_for_booking(booking.id)
        if paid is None:
            return ""
        back = split_missed(paid.amount, self._settings).passenger
        return f"We refund GHS {back:.2f} of the GHS {paid.amount:.2f} you paid."

    async def _end(self, booking: Booking) -> None:
        money = await self._money_back(booking)
        paid = not await self._cash.unpaid(booking.id)
        await self._bookings.release_reservations_for_booking(
            booking.id, new_status=ReservationStatus.RELEASED
        )
        await self._bookings.set_status(
            booking,
            new_status=BookingStatus.REFUND_PENDING if paid else BookingStatus.CANCELLED,
            changed_by=None,
            reason=f"Missed {booking.no_show_count} vehicle(s) and didn't cancel in time",
        )
        await self._cash.cancel(booking)
        await self._refunds.create_refund_request_for_cancelled_booking(booking, requested_by=None)
        await self._notifications.notify(
            booking.passenger_id,
            topic=NotificationTopic.BOOKING_UPDATES,
            title="Your booking was cancelled",
            body=(
                f"You weren't there when the vehicle came for booking "
                f"{booking.booking_reference}, and there are no moves left. {money} "
                "If this is wrong, tell us from the booking."
            ),
            data={"booking_id": str(booking.id), "action": "ticket_ended"},
        )
        announce(
            self._session,
            "booking.ended_after_no_show",
            booking_id=booking.id,
            trip_id=booking.trip_id,
            misses=booking.no_show_count,
        )
        logger.info("no_show_booking_ended", booking_id=str(booking.id))

    async def _give_up(self, booking: Booking) -> None:
        """No vehicle came in all that time: people decide, not a rule."""
        await self._bookings.create_cancellation_request(
            booking_id=booking.id,
            requested_by=None,
            reason=(
                "Missed the vehicle, and no other vehicle on the same stretch had a seat "
                f"within {self._settings.NO_SHOW_WAIT_HOURS} hours."
            ),
            status=CancellationStatus.PENDING,
            refund_eligible=False,
        )
        # Should the team turn it down, the search goes on from here.
        booking.next_vehicle_since = datetime.now(UTC)
        await self._session.flush()
        await self._notifications.notify(
            booking.passenger_id,
            topic=NotificationTopic.BOOKING_UPDATES,
            title="No other vehicle yet",
            body=(
                f"We haven't found another vehicle for booking {booking.booking_reference}. "
                "Our team is looking at it and will get back to you."
            ),
            data={"booking_id": str(booking.id), "action": "awaiting_next_vehicle"},
        )
        announce(
            self._session,
            "cancellation.requested",
            booking_id=booking.id,
            trip_id=booking.trip_id,
        )

    async def _forget_held_seats(self, trip_id: uuid.UUID) -> None:
        if self._redis is not None:
            await self._redis.delete(f"trip:{trip_id}:held_seats")

    async def _assert_assigned_driver(self, trip_id: uuid.UUID, user_id: uuid.UUID) -> None:
        driver = await self._drivers.get_by_user_id(user_id)
        if driver is None:
            raise ForbiddenError("No driver profile is associated with this account.")
        assignment = await self._trips.get_active_driver_assignment(trip_id)
        if assignment is None or assignment.driver_id != driver.id:
            raise ForbiddenError("You are not the assigned driver for this trip.")

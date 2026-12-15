"""Passengers boarding by scanning the code the driver's phone shows.

The driver's phone fetches a fresh code every ``BOARDING_CODE_ROTATE_SECONDS``
(``GET /driver-trips/{id}/boarding-code``). A passenger scans it and sends it
with their phone's position (``POST /bookings/{id}/board``). Nothing in the
code is trusted beyond its signature; each check below is made on the
server's own records:

1. the booking is the caller's own, and paid (``confirmed``);
2. the code is signed by this server and from the current window or the
   one before (at most two windows old);
3. it names the booking's own trip, and the driver who is still that
   trip's active driver, who is online and not blocked;
4. the trip is boarding, under way or paused, or about to leave;
5. the phone is within ``BOARDING_MAX_DISTANCE_METERS`` of the vehicle,
   whenever the vehicle's last position is fresh enough to judge by;
6. each ticket then boards once, under its row lock, with the same checks
   as a driver's scan (``TicketService``).

The driver's own scan and typed reference stay as the fallback for a
passenger whose phone can't scan.
"""

from __future__ import annotations

import uuid
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings, get_settings
from app.core.exceptions import (
    BoardingCodeError,
    DriverBlockedError,
    DriverOfflineError,
    InvalidStateTransitionError,
    NotFoundError,
    TooFarFromVehicleError,
)
from app.core.logging import get_logger
from app.models.bookings import BookingStatus
from app.models.drivers import ApprovalStatus, Driver
from app.models.tickets import Ticket, TicketStatus
from app.models.trips import Trip, TripStatus
from app.repositories.booking_repository import BookingRepository
from app.repositories.driver_repository import DriverRepository
from app.repositories.ticket_repository import TicketRepository
from app.repositories.trip_repository import TripRepository
from app.services.ticket_service import TicketService
from app.services.tracking_service import TrackingService
from app.services.trip_service import TripService
from app.utilities.boarding_code import (
    BoardingCode,
    current_window,
    decode_boarding_code,
    encode_boarding_code,
    is_current,
    window_ends_at,
)
from app.utilities.geo import haversine_distance_km

logger = get_logger(__name__)

_BOARDABLE = (TripStatus.BOARDING, TripStatus.IN_PROGRESS, TripStatus.PAUSED)


@dataclass(frozen=True)
class IssuedBoardingCode:
    code: str
    expires_at: datetime
    refresh_after_seconds: int


class BoardingService:
    def __init__(
        self,
        session: AsyncSession,
        *,
        trips: TripService,
        tickets: TicketService,
        tracking: TrackingService,
        settings: Settings | None = None,
    ) -> None:
        self._session = session
        self._settings = settings or get_settings()
        self._trip_service = trips
        self._ticket_service = tickets
        self._tracking = tracking
        self._trips = TripRepository(session)
        self._bookings = BookingRepository(session)
        self._drivers = DriverRepository(session)
        self._tickets = TicketRepository(session)

    @property
    def _secret(self) -> str:
        return self._settings.TICKET_QR_SIGNING_SECRET.get_secret_value()

    @property
    def _rotate(self) -> int:
        return self._settings.BOARDING_CODE_ROTATE_SECONDS

    # ------------------------------------------------------------------
    # The driver's side
    # ------------------------------------------------------------------
    async def issue(self, trip_id: uuid.UUID, user_id: uuid.UUID) -> IssuedBoardingCode:
        trip = await self._trips.get_by_id(trip_id)
        if trip is None:
            raise NotFoundError("Trip not found.")
        driver_id = await self._trip_service.assert_is_assigned_driver(trip_id, user_id)
        driver = await self._drivers.get_by_id(driver_id)
        if driver is None or driver.status != ApprovalStatus.APPROVED:
            raise DriverBlockedError()
        if not driver.is_online:
            raise DriverOfflineError("Go online to show your boarding code.")
        self._assert_boarding_open(trip, now=datetime.now(UTC))
        now = datetime.now(UTC)
        window = current_window(now, self._rotate)
        token = encode_boarding_code(BoardingCode(trip_id, driver_id, window), self._secret)
        ends = window_ends_at(window, self._rotate)
        return IssuedBoardingCode(
            code=token,
            # Accepted until the end of the next window.
            expires_at=ends + timedelta(seconds=self._rotate),
            refresh_after_seconds=max(1, int((ends - now).total_seconds())),
        )

    # ------------------------------------------------------------------
    # The passenger's side
    # ------------------------------------------------------------------
    async def board(
        self,
        booking_id: uuid.UUID,
        user_id: uuid.UUID,
        *,
        code: str,
        latitude: float,
        longitude: float,
    ) -> list[Ticket]:
        booking = await self._bookings.get_for_update(booking_id)
        if booking is None or booking.passenger_id != user_id:
            raise NotFoundError("Booking not found.")
        if booking.status != BookingStatus.CONFIRMED:
            raise InvalidStateTransitionError(
                "Only a paid booking can board.", details={"status": booking.status.value}
            )

        now = datetime.now(UTC)
        decoded = decode_boarding_code(code, self._secret)
        if decoded is None:
            raise BoardingCodeError()
        if not is_current(decoded, now, self._rotate):
            raise BoardingCodeError("This boarding code has expired. Scan it again.")
        if decoded.trip_id != booking.trip_id:
            raise BoardingCodeError(
                "This code is for another vehicle. Check you're boarding your own trip.",
                code="WRONG_VEHICLE",
            )

        trip = await self._trips.get_by_id(booking.trip_id)
        assignment = await self._trips.get_active_driver_assignment(booking.trip_id)
        if trip is None or assignment is None or assignment.driver_id != decoded.driver_id:
            raise BoardingCodeError()
        # A shared lock: it waits for, and holds off, set_online's update lock,
        # so boarding and going offline can't pass each other's checks, while
        # passengers boarding with the same driver don't queue for each other.
        driver = await self._session.scalar(
            select(Driver)
            .where(Driver.id == decoded.driver_id)
            .with_for_update(read=True)
            .execution_options(populate_existing=True)
        )
        if driver is None or not driver.is_online or driver.status != ApprovalStatus.APPROVED:
            raise BoardingCodeError()
        self._assert_boarding_open(trip, now=now)
        location_checked = await self._assert_near_vehicle(trip.id, latitude, longitude, now=now)

        tickets = await self._tickets.list_for_booking(booking.id)
        waiting = [t for t in tickets if t.status == TicketStatus.ISSUED]
        if not waiting:
            raise InvalidStateTransitionError("This booking's tickets have already been used.")
        boarded = []
        for ticket in waiting:
            boarded.append(
                await self._ticket_service.board_with_driver_code(
                    ticket.id, trip_id=trip.id, validated_by=user_id
                )
            )
            await self._trip_service.record_ticket_scan(
                trip.id,
                driver_id=decoded.driver_id,
                actor_id=user_id,
                booking_id=booking.id,
                ticket_reference=ticket.ticket_reference,
                via="driver_code",
                location_checked=location_checked,
            )
        logger.info(
            "boarded_with_driver_code",
            booking_id=str(booking.id),
            trip_id=str(trip.id),
            tickets=len(boarded),
            location_checked=location_checked,
        )
        return boarded

    # ------------------------------------------------------------------
    def _assert_boarding_open(self, trip: Trip, *, now: datetime) -> None:
        if trip.status in _BOARDABLE:
            return
        opens = trip.scheduled_departure_at - timedelta(
            minutes=self._settings.BOARDING_OPENS_MINUTES
        )
        if trip.status == TripStatus.SCHEDULED and now >= opens:
            return
        raise InvalidStateTransitionError(
            "Boarding isn't open for this trip.", details={"status": trip.status.value}
        )

    async def _assert_near_vehicle(
        self, trip_id: uuid.UUID, latitude: float, longitude: float, *, now: datetime
    ) -> bool:
        """When the vehicle's position is fresh, the phone must be near it.
        Without a fresh position (the driver's GPS is off or still finding a
        fix), the short life of the code is what stands in for it.

        Advisory, not proof: the phone reports its own position. Returns
        whether the check ran, kept on the scan so unverified boards can be
        reviewed."""
        live = await self._tracking.get_live_location(trip_id)
        if live is None:
            return False
        age = (now - live.recorded_at).total_seconds()
        if age > self._settings.BOARDING_LOCATION_MAX_AGE_SECONDS:
            return False
        meters = 1000 * haversine_distance_km(latitude, longitude, live.latitude, live.longitude)
        if meters > self._settings.BOARDING_MAX_DISTANCE_METERS:
            # Rounded to 50 m: enough to act on, not a tracker.
            raise TooFarFromVehicleError(details={"distance_m": 50 * round(meters / 50)})
        return True

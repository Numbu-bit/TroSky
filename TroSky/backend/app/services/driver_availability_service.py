"""The driver's Online/Offline switch.

Going online needs an approved, unblocked driver. Going offline is refused
while a trip of theirs is boarding, under way or paused, or while anyone
boarded on one of their trips hasn't got off: the server enforces this, so
it holds whatever the app does. Starting a trip turns the switch on.
"""

from __future__ import annotations

import uuid
from datetime import UTC, datetime

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import (
    DriverBlockedError,
    ForbiddenError,
    NotFoundError,
    PassengersOnBoardError,
)
from app.core.logging import get_logger
from app.models.bookings import BookingPassenger
from app.models.drivers import ApprovalStatus, Driver
from app.models.tickets import Ticket, TicketStatus
from app.models.trips import Trip, TripDriverAssignment, TripStatus
from app.repositories.driver_repository import DriverRepository

logger = get_logger(__name__)

# A trip in one of these has its driver at work.
_UNDER_WAY = (TripStatus.BOARDING, TripStatus.IN_PROGRESS, TripStatus.PAUSED)
_OVER = (TripStatus.COMPLETED, TripStatus.CANCELLED)


class DriverAvailabilityService:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session
        self._drivers = DriverRepository(session)

    async def set_online(self, user_id: uuid.UUID, *, online: bool) -> Driver:
        driver = await self._locked_driver(user_id)
        if online:
            if driver.status == ApprovalStatus.SUSPENDED:
                raise DriverBlockedError()
            if driver.status != ApprovalStatus.APPROVED:
                raise ForbiddenError(
                    "Your driver profile isn't approved yet.", code="DRIVER_NOT_APPROVED"
                )
        elif await self.has_work_in_hand(driver.id):
            raise PassengersOnBoardError()
        if driver.is_online != online:
            driver.is_online = online
            driver.online_changed_at = datetime.now(UTC)
            await self._session.flush()
            logger.info("driver_availability_changed", driver_id=str(driver.id), online=online)
        return driver

    async def mark_online(self, driver_id: uuid.UUID) -> None:
        """The driver started a trip: they are working, so online."""
        # Locked as set_online locks it, so a concurrent "go offline" can't
        # leave a running trip with an offline driver.
        driver = await self._session.scalar(
            select(Driver)
            .where(Driver.id == driver_id)
            .with_for_update()
            .execution_options(populate_existing=True)
        )
        if driver is not None and not driver.is_online:
            driver.is_online = True
            driver.online_changed_at = datetime.now(UTC)
            await self._session.flush()

    async def has_work_in_hand(self, driver_id: uuid.UUID) -> bool:
        """A trip of theirs under way, or someone boarded and not off yet."""
        running = await self._session.scalar(
            select(func.count())
            .select_from(TripDriverAssignment)
            .join(Trip, Trip.id == TripDriverAssignment.trip_id)
            .where(
                TripDriverAssignment.driver_id == driver_id,
                TripDriverAssignment.is_active.is_(True),
                Trip.status.in_(_UNDER_WAY),
            )
        )
        if running:
            return True
        aboard = await self._session.scalar(
            select(func.count())
            .select_from(Ticket)
            .join(BookingPassenger, BookingPassenger.id == Ticket.booking_passenger_id)
            .join(Trip, Trip.id == Ticket.trip_id)
            .join(
                TripDriverAssignment,
                (TripDriverAssignment.trip_id == Ticket.trip_id)
                & TripDriverAssignment.is_active.is_(True),
            )
            .where(
                TripDriverAssignment.driver_id == driver_id,
                Ticket.status == TicketStatus.VALIDATED,
                BookingPassenger.alighted_at.is_(None),
                Trip.status.not_in(_OVER),
            )
        )
        return bool(aboard)

    async def _locked_driver(self, user_id: uuid.UUID) -> Driver:
        driver = await self._session.scalar(
            select(Driver).where(Driver.user_id == user_id).with_for_update()
        )
        if driver is None:
            raise NotFoundError("No driver profile exists for this account.")
        return driver

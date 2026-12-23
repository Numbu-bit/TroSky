"""The driver's Online/Offline switch.

Going online needs an approved, unblocked driver. Going offline is refused
while a trip of theirs is boarding, under way or paused, or while anyone
boarded on one of their trips hasn't got off: the server enforces this, so
it holds whatever the app does. Starting a trip turns the switch on, and
signing out of the last device turns it off (``offline_if_signed_out``). So
does silence: a phone that died says nothing, and work must not go to it
(``offline_if_silent``).
"""

from __future__ import annotations

import uuid
from datetime import UTC, datetime, timedelta

from sqlalchemy import exists, func, or_, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import (
    DriverBlockedError,
    ForbiddenError,
    NotFoundError,
    PassengersOnBoardError,
)
from app.core.logging import get_logger
from app.models.bookings import BookingPassenger
from app.models.driver_actions import DriverAction, DriverActionKind
from app.models.drivers import ApprovalStatus, Driver
from app.models.notifications import NotificationTopic
from app.models.tickets import Ticket, TicketStatus
from app.models.trips import Trip, TripDriverAssignment, TripStatus
from app.repositories.driver_repository import DriverRepository
from app.repositories.session_repository import SessionRepository
from app.services.notification_service import NotificationService

logger = get_logger(__name__)

# A trip in one of these has its driver at work.
_UNDER_WAY = (TripStatus.BOARDING, TripStatus.IN_PROGRESS, TripStatus.PAUSED)
# ``last_seen_at`` is written at most this often, not on every call.
_SEEN_STEP = timedelta(minutes=1)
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
            driver.last_seen_at = driver.online_changed_at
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
            driver.last_seen_at = driver.online_changed_at
            await self._session.flush()

    async def offline_if_signed_out(self, user_id: uuid.UUID) -> bool:
        """Take a driver offline once no device of theirs is signed in, so
        work stops going to a phone nobody is signed in on. Call it after
        ending sessions. A driver with work in hand stays online: the trip
        and the people aboard still need them. True when they went offline."""
        driver = await self._session.scalar(
            select(Driver)
            .where(Driver.user_id == user_id)
            .with_for_update()
            .execution_options(populate_existing=True)
        )
        if driver is None or not driver.is_online:
            return False
        if await SessionRepository(self._session).has_signed_in_session(user_id):
            return False
        if await self.has_work_in_hand(driver.id):
            logger.warning("driver_signed_out_with_work_in_hand", driver_id=str(driver.id))
            return False
        driver.is_online = False
        driver.online_changed_at = datetime.now(UTC)
        await self._session.flush()
        logger.info("driver_offline_after_sign_out", driver_id=str(driver.id))
        return True

    async def seen(self, user_id: uuid.UUID) -> None:
        """The driver's app called: it is alive. Written once a minute at
        most, and never waiting for a lock: a later call will do. Nor does it
        hold up rows that only refer to the driver (``key_share``): the
        driver's own tap, saved meanwhile, would deadlock with this call."""
        now = datetime.now(UTC)
        due = (
            select(Driver.id)
            .where(
                Driver.user_id == user_id,
                Driver.is_online.is_(True),
                or_(Driver.last_seen_at.is_(None), Driver.last_seen_at < now - _SEEN_STEP),
            )
            .with_for_update(key_share=True, skip_locked=True)
        )
        driver_id = await self._session.scalar(due)
        if driver_id is not None:
            await self._session.execute(
                update(Driver).where(Driver.id == driver_id).values(last_seen_at=now)
            )

    async def offline_if_silent(self, *, minutes: int, batch_size: int = 500) -> int:
        """Take drivers offline whose app hasn't called for ``minutes`` (0:
        never) and who left a booking request unanswered in that time, and
        tell them. A locked phone stops calling too, but its driver still
        hears of requests: only one that went by says nobody is there. Not
        one with a trip under way or anyone aboard: a trip has its own rules
        for a silent vehicle. Returns how many."""
        if not minutes:
            return 0
        now = datetime.now(UTC)
        last_heard = func.coalesce(Driver.last_seen_at, Driver.online_changed_at)
        silent = await self._session.scalars(
            select(Driver)
            .where(
                Driver.is_online.is_(True),
                or_(last_heard.is_(None), last_heard < now - timedelta(minutes=minutes)),
                exists().where(
                    DriverAction.driver_id == Driver.id,
                    DriverAction.kind == DriverActionKind.BOOKING_UNANSWERED,
                    DriverAction.created_at > func.coalesce(last_heard, now - timedelta(days=1)),
                ),
            )
            .order_by(last_heard.nulls_first())
            .limit(batch_size)
            .with_for_update(key_share=True, skip_locked=True)
        )
        count = 0
        for driver in silent.all():
            if await self.has_work_in_hand(driver.id):
                continue
            driver.is_online = False
            driver.online_changed_at = now
            await self._session.flush()
            await NotificationService(self._session).notify(
                driver.user_id,
                topic=NotificationTopic.DRIVER_JOBS,
                title="You're offline",
                body=(
                    "You missed a booking request and we hadn't heard from your phone for a "
                    "while, so we stopped sending you requests. Go online again when you're "
                    "ready."
                ),
                data={"action": "taken_offline"},
            )
            logger.info("driver_offline_after_silence", driver_id=str(driver.id))
            count += 1
        return count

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

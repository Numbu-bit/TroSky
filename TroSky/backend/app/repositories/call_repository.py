"""Database access for calls between passengers and drivers."""

from __future__ import annotations

import uuid
from collections.abc import Collection
from dataclasses import dataclass
from datetime import datetime

from sqlalchemy import and_, or_, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.bookings import Booking, BookingStatus
from app.models.calls import LIVE_CALL_STATUSES, TripCall
from app.models.drivers import Driver
from app.models.identity import UserProfile
from app.models.trips import Trip, TripDriverAssignment, TripStatus

OPEN_TRIP_STATUSES = (
    TripStatus.SCHEDULED,
    TripStatus.BOARDING,
    TripStatus.IN_PROGRESS,
    TripStatus.PAUSED,
)


class AlreadyInACallError(Exception):
    """One of the two is in a live call (partial unique indexes)."""


@dataclass(frozen=True, slots=True)
class CallParties:
    """The two people a booking puts in touch, and what decides whether
    they may call each other now."""

    booking_id: uuid.UUID
    booking_status: BookingStatus
    trip_id: uuid.UUID
    trip_status: TripStatus
    departs_at: datetime
    passenger_id: uuid.UUID
    driver_user_id: uuid.UUID | None  # None: no driver on the trip yet


class CallRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def parties(self, booking_id: uuid.UUID) -> CallParties | None:
        rows = await self._parties(Booking.id == booking_id)
        return rows[0] if rows else None

    async def parties_on_trip(
        self, trip_id: uuid.UUID, *, passenger_id: uuid.UUID | None = None
    ) -> list[CallParties]:
        """One per booking on the trip, or only ``passenger_id``'s."""
        where = Booking.trip_id == trip_id
        if passenger_id is not None:
            where = and_(where, Booking.passenger_id == passenger_id)
        return await self._parties(where)

    async def parties_of(self, user_id: uuid.UUID, *, limit: int) -> list[CallParties]:
        """The paid bookings on unfinished trips that ``user_id`` is a
        passenger on or drives, the next to leave first."""
        return await self._parties(
            and_(
                or_(Booking.passenger_id == user_id, Driver.user_id == user_id),
                Booking.status == BookingStatus.CONFIRMED,
                Trip.status.in_(OPEN_TRIP_STATUSES),
            ),
            limit=limit,
        )

    async def _parties(self, where: object, *, limit: int | None = None) -> list[CallParties]:
        # Someone who missed the vehicle still points at that trip until the
        # next one is found: they and its driver have nothing left to arrange.
        rows = await self._session.execute(
            select(
                Booking.id,
                Booking.status,
                Trip.id,
                Trip.status,
                Trip.scheduled_departure_at,
                Booking.passenger_id,
                Driver.user_id,
            )
            .join(Trip, Trip.id == Booking.trip_id)
            .outerjoin(
                TripDriverAssignment,
                and_(
                    TripDriverAssignment.trip_id == Trip.id,
                    TripDriverAssignment.is_active.is_(True),
                ),
            )
            .outerjoin(Driver, Driver.id == TripDriverAssignment.driver_id)
            .where(where, Booking.next_vehicle_since.is_(None))  # type: ignore[arg-type]
            .order_by(Trip.scheduled_departure_at)
            .limit(limit)
        )
        return [CallParties(*row) for row in rows]

    async def full_names(self, user_ids: Collection[uuid.UUID]) -> dict[uuid.UUID, str | None]:
        rows = await self._session.execute(
            select(UserProfile.user_id, UserProfile.full_name).where(
                UserProfile.user_id.in_(list(user_ids))
            )
        )
        return {row.user_id: row.full_name for row in rows}

    async def create(self, call: TripCall) -> TripCall:
        try:
            async with self._session.begin_nested():
                self._session.add(call)
                await self._session.flush()
        except IntegrityError as exc:
            raise AlreadyInACallError from exc
        return call

    async def get(self, call_id: uuid.UUID, *, lock: bool = False) -> TripCall | None:
        query = select(TripCall).where(TripCall.id == call_id)
        if lock:
            query = query.with_for_update()
        return (await self._session.execute(query)).scalar_one_or_none()

    async def live_calls_of(
        self, user_ids: Collection[uuid.UUID], *, lock: bool = False
    ) -> list[TripCall]:
        ids = list(user_ids)
        query = (
            select(TripCall)
            .where(
                TripCall.status.in_(LIVE_CALL_STATUSES),
                or_(TripCall.passenger_id.in_(ids), TripCall.driver_user_id.in_(ids)),
            )
            .order_by(TripCall.id)
        )
        if lock:
            query = query.with_for_update()
        return list((await self._session.execute(query)).scalars())

    async def lapsed(self, now: datetime, *, limit: int) -> list[TripCall]:
        """Live calls past their time, skipping any being changed now."""
        rows = await self._session.execute(
            select(TripCall)
            .where(TripCall.status.in_(LIVE_CALL_STATUSES), TripCall.expires_at <= now)
            .limit(limit)
            .with_for_update(skip_locked=True)
        )
        return list(rows.scalars())

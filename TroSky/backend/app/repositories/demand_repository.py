"""The waiting list and route requests."""

from __future__ import annotations

import uuid
from collections.abc import Collection, Sequence
from dataclasses import dataclass
from datetime import date, datetime
from typing import NamedTuple

from sqlalchemy import and_, delete, func, literal, or_, select, tuple_, update
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import aliased

from app.models.bookings import Booking, BookingStatus
from app.models.demand import (
    ACTIVE_WAITING,
    RouteRequest,
    RouteRequestStatus,
    WaitingListEntry,
    WaitingStatus,
)
from app.models.routes import Stop
from app.models.trips import Trip

_TAKEN_UP = (
    BookingStatus.AWAITING_ACCEPTANCE,
    BookingStatus.PENDING,
    BookingStatus.PAYMENT_PENDING,
    BookingStatus.CONFIRMED,
    BookingStatus.COMPLETED,
)


class Stretch(NamedTuple):
    origin_stop_id: uuid.UUID
    destination_stop_id: uuid.UUID
    travel_date: date


@dataclass(frozen=True, slots=True)
class WaitingGroup:
    """Everyone waiting for one stretch on one day."""

    origin_stop_id: uuid.UUID
    origin_stop_name: str
    destination_stop_id: uuid.UUID
    destination_stop_name: str
    travel_date: date
    people: int
    seats: int
    waiting_since: datetime


@dataclass(frozen=True, slots=True)
class RouteRequestGroup:
    pair_key: str
    origin_name: str
    destination_name: str
    status: RouteRequestStatus
    people: int
    first_asked_at: datetime
    last_asked_at: datetime


class WaitingListRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def add(self, entry: WaitingListEntry) -> bool:
        """False when they already wait for this stretch on this day."""
        try:
            async with self._session.begin_nested():
                self._session.add(entry)
                await self._session.flush()
        except IntegrityError as exc:
            if "uq_waiting_list_entries_active" in str(exc.orig):
                return False
            raise
        return True

    async def get_own(self, entry_id: uuid.UUID, user_id: uuid.UUID) -> WaitingListEntry | None:
        result = await self._session.execute(
            select(WaitingListEntry)
            .where(WaitingListEntry.id == entry_id, WaitingListEntry.user_id == user_id)
            .with_for_update()
        )
        return result.scalar_one_or_none()

    async def active_for_user(self, user_id: uuid.UUID) -> list[WaitingListEntry]:
        result = await self._session.scalars(
            select(WaitingListEntry)
            .where(WaitingListEntry.user_id == user_id, WaitingListEntry.status.in_(ACTIVE_WAITING))
            .order_by(WaitingListEntry.wanted_from, WaitingListEntry.created_at)
        )
        return list(result)

    async def ahead_of(self, entry: WaitingListEntry) -> int:
        """How many wait for the same stretch and times, before this one."""
        result = await self._session.execute(
            select(func.count(WaitingListEntry.id)).where(
                WaitingListEntry.status.in_(ACTIVE_WAITING),
                WaitingListEntry.origin_stop_id == entry.origin_stop_id,
                WaitingListEntry.destination_stop_id == entry.destination_stop_id,
                WaitingListEntry.travel_date == entry.travel_date,
                WaitingListEntry.wanted_from < entry.wanted_until,
                WaitingListEntry.wanted_until > entry.wanted_from,
                tuple_(WaitingListEntry.queued_at, WaitingListEntry.id)
                < tuple_(literal(entry.queued_at), literal(entry.id)),
            )
        )
        return result.scalar_one()

    async def stretches(self) -> list[Stretch]:
        """Every stretch and day someone waits for, the longest wait first."""
        key = (
            WaitingListEntry.origin_stop_id,
            WaitingListEntry.destination_stop_id,
            WaitingListEntry.travel_date,
        )
        rows = await self._session.execute(
            select(*key)
            .where(WaitingListEntry.status.in_(ACTIVE_WAITING))
            .group_by(*key)
            .order_by(func.min(WaitingListEntry.queued_at))
        )
        return [Stretch(*row) for row in rows]

    async def queue_for_update(self, stretch: Stretch, *, limit: int) -> list[WaitingListEntry]:
        """One stretch's queue, first come first; one a passenger is leaving
        right now is skipped."""
        result = await self._session.scalars(
            select(WaitingListEntry)
            .where(
                WaitingListEntry.status.in_(ACTIVE_WAITING),
                WaitingListEntry.origin_stop_id == stretch.origin_stop_id,
                WaitingListEntry.destination_stop_id == stretch.destination_stop_id,
                WaitingListEntry.travel_date == stretch.travel_date,
            )
            .order_by(WaitingListEntry.queued_at, WaitingListEntry.id)
            .limit(limit)
            .with_for_update(skip_locked=True)
        )
        return list(result)

    async def seats_promised(
        self, trip_ids: Collection[uuid.UUID], now: datetime
    ) -> dict[uuid.UUID, int]:
        """Seats on each trip that are someone's turn right now, whichever
        stretch of it they want."""
        rows = await self._session.execute(
            select(WaitingListEntry.offered_trip_id, func.sum(WaitingListEntry.seats))
            .where(
                WaitingListEntry.status == WaitingStatus.OFFERED,
                WaitingListEntry.offered_trip_id.in_(list(trip_ids)),
                WaitingListEntry.offer_expires_at > now,
            )
            .group_by(WaitingListEntry.offered_trip_id)
        )
        return {trip_id: seats for trip_id, seats in rows if trip_id is not None}

    async def booked_since(self, entries: Sequence[WaitingListEntry]) -> set[uuid.UUID]:
        """Which of these have booked meanwhile: the trip they were told
        about, or any on the same stretch at the times they wanted."""
        if not entries:
            return set()
        result = await self._session.scalars(
            select(WaitingListEntry.id)
            .join(Booking, Booking.passenger_id == WaitingListEntry.user_id)
            .join(Trip, Trip.id == Booking.trip_id)
            .where(
                WaitingListEntry.id.in_([entry.id for entry in entries]),
                Booking.created_at >= WaitingListEntry.created_at,
                Booking.status.in_(_TAKEN_UP),
                or_(
                    Booking.trip_id == WaitingListEntry.offered_trip_id,
                    and_(
                        Booking.origin_stop_id == WaitingListEntry.origin_stop_id,
                        Booking.destination_stop_id == WaitingListEntry.destination_stop_id,
                        Trip.scheduled_departure_at >= WaitingListEntry.wanted_from,
                        Trip.scheduled_departure_at <= WaitingListEntry.wanted_until,
                    ),
                ),
            )
        )
        return set(result)

    async def groups(self, *, limit: int, offset: int) -> tuple[list[WaitingGroup], int]:
        """Who waits for what, the most seats first."""
        origin, destination = aliased(Stop), aliased(Stop)
        stmt = (
            select(
                WaitingListEntry.origin_stop_id,
                origin.name.label("origin_stop_name"),
                WaitingListEntry.destination_stop_id,
                destination.name.label("destination_stop_name"),
                WaitingListEntry.travel_date,
                func.count(WaitingListEntry.id).label("people"),
                func.sum(WaitingListEntry.seats).label("seats"),
                func.min(WaitingListEntry.created_at).label("waiting_since"),
            )
            .join(origin, origin.id == WaitingListEntry.origin_stop_id)
            .join(destination, destination.id == WaitingListEntry.destination_stop_id)
            .where(WaitingListEntry.status.in_(ACTIVE_WAITING))
            .group_by(
                WaitingListEntry.origin_stop_id,
                origin.name,
                WaitingListEntry.destination_stop_id,
                destination.name,
                WaitingListEntry.travel_date,
            )
        )
        total = await self._session.scalar(select(func.count()).select_from(stmt.subquery()))
        rows = await self._session.execute(
            stmt.order_by(
                func.sum(WaitingListEntry.seats).desc(),
                WaitingListEntry.travel_date,
                origin.name,
            )
            .limit(limit)
            .offset(offset)
        )
        return [WaitingGroup(**row._asdict()) for row in rows], total or 0

    async def delete_all_for_user(self, user_id: uuid.UUID) -> None:
        await self._session.execute(
            delete(WaitingListEntry).where(WaitingListEntry.user_id == user_id)
        )

    async def set_status(self, entry: WaitingListEntry, status: WaitingStatus) -> None:
        entry.status = status
        if status != WaitingStatus.OFFERED:
            entry.offer_expires_at = None
        await self._session.flush()


class RouteRequestRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def ask(
        self,
        *,
        user_id: uuid.UUID,
        origin_name: str,
        destination_name: str,
        pair_key: str,
        note: str | None,
    ) -> RouteRequest:
        """One request a person and pair: asking again updates the note, and
        opens one that was turned down or added before."""
        stmt = (
            insert(RouteRequest)
            .values(
                user_id=user_id,
                origin_name=origin_name,
                destination_name=destination_name,
                pair_key=pair_key,
                note=note,
                status=RouteRequestStatus.OPEN,
            )
            .on_conflict_do_update(
                index_elements=[RouteRequest.user_id, RouteRequest.pair_key],
                set_={"note": note, "status": RouteRequestStatus.OPEN, "updated_at": func.now()},
                where=RouteRequest.status != RouteRequestStatus.PLANNED,
            )
        )
        await self._session.execute(stmt)
        result = await self._session.scalars(
            select(RouteRequest)
            .where(RouteRequest.user_id == user_id, RouteRequest.pair_key == pair_key)
            .execution_options(populate_existing=True)
        )
        return result.one()

    async def list_for_user(self, user_id: uuid.UUID, *, limit: int) -> list[RouteRequest]:
        result = await self._session.scalars(
            select(RouteRequest)
            .where(RouteRequest.user_id == user_id)
            .order_by(RouteRequest.updated_at.desc())
            .limit(limit)
        )
        return list(result)

    async def groups(
        self, *, status: RouteRequestStatus | None, limit: int, offset: int
    ) -> tuple[list[RouteRequestGroup], int]:
        """The rides asked for, by how many people want them."""
        stmt = select(
            RouteRequest.pair_key,
            func.min(RouteRequest.origin_name).label("origin_name"),
            func.min(RouteRequest.destination_name).label("destination_name"),
            RouteRequest.status,
            func.count(RouteRequest.id).label("people"),
            func.min(RouteRequest.created_at).label("first_asked_at"),
            func.max(RouteRequest.updated_at).label("last_asked_at"),
        ).group_by(RouteRequest.pair_key, RouteRequest.status)
        if status is not None:
            stmt = stmt.where(RouteRequest.status == status)
        total = await self._session.scalar(select(func.count()).select_from(stmt.subquery()))
        rows = await self._session.execute(
            stmt.order_by(func.count(RouteRequest.id).desc(), RouteRequest.pair_key)
            .limit(limit)
            .offset(offset)
        )
        return [RouteRequestGroup(**row._asdict()) for row in rows], total or 0

    async def notes(self, pair_key: str, *, limit: int) -> list[str]:
        result = await self._session.scalars(
            select(RouteRequest.note)
            .where(RouteRequest.pair_key == pair_key, RouteRequest.note.is_not(None))
            .order_by(RouteRequest.updated_at.desc())
            .limit(limit)
        )
        return [note for note in result if note]

    async def decide(self, pair_key: str, status: RouteRequestStatus) -> list[RouteRequest]:
        """Set everyone's request for this pair; those that changed."""
        result = await self._session.scalars(
            update(RouteRequest)
            .where(RouteRequest.pair_key == pair_key, RouteRequest.status != status)
            .values(status=status)
            .returning(RouteRequest)
            .execution_options(populate_existing=True)
        )
        return list(result)

    async def exists(self, pair_key: str) -> bool:
        found = await self._session.scalar(
            select(RouteRequest.id).where(RouteRequest.pair_key == pair_key).limit(1)
        )
        return found is not None

    async def delete_all_for_user(self, user_id: uuid.UUID) -> None:
        await self._session.execute(delete(RouteRequest).where(RouteRequest.user_id == user_id))

"""Waiting for a seat when every vehicle on a stretch is full, against a
real Postgres, on the Madina -> Legon -> Circle scenario."""

from __future__ import annotations

import uuid
from datetime import UTC, date, datetime, time, timedelta

import pytest
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import ConflictError, NotFoundError, ValidationAppError
from app.core.redis import get_redis_client
from app.models.bookings import Booking
from app.models.demand import WaitingListEntry, WaitingStatus
from app.models.notifications import Notification
from app.repositories.demand_repository import Stretch, WaitingListRepository
from app.services.booking_service import BookingService
from app.services.waiting_list_service import WaitingListService, WaitingView
from tests.integration.scenarios import TripScenario, another_trip, book, build_trip_scenario

pytestmark = [
    pytest.mark.integration,
    pytest.mark.asyncio,
    pytest.mark.usefixtures("require_redis"),
]

MADINA, LEGON, CIRCLE = 0, 1, 2


def _tomorrow() -> date:
    return datetime.now(UTC).date() + timedelta(days=1)


def _at(hour: int, minute: int = 0) -> datetime:
    return datetime.combine(_tomorrow(), time(hour, minute), tzinfo=UTC)


def _service(session: AsyncSession) -> WaitingListService:
    return WaitingListService(session, get_redis_client())


async def _join(
    session: AsyncSession,
    user_id: uuid.UUID,
    trip: TripScenario,
    *,
    seats: int = 1,
    origin: int = MADINA,
    destination: int = CIRCLE,
    after: time | None = None,
    before: time | None = None,
    on: date | None = None,
) -> WaitingView:
    return await _service(session).join(
        user_id,
        origin_stop_id=trip.stop_ids[origin],
        destination_stop_id=trip.stop_ids[destination],
        travel_date=on or _tomorrow(),
        departure_after=after,
        departure_before=before,
        seats=seats,
    )


async def _run(
    session: AsyncSession, trip: TripScenario, *, origin: int = MADINA, destination: int = CIRCLE
) -> dict[str, int]:
    return await _service(session).offer_free_seats(
        Stretch(trip.stop_ids[origin], trip.stop_ids[destination], _tomorrow())
    )


async def _full(session: AsyncSession, make_user, *, seats: int = 2) -> tuple[TripScenario, list]:
    """A vehicle leaving at 10:00 tomorrow with every seat sold."""
    trip = await build_trip_scenario(session, make_user, departure=_at(10), seats=seats)
    return trip, [
        await book(session, (await make_user()).id, trip, seat=seat) for seat in range(seats)
    ]


async def _free(session: AsyncSession, booking: Booking) -> None:
    assert booking.passenger_id is not None
    await BookingService(session).cancel_booking(
        booking.id, requesting_user_id=booking.passenger_id, reason=None
    )


async def _inbox(session: AsyncSession, user_id: uuid.UUID) -> list[Notification]:
    return list(await session.scalars(select(Notification).where(Notification.user_id == user_id)))


async def _entry(session: AsyncSession, view: WaitingView) -> WaitingListEntry:
    entry = await session.get(WaitingListEntry, view.entry.id)
    assert entry is not None
    return entry


async def test_the_first_in_the_queue_hears_about_the_free_seat(
    db_session: AsyncSession, make_user
) -> None:
    trip, bookings = await _full(db_session, make_user)
    first, second = await make_user(), await make_user()
    mine = await _join(db_session, first.id, trip)
    theirs = await _join(db_session, second.id, trip)
    assert (mine.people_ahead, theirs.people_ahead) == (0, 1)
    assert await _run(db_session, trip) == {"booked": 0, "expired": 0, "offered": 0}

    await _free(db_session, bookings[0])
    assert (await _run(db_session, trip))["offered"] == 1
    # Still the first one's turn: running again tells nobody else.
    assert (await _run(db_session, trip))["offered"] == 0

    [view] = await _service(db_session).list_own(first.id)
    assert view.entry.status == WaitingStatus.OFFERED
    assert view.offered_trip is not None
    assert view.offered_trip.trip_id == trip.trip_id
    [told] = await _inbox(db_session, first.id)
    assert told.title == "A seat is free"
    assert "10:00" in told.body
    assert told.data is not None
    assert told.data["action"] == "seat_free"
    assert await _inbox(db_session, second.id) == []


async def test_a_turn_let_go_passes_to_the_next(db_session: AsyncSession, make_user) -> None:
    trip, bookings = await _full(db_session, make_user)
    first, second = await make_user(), await make_user()
    mine, theirs = await _join(db_session, first.id, trip), await _join(db_session, second.id, trip)
    await _free(db_session, bookings[0])
    await _run(db_session, trip)

    entry = await _entry(db_session, mine)
    entry.offer_expires_at = datetime.now(UTC) - timedelta(seconds=1)
    await db_session.flush()
    assert (await _run(db_session, trip))["offered"] == 1

    assert (entry.status, entry.offers_missed) == (WaitingStatus.WAITING, 1)
    assert (await _entry(db_session, theirs)).status == WaitingStatus.OFFERED
    [view] = await _service(db_session).list_own(first.id)
    assert (view.people_ahead, view.offered_trip) == (1, None)

    # One turn too many ends the wait, without another message.
    entry.status, entry.offers_missed = WaitingStatus.OFFERED, 2
    entry.offer_expires_at = datetime.now(UTC) - timedelta(seconds=1)
    await db_session.flush()
    assert (await _run(db_session, trip))["expired"] == 1
    assert entry.status == WaitingStatus.EXPIRED
    assert len(await _inbox(db_session, first.id)) == 1


async def test_a_group_is_only_told_when_there_is_room_for_all(
    db_session: AsyncSession, make_user
) -> None:
    trip, bookings = await _full(db_session, make_user, seats=3)
    group, single = await make_user(), await make_user()
    big = await _join(db_session, group.id, trip, seats=2)
    small = await _join(db_session, single.id, trip)
    await _free(db_session, bookings[0])
    await _run(db_session, trip)
    assert (await _entry(db_session, big)).status == WaitingStatus.WAITING
    assert (await _entry(db_session, small)).status == WaitingStatus.OFFERED

    # The seat that is the single passenger's turn doesn't count for them.
    await _free(db_session, bookings[1])
    await _run(db_session, trip)
    assert (await _entry(db_session, big)).status == WaitingStatus.WAITING
    await _free(db_session, bookings[2])
    await _run(db_session, trip)
    assert (await _entry(db_session, big)).status == WaitingStatus.OFFERED
    assert (await _inbox(db_session, group.id))[0].title == "2 seats are free"


async def test_a_seat_promised_on_one_stretch_is_not_offered_on_another(
    db_session: AsyncSession, make_user
) -> None:
    trip, bookings = await _full(db_session, make_user)
    first, second = await make_user(), await make_user()
    await _join(db_session, first.id, trip)
    other = await _join(db_session, second.id, trip, origin=LEGON)
    await _free(db_session, bookings[0])
    await _run(db_session, trip)
    assert (await _run(db_session, trip, origin=LEGON))["offered"] == 0
    assert (await _entry(db_session, other)).status == WaitingStatus.WAITING


async def test_only_vehicles_at_the_wanted_hours_count(db_session: AsyncSession, make_user) -> None:
    trip, _ = await _full(db_session, make_user)
    await another_trip(db_session, make_user, trip, departure=_at(15))
    user = await make_user()
    # Room at 15:00, so waiting for "any time" makes no sense...
    with pytest.raises(ConflictError) as room:
        await _join(db_session, user.id, trip)
    assert room.value.code == "SEATS_AVAILABLE"
    # ...but waiting for the morning does.
    await _join(db_session, user.id, trip, before=time(12))
    assert (await _run(db_session, trip))["offered"] == 0


async def test_booking_ends_the_wait(db_session: AsyncSession, make_user) -> None:
    trip, bookings = await _full(db_session, make_user)
    user = await make_user()
    view = await _join(db_session, user.id, trip)
    await _free(db_session, bookings[0])
    await _run(db_session, trip)
    await book(db_session, user.id, trip, seat=0)
    assert (await _run(db_session, trip))["booked"] == 1
    assert (await _entry(db_session, view)).status == WaitingStatus.BOOKED
    assert await _service(db_session).list_own(user.id) == []


async def test_when_the_day_is_over_they_are_told_once(db_session: AsyncSession, make_user) -> None:
    trip, _ = await _full(db_session, make_user)
    user = await make_user()
    entry = await _entry(db_session, await _join(db_session, user.id, trip))
    entry.wanted_from = datetime.now(UTC) - timedelta(hours=2)
    entry.wanted_until = datetime.now(UTC) - timedelta(minutes=1)
    await db_session.flush()
    assert (await _run(db_session, trip))["expired"] == 1
    await _run(db_session, trip)
    [told] = await _inbox(db_session, user.id)
    assert told.title == "No seat came free"


async def test_refusals(db_session: AsyncSession, make_user) -> None:
    trip, _ = await _full(db_session, make_user)
    user = await make_user()
    await _join(db_session, user.id, trip)
    with pytest.raises(ConflictError) as twice:
        await _join(db_session, user.id, trip)
    assert twice.value.code == "ALREADY_WAITING"
    with pytest.raises(ConflictError) as backwards:
        await _join(db_session, user.id, trip, origin=CIRCLE, destination=MADINA)
    assert backwards.value.code == "NO_ROUTE"
    with pytest.raises(ValidationAppError) as past:
        await _join(db_session, user.id, trip, on=_tomorrow() - timedelta(days=2))
    assert past.value.code == "TIME_IS_PAST"
    with pytest.raises(ValidationAppError) as far:
        await _join(db_session, user.id, trip, on=_tomorrow() + timedelta(days=60))
    assert far.value.code == "TOO_FAR_AHEAD"
    for ahead in range(1, 5):
        await _join(db_session, user.id, trip, on=_tomorrow() + timedelta(days=ahead))
    with pytest.raises(ConflictError) as many:
        await _join(db_session, user.id, trip, on=_tomorrow() + timedelta(days=9))
    assert many.value.code == "WAITING_LIST_LIMIT"


async def test_leaving_and_joining_again(db_session: AsyncSession, make_user) -> None:
    trip, _ = await _full(db_session, make_user)
    user, other = await make_user(), await make_user()
    view = await _join(db_session, user.id, trip)
    service = _service(db_session)
    with pytest.raises(NotFoundError):
        await service.leave(other.id, view.entry.id)
    await service.leave(user.id, view.entry.id)
    await service.leave(user.id, view.entry.id)
    assert await service.list_own(user.id) == []
    await _join(db_session, user.id, trip, seats=2)
    groups, _ = await WaitingListRepository(db_session).groups(limit=100, offset=0)
    [group] = [g for g in groups if g.origin_stop_id == trip.stop_ids[MADINA]]
    assert (group.people, group.seats, group.travel_date) == (1, 2, _tomorrow())

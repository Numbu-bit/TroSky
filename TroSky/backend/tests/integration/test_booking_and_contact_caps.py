"""How many unpaid bookings and emergency contacts one person may have."""

from __future__ import annotations

import asyncio
from datetime import UTC, datetime, timedelta

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_session_factory
from app.core.exceptions import ConflictError, ValidationAppError
from app.repositories.user_repository import UserRepository
from app.schemas.user import EmergencyContactCreateRequest, EmergencyContactUpdateRequest
from app.services.booking_service import BookingService
from app.services.user_service import UserService
from tests.integration.scenarios import TripScenario, book, build_trip_scenario

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


async def _trip(session: AsyncSession, make_user) -> TripScenario:
    return await build_trip_scenario(
        session, make_user, departure=datetime.now(UTC) + timedelta(hours=2), seats=5
    )


async def test_a_third_unpaid_booking_is_refused(db_session: AsyncSession, make_user) -> None:
    scenario = await _trip(db_session, make_user)
    passenger = await make_user()
    held = [
        await book(db_session, passenger.id, scenario, seat=seat, confirm=False) for seat in (0, 1)
    ]

    with pytest.raises(ConflictError) as refused:
        await book(db_session, passenger.id, scenario, seat=2, confirm=False)

    assert refused.value.code == "TOO_MANY_HELD_BOOKINGS"
    assert refused.value.details["booking_ids"] == [str(b.id) for b in held]
    # Someone else is not affected, and paying for one makes room.
    await book(db_session, (await make_user()).id, scenario, seat=3, confirm=False)
    await BookingService(db_session).confirm_booking(held[0].id)
    await book(db_session, passenger.id, scenario, seat=2, confirm=False)


async def test_a_hold_that_ran_out_makes_room(db_session: AsyncSession, make_user) -> None:
    scenario = await _trip(db_session, make_user)
    passenger = await make_user()
    for seat in (0, 1):
        held = await book(db_session, passenger.id, scenario, seat=seat, confirm=False)
    held.expires_at = datetime.now(UTC) - timedelta(seconds=1)
    await db_session.flush()

    await book(db_session, passenger.id, scenario, seat=2, confirm=False)


async def test_what_counts_a_persons_things_runs_one_at_a_time(committed_make_user) -> None:
    user_id = (await committed_make_user()).id
    async with get_session_factory()() as first, get_session_factory()() as second:
        await UserRepository(first).lock(user_id)
        waiting = asyncio.create_task(UserRepository(second).lock(user_id))
        await asyncio.sleep(0.2)
        assert not waiting.done()
        await first.commit()
        await asyncio.wait_for(waiting, timeout=5)


def _contact(number: str) -> EmergencyContactCreateRequest:
    return EmergencyContactCreateRequest(name="Esi Mensah", phone_number=number)


async def test_five_emergency_contacts_at_most(db_session: AsyncSession, make_user) -> None:
    users, user = UserService(db_session), await make_user()
    contacts = [
        await users.create_emergency_contact(user.id, _contact(f"024400001{n}")) for n in range(5)
    ]
    assert contacts[0].phone_number == "+233244000010"

    with pytest.raises(ConflictError) as refused:
        await users.create_emergency_contact(user.id, _contact("0244000019"))
    assert refused.value.code == "EMERGENCY_CONTACTS_LIMIT_REACHED"

    await users.delete_emergency_contact(user.id, contacts[0].id)
    await users.create_emergency_contact(user.id, _contact("0244000019"))


@pytest.mark.parametrize("number", ["+447911123456", "12345"])
async def test_only_ghana_numbers(db_session: AsyncSession, make_user, number: str) -> None:
    users, user = UserService(db_session), await make_user()
    with pytest.raises(ValidationAppError):
        await users.create_emergency_contact(user.id, _contact(number))
    contact = await users.create_emergency_contact(user.id, _contact("0244000019"))
    with pytest.raises(ValidationAppError):
        await users.update_emergency_contact(
            user.id, contact.id, EmergencyContactUpdateRequest(phone_number=number)
        )

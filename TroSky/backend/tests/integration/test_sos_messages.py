"""Who hears of an SOS, what it says, and who may raise one."""

from __future__ import annotations

from datetime import UTC, datetime, timedelta

import pytest
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.exceptions import ForbiddenError
from app.models.bookings import BookingStatus
from app.models.notifications import Notification
from app.models.safety import IncidentType
from app.providers.sms.base import SmsSendResult
from app.providers.sms.sandbox import SandboxSmsProvider
from app.repositories.profile_repository import EmergencyContactRepository
from app.services import safety_service
from app.services.safety_service import SafetyService
from app.utilities.share_link import decode_share_token
from tests.integration.scenarios import TripScenario, book, build_trip_scenario

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]

MOTHER, ON_CALL = "+233244000071", "+233244000072"


@pytest.fixture(autouse=True)
def _clear_sandbox():
    SandboxSmsProvider.clear()
    yield
    SandboxSmsProvider.clear()


async def _riding(session: AsyncSession, make_user, *, seats: int = 1):
    scenario = await build_trip_scenario(
        session, make_user, departure=datetime.now(UTC) + timedelta(hours=2)
    )
    passenger = await make_user()
    bookings = [await book(session, passenger.id, scenario, seat=seat) for seat in range(seats)]
    await EmergencyContactRepository(session).create(
        user_id=passenger.id,
        name="Mama",
        phone_number=MOTHER,
        relationship_label="Mother",
        is_primary=True,
    )
    return scenario, passenger, bookings


async def _sos(session: AsyncSession, scenario: TripScenario, user_id):
    return await SafetyService(session).trigger_sos(
        scenario.trip_id,
        triggered_by=user_id,
        latitude=5.6,
        longitude=-0.19,
        share_url=lambda token: f"https://trosky.test/share/{token}",
    )


async def test_the_contacts_learn_who_where_and_in_which_vehicle(
    db_session: AsyncSession, make_user, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setattr(get_settings(), "SOS_ONCALL_PHONE_NUMBERS", f" {ON_CALL}, ")
    scenario, passenger, [booking] = await _riding(db_session, make_user)

    await _sos(db_session, scenario, passenger.id)

    [text] = SandboxSmsProvider.get_sent_messages(MOTHER)
    assert "Test User" in text
    assert scenario.registration_number in text
    assert "https://maps.google.com/?q=5.600000,-0.190000" in text
    token = text.rsplit("/share/", 1)[1]
    link = decode_share_token(token, get_settings().SECRET_KEY.get_secret_value())
    assert link is not None
    assert link.booking_id == booking.id

    # The operations team's phone: the vehicle, but nothing about the person.
    [page] = SandboxSmsProvider.get_sent_messages(ON_CALL)
    assert scenario.registration_number in page
    assert "Test User" not in page

    told = await db_session.scalar(
        select(Notification).where(Notification.user_id == scenario.owner_user_id)
    )
    assert told is not None
    assert scenario.registration_number in told.body
    assert "Test User" not in told.body


async def test_two_bookings_on_one_trip_do_not_stop_an_sos(
    db_session: AsyncSession, make_user
) -> None:
    scenario, passenger, _ = await _riding(db_session, make_user, seats=2)
    assert await _sos(db_session, scenario, passenger.id)
    assert len(SandboxSmsProvider.get_sent_messages(MOTHER)) == 1


async def test_one_phone_that_fails_does_not_stop_the_others(
    db_session: AsyncSession, make_user, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setattr(get_settings(), "SOS_ONCALL_PHONE_NUMBERS", f"{MOTHER},{ON_CALL}")
    reached: list[str] = []

    class Flaky:
        async def send_sms(self, to: str, message: str) -> SmsSendResult:
            if to == MOTHER:
                raise RuntimeError("the network is down")
            reached.append(to)
            return SmsSendResult(success=True, provider_reference=None)

    monkeypatch.setattr(safety_service, "get_sms_provider", lambda settings: Flaky())
    scenario, passenger, _ = await _riding(db_session, make_user)
    assert await _sos(db_session, scenario, passenger.id)
    assert reached == [ON_CALL]


async def test_reports_are_taken_for_a_week_after_the_ride(
    db_session: AsyncSession, make_user
) -> None:
    scenario, passenger, [booking] = await _riding(db_session, make_user)
    booking.status = BookingStatus.COMPLETED
    await db_session.flush()

    async def report() -> None:
        await SafetyService(db_session).report_incident(
            scenario.trip_id,
            reported_by=passenger.id,
            incident_type=IncidentType.SAFETY_CONCERN,
            severity=None,
            description="The driver was on the phone all the way.",
            latitude=None,
            longitude=None,
        )

    await report()
    booking.updated_at = datetime.now(UTC) - timedelta(days=8)
    await db_session.flush()
    with pytest.raises(ForbiddenError):
        await report()

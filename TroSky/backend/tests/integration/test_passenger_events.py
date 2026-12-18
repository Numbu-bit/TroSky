"""What passengers do reaches the admin dashboard as it happens: each action
here announces an event for the admin stream. The stream publishes it once
the transaction commits; ``test_admin_events.py`` covers who receives what.
"""

from __future__ import annotations

import secrets
from datetime import UTC, datetime, timedelta
from typing import Any

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.redis import get_redis_client
from app.models.bookings import BookingStatus
from app.models.trips import Trip, TripStatus
from app.providers.email.sandbox import SandboxEmailProvider
from app.providers.sms.base import SmsSendResult
from app.schemas.auth import RegisterRequest
from app.services.auth_service import AuthService
from app.services.booking_service import BookingService
from tests.integration.scenarios import TripScenario, book, build_trip_scenario

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


def _announced(session: AsyncSession, event_type: str, **match: str) -> list[dict[str, Any]]:
    """The data of each ``event_type`` this session announced whose fields
    include ``match``."""
    return [
        event["data"]
        for event in session.info.get("trosky.admin_events", [])
        if event["type"] == event_type and match.items() <= event["data"].items()
    ]


async def _scenario(session: AsyncSession, make_user) -> TripScenario:
    return await build_trip_scenario(
        session, make_user, departure=datetime.now(UTC) + timedelta(hours=2)
    )


class TestBookings:
    async def test_booked_and_paid(self, db_session: AsyncSession, make_user) -> None:
        scenario = await _scenario(db_session, make_user)
        booking = await book(db_session, (await make_user()).id, scenario, seat=0)

        [created] = _announced(db_session, "booking.created", booking_id=str(booking.id))
        assert created["trip_id"] == str(scenario.trip_id)
        assert created["seats"] == 1
        assert _announced(db_session, "booking.confirmed", booking_id=str(booking.id)) == [
            {"booking_id": str(booking.id), "trip_id": str(scenario.trip_id)}
        ]

    async def test_cancelled_before_the_trip(self, db_session: AsyncSession, make_user) -> None:
        scenario = await _scenario(db_session, make_user)
        passenger = await make_user()
        booking = await book(db_session, passenger.id, scenario, seat=0)

        await BookingService(db_session).cancel_booking(
            booking.id, requesting_user_id=passenger.id, reason="Plans changed"
        )

        [cancelled] = _announced(db_session, "booking.cancelled", booking_id=str(booking.id))
        assert cancelled["status"] == BookingStatus.REFUND_PENDING.value
        assert cancelled["refund_eligible"] is True
        assert _announced(db_session, "cancellation.requested") == []

    async def test_a_cancellation_after_boarding_waits_for_review(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario = await _scenario(db_session, make_user)
        passenger = await make_user()
        booking = await book(db_session, passenger.id, scenario, seat=0)
        trip = await db_session.get(Trip, scenario.trip_id)
        assert trip is not None
        trip.status = TripStatus.BOARDING
        await db_session.flush()

        await BookingService(db_session).cancel_booking(
            booking.id, requesting_user_id=passenger.id, reason="Wrong bus"
        )

        assert _announced(db_session, "cancellation.requested", booking_id=str(booking.id))
        assert _announced(db_session, "booking.cancelled", booking_id=str(booking.id)) == []

    async def test_an_unpaid_hold_that_runs_out(self, db_session: AsyncSession, make_user) -> None:
        scenario = await _scenario(db_session, make_user)
        booking = await book(db_session, (await make_user()).id, scenario, seat=0, confirm=False)
        booking.expires_at = datetime.now(UTC) - timedelta(seconds=1)
        await db_session.flush()

        # The sweep may also expire holds that earlier tests left to lapse.
        await BookingService(db_session).expire_stale_bookings()

        assert _announced(db_session, "booking.expired", booking_id=str(booking.id)) == [
            {"booking_id": str(booking.id), "trip_id": str(scenario.trip_id)}
        ]


class TestSignUp:
    async def test_a_new_account(
        self, db_session: AsyncSession, seeded_roles: dict[str, object], require_redis: None
    ) -> None:
        class Recorder:
            async def send_sms(self, to: str, message: str) -> SmsSendResult:
                return SmsSendResult(success=True, provider_reference="recorded")

        user, _ = await AuthService(
            db_session, get_redis_client(), Recorder(), SandboxEmailProvider()
        ).register(
            RegisterRequest(
                phone_number=f"024{secrets.randbelow(10**7):07d}",
                password="Str0ng-Passw0rd!",
                full_name="Ama Mensah",
            )
        )

        assert _announced(db_session, "account.created", user_id=str(user.id)) == [
            {"user_id": str(user.id), "role": "passenger"}
        ]

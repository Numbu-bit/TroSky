"""A driver's account: job notifications no switch silences, deleting the
account (refused while earnings or passengers wait on them), and signing
out taking them offline.

Uses the two-trip world of test_booking_acceptance_api (Madina -> Legon ->
Circle, each trip with its own driver and 4-seat minibus).
"""

from __future__ import annotations

import uuid
from datetime import UTC, datetime, timedelta
from decimal import Decimal

import pytest
from httpx import AsyncClient
from sqlalchemy import select

from app.core.config import get_settings
from app.core.database import get_session_factory
from app.core.exceptions import ConflictError
from app.models.bookings import BookingOffer, OfferStatus
from app.models.drivers import Driver, DriverAssignment
from app.models.identity import DeviceRegistration
from app.models.notifications import Notification, NotificationTopic
from app.models.payments import WalletReferenceType
from app.models.trips import AssignmentResponse, TripDriverAssignment
from app.providers.payments.base import PaymentChannel
from app.services.trip_service import TripService
from app.services.wallet_service import WalletService
from app.services.withdrawal_service import WithdrawalService
from tests.api.test_booking_acceptance_api import (
    CIRCLE,
    MADINA,
    PASSWORD,
    World,
    _book,
    _driver,
    _login,
    _passenger,
    _world,
)
from tests.integration.scenarios import fleet_service

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


@pytest.fixture(autouse=True)
def _acceptance_on(monkeypatch: pytest.MonkeyPatch) -> None:
    # Bookings wait for the driver's answer, so drivers get booking requests.
    monkeypatch.setattr(get_settings(), "BOOKING_ACCEPTANCE_REQUIRED", True)


@pytest.fixture
async def world(seed_identity_data: None, require_redis: None) -> World:
    return await _world(datetime.now(UTC) + timedelta(hours=2))


@pytest.fixture
async def soon(seed_identity_data: None, require_redis: None) -> World:
    """Departing in ten minutes: the trip can start."""
    return await _world(datetime.now(UTC) + timedelta(minutes=10))


async def _online(client: AsyncClient, headers: dict[str, str], online: bool = True) -> None:
    response = await client.put(
        "/api/v1/drivers/me/availability", headers=headers, json={"online": online}
    )
    assert response.status_code == 200, response.text


async def _is_online(driver_id: uuid.UUID) -> bool:
    async with get_session_factory()() as session:
        driver = await session.get(Driver, driver_id)
        assert driver is not None
        return driver.is_online


async def _delete(client: AsyncClient, headers: dict[str, str]):
    return await client.request(
        "DELETE", "/api/v1/users/me", headers=headers, json={"password": PASSWORD}
    )


async def _credit(user_id: uuid.UUID, amount: str) -> None:
    async with get_session_factory()() as session:
        await WalletService(session).credit(
            user_id,
            amount=Decimal(amount),
            reference_type=WalletReferenceType.TRIP_EARNING,
            reference_id=None,
            description="Test earnings",
        )
        await session.commit()


class TestDriverJobNotifications:
    async def test_the_bookings_switch_does_not_silence_a_drivers_requests(
        self, client: AsyncClient, world: World
    ) -> None:
        driver = await _driver(client, world, world.first)
        switched_off = await client.patch(
            "/api/v1/users/me/notification-preferences",
            headers=driver,
            json={"booking_updates_enabled": False},
        )
        assert switched_off.status_code == 200, switched_off.text
        passenger = await _passenger(client)
        await _book(client, passenger, world, origin=MADINA, destination=CIRCLE)

        async with get_session_factory()() as session:
            request = await session.scalar(
                select(Notification).where(
                    Notification.user_id == world.first.driver_user_id,
                    Notification.data["action"].astext == "booking_request",
                )
            )
        assert request is not None
        assert request.topic == NotificationTopic.DRIVER_JOBS
        assert request.channel_results["push"] != "skipped_opted_out"


class TestDeletingADriverAccount:
    async def test_refused_while_the_wallet_has_money_to_withdraw(
        self, client: AsyncClient, world: World
    ) -> None:
        await _credit(world.first.driver_user_id, "25.00")
        refused = await _delete(client, await _driver(client, world, world.first))
        assert refused.status_code == 409, refused.text
        error = refused.json()["error"]
        assert error["code"] == "DRIVER_HAS_BALANCE"
        assert "Withdraw your earnings" in error["message"]
        assert error["details"]["balance"] == "25.00"

    async def test_too_little_to_withdraw_sends_them_to_the_team(
        self, client: AsyncClient, world: World
    ) -> None:
        await _credit(world.first.driver_user_id, "4.50")
        refused = await _delete(client, await _driver(client, world, world.first))
        assert refused.status_code == 409, refused.text
        assert refused.json()["error"]["code"] == "DRIVER_HAS_BALANCE"
        assert "Contact the TroSky team" in refused.json()["error"]["message"]

    async def test_refused_while_a_withdrawal_is_not_paid_out(
        self, client: AsyncClient, world: World
    ) -> None:
        user_id = world.first.driver_user_id
        await _credit(user_id, "30.00")
        async with get_session_factory()() as session:
            withdrawals = WithdrawalService(session)
            withdrawal = await withdrawals.request_withdrawal(
                user_id,
                amount=Decimal("30.00"),
                channel=PaymentChannel.MTN_MOMO,
                destination_phone_number="+233241234567",
            )
            # Approved: the wallet is empty, the money not sent yet.
            await withdrawals.approve(
                withdrawal.id, reviewer_id=world.first.owner_user_id, notes=None
            )
            await session.commit()
        refused = await _delete(client, await _driver(client, world, world.first))
        assert refused.status_code == 409, refused.text
        error = refused.json()["error"]
        assert error["code"] == "DRIVER_HAS_BALANCE"
        assert "not been paid out" in error["message"]
        assert error["details"] == {"balance": "0.00", "pending_withdrawals": "30.00"}

    async def test_refused_with_an_accepted_trip_still_to_run(
        self, client: AsyncClient, world: World
    ) -> None:
        driver = await _driver(client, world, world.first)
        accepted = await client.post(
            f"/api/v1/driver-trips/{world.first.trip_id}/accept", headers=driver
        )
        assert accepted.status_code == 200, accepted.text
        refused = await _delete(client, driver)
        assert refused.status_code == 409, refused.text
        assert refused.json()["error"]["code"] == "DRIVER_ON_TRIP"
        assert refused.json()["error"]["details"]["trip_ids"] == [str(world.first.trip_id)]

    async def test_refused_during_a_trip(self, client: AsyncClient, soon: World) -> None:
        driver = await _driver(client, soon, soon.first)
        started = await client.post(
            f"/api/v1/driver-trips/{soon.first.trip_id}/start", headers=driver
        )
        assert started.status_code == 200, started.text
        refused = await _delete(client, driver)
        assert refused.status_code == 409, refused.text
        assert refused.json()["error"]["code"] == "DRIVER_ON_TRIP"

    async def test_a_wrong_password_is_checked_first(
        self, client: AsyncClient, world: World
    ) -> None:
        await _credit(world.first.driver_user_id, "25.00")
        wrong = await client.request(
            "DELETE",
            "/api/v1/users/me",
            headers=await _driver(client, world, world.first),
            json={"password": "Wr0ngPassword"},
        )
        assert wrong.status_code == 401, wrong.text

    async def test_otherwise_the_driver_stops_working_and_the_account_goes(
        self, client: AsyncClient, world: World
    ) -> None:
        trip = world.first
        driver = await _driver(client, world, trip)
        await _online(client, driver)
        device = await client.post(
            "/api/v1/users/me/devices",
            headers=driver,
            json={"device_id": "driver-phone", "platform": "android", "push_token": "tok-1"},
        )
        assert device.status_code == 201, device.text
        async with get_session_factory()() as session:
            await fleet_service(session).assign_driver(
                trip.owner_user_id, trip.vehicle_id, trip.driver_id
            )
            await session.commit()
        # A booking waiting for this driver's answer; the trip isn't accepted.
        passenger = await _passenger(client)
        booking = await _book(client, passenger, world, origin=MADINA, destination=CIRCLE)

        deleted = await _delete(client, driver)
        assert deleted.status_code == 200, deleted.text

        now = datetime.now(UTC)
        async with get_session_factory()() as session:
            assert (await session.get(Driver, trip.driver_id)).is_online is False
            on_trip = await session.scalar(
                select(TripDriverAssignment).where(
                    TripDriverAssignment.trip_id == trip.trip_id,
                    TripDriverAssignment.driver_id == trip.driver_id,
                )
            )
            assert on_trip.is_active is False
            assert on_trip.response == AssignmentResponse.DECLINED
            assert on_trip.response_reason == "The driver deleted their account."
            vehicle = await session.scalar(
                select(DriverAssignment).where(DriverAssignment.driver_id == trip.driver_id)
            )
            assert vehicle.is_active is False
            offer = await session.scalar(
                select(BookingOffer).where(BookingOffer.booking_id == uuid.UUID(booking["id"]))
            )
            # Due at once: the next sweep moves it to another vehicle.
            assert offer.status == OfferStatus.PENDING
            assert offer.expires_at <= now
            phone = await session.scalar(
                select(DeviceRegistration).where(DeviceRegistration.user_id == trip.driver_user_id)
            )
            assert phone.is_active is False
            assert phone.push_token is None

            # Nobody can give them work again.
            with pytest.raises(ConflictError) as again:
                await TripService(session).assign_driver(
                    trip.trip_id, trip.driver_id, assigned_by=None
                )
            assert again.value.code == "DRIVER_ACCOUNT_DELETED"
            with pytest.raises(ConflictError) as vehicle_again:
                await fleet_service(session).assign_driver(
                    trip.owner_user_id, trip.vehicle_id, trip.driver_id
                )
            assert vehicle_again.value.code == "DRIVER_ACCOUNT_DELETED"

        assert (await client.get("/api/v1/users/me", headers=driver)).status_code == 401


class TestSigningOutTakesADriverOffline:
    async def test_only_when_no_other_device_is_signed_in(
        self, client: AsyncClient, world: World
    ) -> None:
        phone = await _driver(client, world, world.first)
        tablet = await _driver(client, world, world.first)
        await _online(client, phone)

        assert (await client.post("/api/v1/auth/logout", headers=tablet)).status_code == 204
        assert await _is_online(world.first.driver_id) is True  # still signed in on the phone

        assert (await client.post("/api/v1/auth/logout", headers=phone)).status_code == 204
        assert await _is_online(world.first.driver_id) is False

    async def test_signing_out_another_device_keeps_this_one_working(
        self, client: AsyncClient, world: World
    ) -> None:
        phone = await _driver(client, world, world.first)
        lost = await _driver(client, world, world.first)
        await _online(client, phone)
        sessions = (await client.get("/api/v1/auth/sessions", headers=phone)).json()
        other = next(s for s in sessions if not s["is_current"])

        revoked = await client.delete(f"/api/v1/auth/sessions/{other['id']}", headers=phone)
        assert revoked.status_code == 204, revoked.text
        assert await _is_online(world.first.driver_id) is True
        assert (await client.get("/api/v1/users/me", headers=lost)).status_code == 401

        assert (await client.post("/api/v1/auth/logout-all", headers=phone)).status_code == 204
        assert await _is_online(world.first.driver_id) is False

    async def test_a_driver_on_a_trip_stays_online(self, client: AsyncClient, soon: World) -> None:
        driver = await _driver(client, soon, soon.first)
        started = await client.post(
            f"/api/v1/driver-trips/{soon.first.trip_id}/start", headers=driver
        )
        assert started.status_code == 200, started.text

        assert (await client.post("/api/v1/auth/logout", headers=driver)).status_code == 204
        assert await _is_online(soon.first.driver_id) is True

    async def test_someone_else_signing_out_changes_nothing(
        self, client: AsyncClient, world: World
    ) -> None:
        driver = await _login(client, world.phones[world.first.driver_user_id])
        await _online(client, driver)
        passenger = await _passenger(client)
        other_driver = await _driver(client, world, world.second)
        for headers in (passenger, other_driver):
            assert (await client.post("/api/v1/auth/logout", headers=headers)).status_code == 204
        assert await _is_online(world.first.driver_id) is True

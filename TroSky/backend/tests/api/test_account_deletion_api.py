"""Deleting an account that isn't a driver's: refused while a booking, a
refund or money is waiting, what is deleted at once, and what the hourly
job erases later. A driver's own checks are in test_driver_account_api."""

from __future__ import annotations

import uuid
from datetime import UTC, datetime, timedelta
from decimal import Decimal

import pytest
from httpx import AsyncClient
from sqlalchemy import func, select, update

from app.core.config import get_settings
from app.core.database import get_session_factory
from app.models.bookings import Booking, BookingStatus
from app.models.demand import RouteRequest
from app.models.identity import EmergencyContact, FavouritePlace, User, UserProfile
from app.models.payments import PaymentMethod, WalletReferenceType
from app.models.trips import Trip, TripStatus
from app.providers.payments.base import PaymentChannel
from app.providers.storage.sandbox import SandboxStorageProvider
from app.repositories.user_repository import ERASED_PHONE_PREFIX
from app.services.wallet_service import WalletService
from app.services.withdrawal_service import WithdrawalService
from app.workers.tasks.accounts import _erase_deleted_accounts_async
from tests.api.test_booking_acceptance_api import PASSWORD, World, _book, _passenger, _world

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


@pytest.fixture
async def world(seed_identity_data: None, require_redis: None) -> World:
    return await _world(datetime.now(UTC) + timedelta(hours=2))


@pytest.fixture
async def passenger(
    client: AsyncClient, seed_identity_data: None, require_redis: None
) -> dict[str, str]:
    return await _passenger(client)


async def _id(client: AsyncClient, headers: dict[str, str]) -> uuid.UUID:
    return uuid.UUID((await client.get("/api/v1/users/me", headers=headers)).json()["id"])


async def _delete(client: AsyncClient, headers: dict[str, str]):
    return await client.request(
        "DELETE", "/api/v1/users/me", headers=headers, json={"password": PASSWORD}
    )


async def _credit(user_id: uuid.UUID, amount: str) -> None:
    async with get_session_factory()() as session:
        await WalletService(session).credit(
            user_id,
            amount=Decimal(amount),
            reference_type=WalletReferenceType.WALLET_TOPUP,
            reference_id=None,
            description="Test money",
        )
        await session.commit()


async def _set_booking(booking_id: str, status: BookingStatus) -> None:
    async with get_session_factory()() as session:
        await session.execute(
            update(Booking).where(Booking.id == uuid.UUID(booking_id)).values(status=status)
        )
        await session.commit()


class TestRefused:
    @pytest.mark.parametrize(
        "status",
        [
            BookingStatus.AWAITING_ACCEPTANCE,
            BookingStatus.PENDING,
            BookingStatus.PAYMENT_PENDING,
            BookingStatus.CONFIRMED,
            BookingStatus.REFUND_PENDING,
        ],
    )
    async def test_with_a_booking_still_open(
        self, client: AsyncClient, world: World, status: BookingStatus
    ) -> None:
        headers = await _passenger(client)
        booking = await _book(client, headers, world)
        await _set_booking(booking["id"], status)
        refused = await _delete(client, headers)
        assert refused.status_code == 409, refused.text
        error = refused.json()["error"]
        assert error["code"] == "ACCOUNT_HAS_BOOKINGS"
        assert error["details"]["booking_references"] == [booking["booking_reference"]]
        # Nothing changed: still signed in.
        assert (await client.get("/api/v1/users/me", headers=headers)).status_code == 200

    async def test_with_money_in_the_wallet(
        self, client: AsyncClient, passenger: dict[str, str]
    ) -> None:
        await _credit(await _id(client, passenger), "3.50")
        refused = await _delete(client, passenger)
        assert refused.status_code == 409, refused.text
        error = refused.json()["error"]
        assert error["code"] == "ACCOUNT_HAS_BALANCE"
        assert error["details"] == {"balance": "3.50", "pending_withdrawals": "0.00"}
        assert "GHS 3.50" in error["message"]

    async def test_with_a_withdrawal_not_paid_out(
        self, client: AsyncClient, passenger: dict[str, str]
    ) -> None:
        user_id = await _id(client, passenger)
        admin_id = await _id(client, await _passenger(client))
        await _credit(user_id, "20.00")
        async with get_session_factory()() as session:
            withdrawals = WithdrawalService(session)
            withdrawal = await withdrawals.request_withdrawal(
                user_id,
                amount=Decimal("20.00"),
                channel=PaymentChannel.MTN_MOMO,
                destination_phone_number="+233241234567",
            )
            await withdrawals.approve(withdrawal.id, reviewer_id=admin_id, notes=None)
            await session.commit()
        refused = await _delete(client, passenger)
        assert refused.status_code == 409, refused.text
        assert refused.json()["error"]["code"] == "ACCOUNT_HAS_BALANCE"
        assert "not been paid out" in refused.json()["error"]["message"]


class TestAllowed:
    @pytest.mark.parametrize(
        ("booking", "trip"),
        [
            (BookingStatus.CANCELLED, TripStatus.SCHEDULED),
            (BookingStatus.REFUNDED, TripStatus.CANCELLED),
            (BookingStatus.COMPLETED, TripStatus.COMPLETED),
            # Never marked off the bus, on a trip that ended.
            (BookingStatus.CONFIRMED, TripStatus.COMPLETED),
        ],
    )
    async def test_with_only_finished_bookings(
        self, client: AsyncClient, world: World, booking: BookingStatus, trip: TripStatus
    ) -> None:
        headers = await _passenger(client)
        booked = await _book(client, headers, world)
        await _set_booking(booked["id"], booking)
        async with get_session_factory()() as session:
            await session.execute(
                update(Trip).where(Trip.id == world.first.trip_id).values(status=trip)
            )
            await session.commit()
        deleted = await _delete(client, headers)
        assert deleted.status_code == 200, deleted.text

    async def test_what_was_saved_goes_at_once(
        self, client: AsyncClient, passenger: dict[str, str]
    ) -> None:
        user_id = await _id(client, passenger)
        for path, body in (
            ("emergency-contacts", {"name": "Ama", "phone_number": "0244000093"}),
            ("favourite-places", {"kind": "home", "latitude": 5.6, "longitude": -0.19}),
            ("payment-methods", {"channel": "mtn_momo", "phone_number": "0244000001"}),
        ):
            saved = await client.post(f"/api/v1/users/me/{path}", headers=passenger, json=body)
            assert saved.status_code == 201, (path, saved.text)
        asked = await client.post(
            "/api/v1/route-requests",
            headers=passenger,
            json={"origin_name": "Aburi", "destination_name": "Tema"},
        )
        assert asked.status_code == 200, asked.text
        assert (await _delete(client, passenger)).status_code == 200
        async with get_session_factory()() as session:
            for model in (EmergencyContact, FavouritePlace, PaymentMethod, RouteRequest):
                left = await session.scalar(
                    select(func.count()).select_from(model).where(model.user_id == user_id)
                )
                assert left == 0, model.__name__


class _StorageThatCannotDelete(SandboxStorageProvider):
    async def delete_object(self, key: str) -> None:
        raise RuntimeError("storage is down")


async def _account(user_id: uuid.UUID) -> tuple[User, UserProfile]:
    async with get_session_factory()() as session:
        row = (
            await session.execute(
                select(User, UserProfile)
                .join(UserProfile, UserProfile.user_id == User.id)
                .where(User.id == user_id)
            )
        ).one()
        return row[0], row[1]


class TestErasing:
    async def _deleted(
        self, client: AsyncClient, headers: dict[str, str], *, days_ago: int
    ) -> uuid.UUID:
        user_id = await _id(client, headers)
        assert (await _delete(client, headers)).status_code == 200
        async with get_session_factory()() as session:
            await session.execute(
                update(User)
                .where(User.id == user_id)
                .values(deleted_at=datetime.now(UTC) - timedelta(days=days_ago))
            )
            await session.execute(
                update(UserProfile)
                .where(UserProfile.user_id == user_id)
                .values(avatar_storage_key=f"avatars/{user_id}/me.jpg")
            )
            await session.commit()
        return user_id

    async def test_the_photo_goes_and_the_name_stays_until_a_period_is_set(
        self, client: AsyncClient, passenger: dict[str, str]
    ) -> None:
        user_id = await self._deleted(client, passenger, days_ago=400)
        before, _ = await _account(user_id)
        # Storage down: the key stays, for the next run.
        await _erase_deleted_accounts_async(_StorageThatCannotDelete())
        assert (await _account(user_id))[1].avatar_storage_key is not None
        await _erase_deleted_accounts_async(SandboxStorageProvider())
        user, profile = await _account(user_id)
        assert profile.avatar_storage_key is None
        assert user.phone_number == before.phone_number

    async def test_erased_once_the_period_is_over(
        self, client: AsyncClient, passenger: dict[str, str], monkeypatch: pytest.MonkeyPatch
    ) -> None:
        monkeypatch.setattr(get_settings(), "ACCOUNT_ERASE_AFTER_DAYS", 30)
        old = await self._deleted(client, passenger, days_ago=31)
        recent = await self._deleted(client, await _passenger(client), days_ago=29)
        still_here = await _id(client, await _passenger(client))

        await _erase_deleted_accounts_async(SandboxStorageProvider())

        user, profile = await _account(old)
        assert user.phone_number.startswith(ERASED_PHONE_PREFIX)
        assert (user.email, user.password_hash) == (None, "!")
        assert profile.full_name == "Deleted account"
        for kept in (recent, still_here):
            assert (await _account(kept))[0].phone_number.startswith("+233")
        # A second run finds nothing more to do for it.
        again = await _erase_deleted_accounts_async(SandboxStorageProvider())
        assert again["erased"] == 0

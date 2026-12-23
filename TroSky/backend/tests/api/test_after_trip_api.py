"""HTTP checks for receipts and for writing back to support on a report."""

from __future__ import annotations

import uuid
from datetime import UTC, datetime, timedelta
from decimal import Decimal

import pytest
from httpx import AsyncClient
from sqlalchemy import select

from app.core.database import get_session_factory
from app.core.permissions import SystemRole
from app.models.identity import User
from app.models.payments import WalletReferenceType
from app.providers.payments.base import PaymentChannel
from app.services.payment_service import PaymentService
from app.services.wallet_service import WalletService
from tests.api.test_admin_dashboard_api import _committed_user, _login
from tests.integration.scenarios import book, build_trip_scenario
from tests.phones import international_phone

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


@pytest.fixture
async def passenger_phone(seed_identity_data: None, require_redis: None) -> str:
    return await _committed_user(SystemRole.PASSENGER)


async def _booking(phone: str, *, paid: bool) -> uuid.UUID:
    async with get_session_factory()() as session:

        async def make_user(**_: object) -> User:
            user = User(phone_number=international_phone(), password_hash="x")
            session.add(user)
            await session.flush()
            return user

        owner = await session.scalar(select(User).where(User.phone_number == phone))
        assert owner is not None
        scenario = await build_trip_scenario(
            session, make_user, departure=datetime.now(UTC) + timedelta(hours=2)
        )
        booking = await book(session, owner.id, scenario, seat=0, confirm=False)
        if paid:
            await WalletService(session).credit(
                owner.id,
                amount=Decimal("50.00"),
                reference_type=WalletReferenceType.WALLET_TOPUP,
                reference_id=None,
                description="Test top-up",
            )
            await PaymentService(session).pay_for_booking(
                owner.id,
                booking.id,
                channel=PaymentChannel.WALLET,
                payer_phone=None,
                idempotency_key=None,
            )
        await session.commit()
        return booking.id


async def test_a_receipt_is_a_pdf_for_its_passenger_only(
    client: AsyncClient, passenger_phone: str
) -> None:
    booking_id = await _booking(passenger_phone, paid=True)
    url = f"/api/v1/bookings/{booking_id}/receipt"
    mine = await _login(client, passenger_phone)

    response = await client.get(url, headers=mine)
    assert response.status_code == 200, response.text
    assert response.headers["content-type"] == "application/pdf"
    assert response.headers["content-disposition"].startswith('attachment; filename="TroSky-')
    assert "no-store" in response.headers["cache-control"]
    assert response.content.startswith(b"%PDF-")

    assert (await client.get(url)).status_code == 401
    other = await _login(client, await _committed_user(SystemRole.PASSENGER))
    assert (await client.get(url, headers=other)).status_code == 404


async def test_no_receipt_before_payment(client: AsyncClient, passenger_phone: str) -> None:
    booking_id = await _booking(passenger_phone, paid=False)
    headers = await _login(client, passenger_phone)
    response = await client.get(f"/api/v1/bookings/{booking_id}/receipt", headers=headers)
    assert response.status_code == 409
    assert response.json()["error"]["code"] == "BOOKING_NOT_PAID"


async def test_a_lost_item_report_and_a_reply(client: AsyncClient, passenger_phone: str) -> None:
    mine = await _login(client, passenger_phone)
    admin = await _login(client, await _committed_user(SystemRole.ADMIN))
    filed = await client.post(
        "/api/v1/complaints",
        headers=mine,
        json={"category": "lost_item", "subject": "Phone", "description": "Left on the bus."},
    )
    assert filed.status_code == 201, filed.text
    report = filed.json()["id"]
    notes_url = f"/api/v1/admin/complaints/{report}/notes"
    asked = await client.post(
        notes_url, headers=admin, json={"kind": "message", "body": "What make is it?"}
    )
    assert asked.status_code == 201, asked.text

    url = f"/api/v1/complaints/{report}/messages"
    replied = await client.post(url, headers=mine, json={"body": "A blue Tecno."})
    assert replied.status_code == 201, replied.text
    assert replied.json()["from_support"] is False

    conversation = (await client.get(url, headers=mine)).json()
    assert [(m["from_support"], m["body"]) for m in conversation] == [
        (True, "What make is it?"),
        (False, "A blue Tecno."),
    ]
    detail = await client.get(f"/api/v1/admin/complaints/{report}", headers=admin)
    assert [n["kind"] for n in detail.json()["notes"]] == ["message", "reply"]
    # An admin can't write as the passenger.
    forged = await client.post(notes_url, headers=admin, json={"kind": "reply", "body": "Hi"})
    assert forged.status_code == 422
    assert (await client.post(url, headers=mine, json={"body": ""})).status_code == 422

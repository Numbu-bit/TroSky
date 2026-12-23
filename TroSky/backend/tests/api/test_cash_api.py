"""Paying the driver in cash, over HTTP: what each way to pay costs, choosing
cash, and the driver's answer. The scenario is test_frontend_round2_api's: a
fare of GHS 8.00 for the whole route."""

from __future__ import annotations

import uuid
from decimal import Decimal

import pytest
from httpx import AsyncClient

from app.core.config import get_settings
from app.core.database import get_session_factory
from app.models.trips import Trip, TripStatus
from tests.api.test_frontend_round2_api import (  # noqa: F401 -- `world` is a fixture
    World,
    _book,
    _login,
    _passenger,
    world,
)

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


@pytest.fixture(autouse=True)
def _discount(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setattr(get_settings(), "DIGITAL_DISCOUNT_PERCENT", Decimal("5"))


async def _pay(client: AsyncClient, headers: dict[str, str], booking_id: str):
    return await client.post(
        f"/api/v1/bookings/{booking_id}/pay", headers=headers, json={"channel": "cash"}
    )


async def test_cash_from_the_price_to_the_drivers_answer(
    client: AsyncClient,
    world: World,  # noqa: F811
) -> None:
    passenger = await _passenger(client)
    booking = await _book(client, passenger, world)
    total, discount = Decimal(booking["total_amount"]), Decimal(booking["digital_discount"])
    assert discount == (Decimal(booking["fare_amount"]) * 5 / 100).quantize(Decimal("0.01"))
    assert booking["discount_amount"] == "0.00"

    options = await client.get(
        f"/api/v1/bookings/{booking['id']}/payment-options", headers=passenger
    )
    assert options.status_code == 200, options.text
    assert options.json() == {
        "currency": "GHS",
        "digital_discount": str(discount),
        "digital_total": str(total - discount),
        "cash": {"available": True, "code": None, "reason": None, "total": str(total)},
    }

    paid = await _pay(client, passenger, booking["id"])
    assert paid.status_code in (200, 201), paid.text
    assert (paid.json()["status"], paid.json()["amount"]) == ("pending", str(total))
    after = (await client.get(f"/api/v1/bookings/{booking['id']}", headers=passenger)).json()
    assert (after["status"], after["payment_channel"], after["payment_status"]) == (
        "confirmed",
        "cash",
        "pending",
    )
    assert after["total_amount"] == str(total)

    driver = await _login(client, world.driver_phone)
    trip_url = f"/api/v1/driver-trips/{world.scenario.trip_id}"
    url = f"{trip_url}/bookings/{booking['id']}/cash"
    early = await client.post(url, headers=driver, json={"received": True})
    assert (early.status_code, early.json()["error"]["code"]) == (409, "TRIP_NOT_BOARDING")

    async with get_session_factory()() as session:
        trip = await session.get_one(Trip, world.scenario.trip_id)
        trip.status = TripStatus.BOARDING
        await session.commit()
    answer = await client.post(url, headers=driver, json={"received": True})
    assert answer.status_code == 200, answer.text
    assert answer.json() == {"booking_id": booking["id"], "amount": str(total), "received": True}
    [entry] = (await client.get(f"{trip_url}/passengers", headers=driver)).json()
    assert (entry["booking_id"], entry["cash_amount"], entry["cash_status"]) == (
        booking["id"],
        str(total),
        "received",
    )

    # Only the trip's driver answers, with a yes or a no.
    assert (await client.post(url, json={"received": True})).status_code == 401
    assert (await client.post(url, headers=passenger, json={"received": True})).status_code == 403
    assert (await client.post(url, headers=driver, json={})).status_code == 422
    unknown = f"{trip_url}/bookings/{uuid.uuid4()}/cash"
    assert (await client.post(unknown, headers=driver, json={"received": True})).status_code == 404


async def test_a_strangers_booking_is_not_found(
    client: AsyncClient,
    world: World,  # noqa: F811
) -> None:
    booking = await _book(client, await _passenger(client), world)
    stranger = await _passenger(client)
    options = await client.get(
        f"/api/v1/bookings/{booking['id']}/payment-options", headers=stranger
    )
    assert options.status_code == 404
    assert (await _pay(client, stranger, booking["id"])).status_code == 404
    signed_out = await client.get(f"/api/v1/bookings/{booking['id']}/payment-options")
    assert signed_out.status_code == 401


async def test_one_open_cash_booking_at_a_time(
    client: AsyncClient,
    world: World,  # noqa: F811
) -> None:
    passenger = await _passenger(client)
    first = await _book(client, passenger, world)
    second = await _book(client, passenger, world, seat=1)
    assert (await _pay(client, passenger, first["id"])).status_code in (200, 201)
    refused = await _pay(client, passenger, second["id"])
    assert (refused.status_code, refused.json()["error"]["code"]) == (409, "CASH_ALREADY_OPEN")
    options = await client.get(
        f"/api/v1/bookings/{second['id']}/payment-options", headers=passenger
    )
    assert options.json()["cash"]["available"] is False
    assert options.json()["cash"]["code"] == "CASH_ALREADY_OPEN"

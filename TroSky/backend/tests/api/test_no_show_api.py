"""HTTP checks for no-shows, rating a passenger, a driver's performance and
the trip history's filters."""

from __future__ import annotations

import uuid
from datetime import UTC, datetime, timedelta
from decimal import ROUND_DOWN, ROUND_HALF_UP, Decimal

import pytest
from httpx import AsyncClient

from app.core.config import get_settings
from app.core.database import get_session_factory
from app.services.booking_service import BookingService
from app.services.trip_service import TripService
from tests.api.test_booking_acceptance_api import World, _driver, _passenger, _world
from tests.integration.scenarios import pay_for

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


@pytest.fixture
async def world(seed_identity_data: None, require_redis: None) -> World:
    return await _world(datetime.now(UTC) + timedelta(minutes=5))


async def _paid_and_leaving(client: AsyncClient, world: World, passenger: dict[str, str]) -> dict:
    trip = world.first
    created = await client.post(
        "/api/v1/bookings",
        headers=passenger,
        json={
            "trip_id": str(trip.trip_id),
            "passengers": [{"seat_id": str(trip.seat_ids[0]), "full_name": "Akua"}],
        },
    )
    assert created.status_code == 201, created.text
    async with get_session_factory()() as session:
        booking = await BookingService(session).confirm_booking(uuid.UUID(created.json()["id"]))
        await pay_for(session, booking)
        started = await TripService(session).start_trip(trip.trip_id, trip.driver_user_id)
        started.scheduled_departure_at = datetime.now(UTC)
        await session.commit()
    return created.json()


async def test_the_driver_marks_a_no_show_and_the_passenger_sees_the_next_vehicle(
    client: AsyncClient, world: World
) -> None:
    passenger = await _passenger(client)
    driver = await _driver(client, world, world.first)
    booking = await _paid_and_leaving(client, world, passenger)
    base = f"/api/v1/driver-trips/{world.first.trip_id}/passengers"
    [rider] = (await client.get(base, headers=driver)).json()
    url = f"{base}/{rider['booking_passenger_id']}/no-show"

    stranger = await client.post(url, headers=await _driver(client, world, world.second))
    as_passenger = await client.post(url, headers=passenger)
    marked = await client.post(url, headers=driver)
    mine = (await client.get(f"/api/v1/bookings/{booking['id']}", headers=passenger)).json()

    assert (stranger.status_code, as_passenger.status_code) == (403, 403)
    assert marked.status_code == 200, marked.text
    assert (
        marked.json()
        | {
            "booking_status": "confirmed",
            "moved_to_next_vehicle": True,
            "awaiting_next_vehicle": False,
        }
        == marked.json()
    )
    assert mine["trip_id"] == str(world.second.trip_id)
    assert (mine["status"], mine["no_show_count"]) == ("confirmed", 1)
    assert mine["awaiting_next_vehicle"] is False
    assert (await client.get(base, headers=driver)).json() == []
    await_there = await client.get(
        f"/api/v1/driver-trips/{world.second.trip_id}/passengers",
        headers=await _driver(client, world, world.second),
    )
    assert [r["booking_id"] for r in await_there.json()] == [booking["id"]]


async def test_with_no_moves_left_both_sides_see_until_when_to_cancel(
    client: AsyncClient, world: World, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setattr(get_settings(), "NO_SHOW_MAX_MOVES", 0)
    passenger = await _passenger(client)
    driver = await _driver(client, world, world.first)
    booking = await _paid_and_leaving(client, world, passenger)
    base = f"/api/v1/driver-trips/{world.first.trip_id}/passengers"
    [rider] = (await client.get(base, headers=driver)).json()

    marked = await client.post(f"{base}/{rider['booking_passenger_id']}/no-show", headers=driver)
    url = f"/api/v1/bookings/{booking['id']}"
    mine = (await client.get(url, headers=passenger)).json()
    cancelled = await client.post(f"{url}/cancel", headers=passenger, json={})
    after = (await client.get(url, headers=passenger)).json()

    assert marked.status_code == 200, marked.text
    assert marked.json()["moved_to_next_vehicle"] is False
    assert marked.json()["awaiting_next_vehicle"] is False
    assert marked.json()["cancel_by"] is not None
    assert mine["cancel_by"] == marked.json()["cancel_by"]
    assert cancelled.status_code == 200, cancelled.text
    assert (after["status"], after["cancel_by"]) == ("refund_pending", None)
    # Of a fare paid in full; the driver is told what coming for nobody earned.
    paid = Decimal(booking["total_amount"])
    back = (paid * 90 / 100).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)
    assert Decimal(mine["missed_refund"]) == Decimal(after["missed_refund"]) == back
    earned = (await client.get("/api/v1/wallet", headers=driver)).json()
    assert Decimal(earned["balance"]) == (paid * 5 / 100).quantize(
        Decimal("0.01"), rounding=ROUND_DOWN
    )


async def test_rating_performance_and_history(client: AsyncClient, world: World) -> None:
    passenger = await _passenger(client)
    driver = await _driver(client, world, world.first)
    booking = await _paid_and_leaving(client, world, passenger)
    trip = f"/api/v1/driver-trips/{world.first.trip_id}"
    [rider] = (await client.get(f"{trip}/passengers", headers=driver)).json()
    await client.post(
        f"{trip}/passengers/{rider['booking_passenger_id']}/alight", headers=driver, json={}
    )
    url = f"{trip}/bookings/{booking['id']}/passenger-rating"
    bad = await client.post(url, headers=driver, json={"score": 6})
    rated = await client.post(url, headers=driver, json={"score": 5, "comment": "On time"})
    again = await client.post(url, headers=driver, json={"score": 1})
    not_theirs = await client.post(url, headers=passenger, json={"score": 5})
    assert (bad.status_code, rated.status_code) == (422, 201), rated.text
    assert again.json()["error"]["code"] == "ALREADY_RATED"
    assert not_theirs.status_code == 403

    performance = await client.get("/api/v1/drivers/me/performance", headers=driver)
    assert performance.status_code == 200, performance.text
    assert performance.json()["days"] == 30
    assert performance.json()["cancellation_rate"] == 0

    async def history(**params: str) -> int:
        response = await client.get("/api/v1/drivers/me/trips", headers=driver, params=params)
        assert response.status_code == 200, response.text
        return response.json()["total"]

    now = datetime.now(UTC)
    yesterday, later = str((now - timedelta(days=1)).date()), str((now + timedelta(days=2)).date())
    assert await history(**{"from": yesterday, "to": later, "order": "desc"}) == 1
    assert await history(to=yesterday) == 0
    backwards = await client.get(
        "/api/v1/drivers/me/trips", headers=driver, params={"from": later, "to": yesterday}
    )
    assert backwards.status_code == 422

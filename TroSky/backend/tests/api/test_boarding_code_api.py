"""Passengers boarding by scanning the driver's code, and the driver's
Online/Offline switch: routed, guarded and working end to end.

Uses the two-trip world of test_booking_acceptance_api (Madina -> Legon ->
Circle, each trip with its own driver and 4-seat minibus).
"""

from __future__ import annotations

import uuid
from datetime import UTC, datetime, timedelta

import pytest
from httpx import AsyncClient

from app.core.config import get_settings
from app.core.database import get_session_factory
from app.services.booking_acceptance_service import BookingAcceptanceService
from app.services.booking_service import BookingService
from app.utilities.boarding_code import BoardingCode, current_window, encode_boarding_code
from tests.api.test_booking_acceptance_api import (
    CIRCLE,
    LEGON,
    MADINA,
    World,
    _book,
    _driver,
    _passenger,
    _world,
)

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]

# The world's stops sit at latitude 5.6 + index / 10, longitude -1.0.
AT_MADINA = {"latitude": 5.6, "longitude": -1.0}
FAR_AWAY = {"latitude": 6.4, "longitude": -1.0}


@pytest.fixture(autouse=True)
def _acceptance_on(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setattr(get_settings(), "BOOKING_ACCEPTANCE_REQUIRED", True)


@pytest.fixture
async def soon(seed_identity_data: None, require_redis: None) -> World:
    """Departing in ten minutes: boarding is open."""
    return await _world(datetime.now(UTC) + timedelta(minutes=10))


async def _paid_booking(
    client: AsyncClient, world: World, passenger: dict[str, str], *, seat: int = 0
) -> dict:
    driver = await _driver(client, world, world.first)
    booking = await _book(client, passenger, world, seat=seat, origin=MADINA, destination=CIRCLE)
    accepted = await client.post(
        f"/api/v1/driver-trips/{world.first.trip_id}/bookings/{booking['id']}/accept",
        headers=driver,
    )
    assert accepted.status_code == 200, accepted.text
    async with get_session_factory()() as session:
        await BookingService(session).confirm_booking(uuid.UUID(booking["id"]))
        await session.commit()
    return booking


async def _online(client: AsyncClient, headers: dict[str, str], online: bool = True):
    return await client.put(
        "/api/v1/drivers/me/availability", headers=headers, json={"online": online}
    )


async def _code(client: AsyncClient, world: World, driver: dict[str, str]):
    return await client.get(
        f"/api/v1/driver-trips/{world.first.trip_id}/boarding-code", headers=driver
    )


async def _board(
    client: AsyncClient, booking: dict, passenger: dict[str, str], code: str, where=AT_MADINA
):
    return await client.post(
        f"/api/v1/bookings/{booking['id']}/board",
        headers=passenger,
        json={"boarding_code": code, **where},
    )


class TestBoardingWithTheDriversCode:
    async def test_a_passenger_boards_once_and_the_driver_sees_it(
        self, client: AsyncClient, soon: World
    ) -> None:
        passenger = await _passenger(client)
        booking = await _paid_booking(client, soon, passenger)
        driver = await _driver(client, soon, soon.first)

        offline = await _code(client, soon, driver)
        assert offline.status_code == 409, offline.text
        assert offline.json()["error"]["code"] == "DRIVER_OFFLINE"

        assert (await _online(client, driver)).status_code == 200
        issued = await _code(client, soon, driver)
        assert issued.status_code == 200, issued.text
        body = issued.json()
        assert 0 < body["refresh_after_seconds"] <= get_settings().BOARDING_CODE_ROTATE_SECONDS

        boarded = await _board(client, booking, passenger, body["code"])
        again = await _board(client, booking, passenger, body["code"])
        manifest = await client.get(
            f"/api/v1/driver-trips/{soon.first.trip_id}/passengers", headers=driver
        )

        assert boarded.status_code == 200, boarded.text
        assert [t["status"] for t in boarded.json()] == ["validated"]
        assert again.status_code == 409, again.text
        assert [p["boarded"] for p in manifest.json()] == [True]

    async def test_forged_old_and_other_vehicles_codes_board_nobody(
        self, client: AsyncClient, soon: World
    ) -> None:
        passenger = await _passenger(client)
        booking = await _paid_booking(client, soon, passenger)
        driver = await _driver(client, soon, soon.first)
        await _online(client, driver)
        good = (await _code(client, soon, driver)).json()["code"]

        secret = get_settings().TICKET_QR_SIGNING_SECRET.get_secret_value()
        rotate = get_settings().BOARDING_CODE_ROTATE_SECONDS
        now_window = current_window(datetime.now(UTC), rotate)
        stale = encode_boarding_code(
            BoardingCode(soon.first.trip_id, soon.first.driver_id, now_window - 2), secret
        )
        other_trip = encode_boarding_code(
            BoardingCode(soon.second.trip_id, soon.second.driver_id, now_window), secret
        )
        forged = encode_boarding_code(
            BoardingCode(soon.first.trip_id, soon.first.driver_id, now_window), "not-the-secret"
        )
        # A different driver's signature on this trip.
        impostor = encode_boarding_code(
            BoardingCode(soon.first.trip_id, soon.second.driver_id, now_window), secret
        )

        for code, expected in (
            ("garbage", "BOARDING_CODE_INVALID"),
            (forged, "BOARDING_CODE_INVALID"),
            (stale, "BOARDING_CODE_INVALID"),
            (other_trip, "WRONG_VEHICLE"),
            (impostor, "BOARDING_CODE_INVALID"),
        ):
            response = await _board(client, booking, passenger, code)
            assert response.status_code == 400, (expected, response.text)
            assert response.json()["error"]["code"] == expected

        # Someone else can't board this booking, even with a good code.
        stranger = await _passenger(client)
        assert (await _board(client, booking, stranger, good)).status_code == 404
        # And the good code still works for its owner.
        assert (await _board(client, booking, passenger, good)).status_code == 200

    async def test_an_unpaid_booking_cannot_board(self, client: AsyncClient, soon: World) -> None:
        passenger = await _passenger(client)
        booking = await _book(client, passenger, soon, origin=MADINA, destination=LEGON)
        driver = await _driver(client, soon, soon.first)
        await _online(client, driver)
        code = (await _code(client, soon, driver)).json()["code"]
        response = await _board(client, booking, passenger, code)
        assert response.status_code == 409, response.text

    async def test_a_code_sent_away_from_the_vehicle_doesnt_board(
        self, client: AsyncClient, soon: World
    ) -> None:
        passenger = await _passenger(client)
        booking = await _paid_booking(client, soon, passenger)
        driver = await _driver(client, soon, soon.first)
        await _online(client, driver)
        started = await client.post(
            f"/api/v1/driver-trips/{soon.first.trip_id}/start", headers=driver
        )
        assert started.status_code == 200, started.text
        ping = await client.post(
            f"/api/v1/driver-trips/{soon.first.trip_id}/location", headers=driver, json=AT_MADINA
        )
        assert ping.status_code == 200, ping.text
        code = (await _code(client, soon, driver)).json()["code"]

        far = await _board(client, booking, passenger, code, where=FAR_AWAY)
        near = await _board(client, booking, passenger, code, where=AT_MADINA)

        assert far.status_code == 422, far.text
        assert far.json()["error"]["code"] == "TOO_FAR_FROM_VEHICLE"
        assert near.status_code == 200, near.text

    async def test_a_driver_who_went_offline_has_no_code_and_old_ones_stop(
        self, client: AsyncClient, soon: World
    ) -> None:
        passenger = await _passenger(client)
        booking = await _paid_booking(client, soon, passenger)
        driver = await _driver(client, soon, soon.first)
        await _online(client, driver)
        code = (await _code(client, soon, driver)).json()["code"]
        assert (await _online(client, driver, False)).status_code == 200

        assert (await _code(client, soon, driver)).status_code == 409
        response = await _board(client, booking, passenger, code)
        assert response.status_code == 400, response.text

    async def test_only_the_trips_driver_gets_its_code(
        self, client: AsyncClient, soon: World
    ) -> None:
        other = await _driver(client, soon, soon.second)
        passenger = await _passenger(client)
        await _online(client, other)
        refused = await _code(client, soon, other)
        as_passenger = await _code(client, soon, passenger)
        assert refused.status_code == 403, refused.text
        assert as_passenger.status_code == 403, as_passenger.text

    async def test_boarding_isnt_open_hours_before_departure(
        self, client: AsyncClient, seed_identity_data: None, require_redis: None
    ) -> None:
        world = await _world(datetime.now(UTC) + timedelta(hours=5))
        driver = await _driver(client, world, world.first)
        await _online(client, driver)
        response = await _code(client, world, driver)
        assert response.status_code == 409, response.text


class TestOnlineOffline:
    async def test_cannot_go_offline_with_a_trip_under_way(
        self, client: AsyncClient, soon: World
    ) -> None:
        driver = await _driver(client, soon, soon.first)
        started = await client.post(
            f"/api/v1/driver-trips/{soon.first.trip_id}/start", headers=driver
        )
        assert started.status_code == 200, started.text
        me = await client.get("/api/v1/drivers/me", headers=driver)
        assert me.json()["is_online"] is True  # starting a trip turns it on

        refused = await _online(client, driver, False)
        assert refused.status_code == 409, refused.text
        assert refused.json()["error"]["code"] == "PASSENGERS_ON_BOARD"

        ended = await client.post(
            f"/api/v1/driver-trips/{soon.first.trip_id}/end", headers=driver, json={}
        )
        assert ended.status_code == 200, ended.text
        offline = await _online(client, driver, False)
        assert offline.status_code == 200, offline.text
        assert offline.json()["online"] is False

    async def test_cannot_go_offline_with_a_passenger_aboard(
        self, client: AsyncClient, soon: World, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        # Boarding alone, with the trip still scheduled.
        monkeypatch.setattr(get_settings(), "TRIP_AUTO_STATUS_ENABLED", False)
        passenger = await _passenger(client)
        booking = await _paid_booking(client, soon, passenger)
        driver = await _driver(client, soon, soon.first)
        await _online(client, driver)
        code = (await _code(client, soon, driver)).json()["code"]
        assert (await _board(client, booking, passenger, code)).status_code == 200

        refused = await _online(client, driver, False)
        assert refused.status_code == 409, refused.text

    async def test_a_passenger_cannot_use_the_switch(
        self, client: AsyncClient, soon: World
    ) -> None:
        passenger = await _passenger(client)
        assert (await _online(client, passenger)).status_code == 403


class TestRequestsSkipOfflineDrivers:
    async def test_a_booking_for_an_offline_driver_moves_to_an_online_one(
        self, client: AsyncClient, soon: World, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        monkeypatch.setattr(get_settings(), "DRIVER_ONLINE_REQUIRED_FOR_REQUESTS", True)
        second_driver = await _driver(client, soon, soon.second)
        await _online(client, second_driver)
        passenger = await _passenger(client)

        booking = await _book(client, passenger, soon, origin=MADINA, destination=CIRCLE)
        first_driver = await _driver(client, soon, soon.first)
        asked_first = await client.get(
            "/api/v1/driver-trips/booking-requests", headers=first_driver
        )
        async with get_session_factory()() as session:
            moved = await BookingAcceptanceService(session).expire_unanswered()
            await session.commit()
        now = await client.get(f"/api/v1/bookings/{booking['id']}", headers=passenger)

        # Other tests' offers may expire in the same sweep; this one must be among them.
        assert moved >= 1
        assert now.json()["trip_id"] == str(soon.second.trip_id)
        # The offline driver was never shown it as a live request.
        assert all(r["seconds_left"] == 0 for r in asked_first.json()["items"])

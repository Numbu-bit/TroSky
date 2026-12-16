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
from app.models.drivers import ApprovalStatus, Driver
from app.repositories.driver_repository import DriverRepository
from app.services.booking_acceptance_service import BookingAcceptanceService
from app.services.booking_service import BookingService
from app.services.trip_service import TripService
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
        late_accept = await client.post(
            f"/api/v1/driver-trips/{soon.first.trip_id}/bookings/{booking['id']}/accept",
            headers=first_driver,
        )
        async with get_session_factory()() as session:
            moved = await BookingAcceptanceService(session).expire_unanswered()
            await session.commit()
        now = await client.get(f"/api/v1/bookings/{booking['id']}", headers=passenger)

        # Other tests' offers may expire in the same sweep; this one must be among them.
        assert moved >= 1
        assert now.json()["trip_id"] == str(soon.second.trip_id)
        assert now.json()["status"] == "awaiting_acceptance"
        # The offline driver was never shown it, and can't take it.
        assert booking["id"] not in [r["booking_id"] for r in asked_first.json()["items"]]
        assert late_accept.status_code == 409, late_accept.text

    async def test_with_the_setting_off_an_offline_driver_is_still_asked(
        self, client: AsyncClient, soon: World
    ) -> None:
        passenger = await _passenger(client)
        booking = await _book(client, passenger, soon, origin=MADINA, destination=CIRCLE)
        driver = await _driver(client, soon, soon.first)

        asked = await client.get("/api/v1/driver-trips/booking-requests", headers=driver)

        mine = [r for r in asked.json()["items"] if r["booking_id"] == booking["id"]]
        assert len(mine) == 1
        assert mine[0]["seconds_left"] > 0


async def _set_status(driver_id: uuid.UUID, status: ApprovalStatus) -> None:
    async with get_session_factory()() as session:
        repo = DriverRepository(session)
        driver = await repo.get_by_id(driver_id)
        assert driver is not None
        await repo.set_status(driver, new_status=status, changed_by=None, reason="test")
        await session.commit()


async def _is_online(driver_id: uuid.UUID) -> bool:
    async with get_session_factory()() as session:
        driver = await session.get(Driver, driver_id)
        assert driver is not None
        return driver.is_online


class TestOnlyApprovedDriversWork:
    async def test_leaving_approved_takes_a_driver_offline_and_stops_their_code(
        self, client: AsyncClient, soon: World
    ) -> None:
        passenger = await _passenger(client)
        booking = await _paid_booking(client, soon, passenger)
        driver = await _driver(client, soon, soon.first)
        await _online(client, driver)
        code = (await _code(client, soon, driver)).json()["code"]

        await _set_status(soon.first.driver_id, ApprovalStatus.REJECTED)

        assert await _is_online(soon.first.driver_id) is False
        assert (await _code(client, soon, driver)).status_code == 403
        assert (await _board(client, booking, passenger, code)).status_code == 400

    async def test_a_driver_not_approved_cannot_go_online(
        self, client: AsyncClient, soon: World
    ) -> None:
        driver = await _driver(client, soon, soon.first)
        await _set_status(soon.first.driver_id, ApprovalStatus.PENDING)
        refused = await _online(client, driver)
        assert refused.status_code == 403, refused.text
        assert refused.json()["error"]["code"] == "DRIVER_NOT_APPROVED"


class TestStartingATripPutsTheDriverOnline:
    async def test_the_autopilot_start_does_too(self, client: AsyncClient, soon: World) -> None:
        assert await _is_online(soon.first.driver_id) is False
        async with get_session_factory()() as session:
            started = await TripService(session).auto_start(soon.first.trip_id, reason="test")
            await session.commit()
        assert started is not None
        assert await _is_online(soon.first.driver_id) is True


class TestALocationTooOldIsNotChecked:
    async def test_without_a_fresh_vehicle_position_the_distance_isnt_checked(
        self, client: AsyncClient, soon: World, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        passenger = await _passenger(client)
        booking = await _paid_booking(client, soon, passenger)
        driver = await _driver(client, soon, soon.first)
        await _online(client, driver)
        await client.post(f"/api/v1/driver-trips/{soon.first.trip_id}/start", headers=driver)
        ping = await client.post(
            f"/api/v1/driver-trips/{soon.first.trip_id}/location", headers=driver, json=AT_MADINA
        )
        assert ping.status_code == 200, ping.text
        # Any position is now "too old".
        monkeypatch.setattr(get_settings(), "BOARDING_LOCATION_MAX_AGE_SECONDS", -1)
        code = (await _code(client, soon, driver)).json()["code"]

        response = await _board(client, booking, passenger, code, where=FAR_AWAY)

        assert response.status_code == 200, response.text

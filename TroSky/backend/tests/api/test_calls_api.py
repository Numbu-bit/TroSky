"""Calls between a passenger and their driver, end to end over HTTP: who may
ring whom, how a call goes, and that no answer ever holds a phone number."""

from __future__ import annotations

import asyncio
import json
import uuid
from datetime import UTC, datetime, timedelta

import pytest
from httpx import AsyncClient
from sqlalchemy import select, update

from app.core.background import drain_background_jobs
from app.core.config import CallsProviderName, get_settings
from app.core.database import get_session_factory, transactional_session
from app.core.redis import get_redis_client
from app.models.bookings import Booking
from app.models.calls import CallStatus, TripCall
from app.models.identity import DevicePlatform
from app.models.notifications import Notification
from app.models.trips import Trip, TripStatus
from app.providers.calls.sandbox import SandboxCallsProvider
from app.providers.push.sandbox import SandboxPushProvider
from app.repositories.profile_repository import DeviceRepository
from app.services.call_service import CallService, calls_channel
from tests.api.test_frontend_round2_api import (  # noqa: F401 - world is a fixture
    World,
    _book,
    _confirm,
    _login,
    _passenger,
    world,
)

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


@pytest.fixture(autouse=True)
def _clear():
    SandboxCallsProvider.closed_rooms.clear()
    SandboxPushProvider.clear()
    return


class Pair:
    """A passenger with a paid seat, and their driver."""

    def __init__(self, passenger: dict, driver: dict, booking_id: str, passenger_id: str):
        self.passenger = passenger
        self.driver = driver
        self.booking_id = booking_id
        self.passenger_id = uuid.UUID(passenger_id)


async def _paid_passenger(client: AsyncClient, world: World, seat: int = 0):  # noqa: F811
    headers = await _passenger(client)
    booking = await _book(client, headers, world, seat)
    await _confirm(booking["id"])
    me = (await client.get("/api/v1/users/me", headers=headers)).json()
    return headers, booking["id"], me


@pytest.fixture
async def pair(client: AsyncClient, world: World) -> Pair:  # noqa: F811
    headers, booking_id, me = await _paid_passenger(client, world)
    driver = await _login(client, world.driver_phone)
    return Pair(headers, driver, booking_id, me["id"])


async def _start(client: AsyncClient, headers: dict, booking_id: str):
    return await client.post("/api/v1/calls", headers=headers, json={"booking_id": booking_id})


async def _act(client: AsyncClient, headers: dict, call_id: str, what: str):
    return await client.post(f"/api/v1/calls/{call_id}/{what}", headers=headers)


async def _current(client: AsyncClient, headers: dict) -> dict | None:
    response = await client.get("/api/v1/calls/current", headers=headers)
    assert response.status_code == 200, response.text
    return response.json()["call"]


async def _set_trip(world: World, **values: object) -> None:  # noqa: F811
    async with get_session_factory()() as session:
        await session.execute(
            update(Trip).where(Trip.id == world.scenario.trip_id).values(**values)
        )
        await session.commit()


async def _lapse(call_id: str) -> None:
    async with get_session_factory()() as session:
        await session.execute(
            update(TripCall)
            .where(TripCall.id == uuid.UUID(call_id))
            .values(expires_at=datetime.now(UTC) - timedelta(seconds=1))
        )
        await session.commit()


async def _can_be_called(client: AsyncClient, headers: dict) -> bool:
    return (await client.get("/api/v1/calls/current", headers=headers)).json()["can_be_called"]


class TestWhetherToListen:
    async def test_both_listen_while_calls_are_open(
        self,
        client: AsyncClient,
        pair: Pair,
        world: World,  # noqa: F811
    ) -> None:
        assert await _can_be_called(client, pair.passenger)
        assert await _can_be_called(client, pair.driver)
        stranger = await _passenger(client)
        assert not await _can_be_called(client, stranger)

        await _set_trip(world, scheduled_departure_at=datetime.now(UTC) + timedelta(days=1))
        assert not await _can_be_called(client, pair.passenger)
        await _set_trip(
            world,
            scheduled_departure_at=datetime.now(UTC) - timedelta(hours=1),
            status=TripStatus.COMPLETED,
        )
        assert not await _can_be_called(client, pair.driver)

    async def test_whoever_missed_the_vehicle_has_no_line_to_its_driver(
        self, client: AsyncClient, pair: Pair
    ) -> None:
        async with get_session_factory()() as session:
            await session.execute(
                update(Booking)
                .where(Booking.id == uuid.UUID(pair.booking_id))
                .values(no_show_count=1, next_vehicle_since=datetime.now(UTC))
            )
            await session.commit()

        assert not await _can_be_called(client, pair.passenger)
        assert (await _start(client, pair.driver, pair.booking_id)).status_code >= 400

    async def test_nobody_listens_without_a_call_service(
        self, client: AsyncClient, pair: Pair, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        monkeypatch.setattr(get_settings(), "CALLS_PROVIDER", CallsProviderName.NONE)
        assert not await _can_be_called(client, pair.passenger)


class TestACall:
    async def test_passenger_rings_driver_answers_and_they_hang_up(
        self, client: AsyncClient, pair: Pair
    ) -> None:
        started = await _start(client, pair.passenger, pair.booking_id)
        assert started.status_code == 201, started.text
        call = started.json()
        assert (call["status"], call["direction"]) == ("ringing", "outgoing")
        assert (call["other_party"], call["other_party_name"]) == ("driver", "Yaw")

        ringing = await _current(client, pair.driver)
        assert ringing is not None
        assert (ringing["id"], ringing["direction"]) == (call["id"], "incoming")
        assert (ringing["other_party"], ringing["other_party_name"]) == ("passenger", "Akua")
        # Nobody can listen before picking up.
        assert "join_token" not in ringing

        answered = await _act(client, pair.driver, call["id"], "answer")
        assert answered.status_code == 200, answered.text
        # The same room, each under their role.
        _, room, identity, _ = call["join_token"].split(":")
        assert identity == "passenger"
        assert answered.json()["join_token"].split(":")[1:3] == [room, "driver"]
        assert answered.json()["status"] == "answered"

        ended = await _act(client, pair.passenger, call["id"], "end")
        assert ended.json()["status"] == "ended"
        assert (await _act(client, pair.driver, call["id"], "end")).json()["status"] == "ended"
        assert SandboxCallsProvider.closed_rooms == [room]
        assert await _current(client, pair.driver) is None

    async def test_no_answer_holds_a_phone_number(
        self,
        client: AsyncClient,
        pair: Pair,
        world: World,  # noqa: F811
    ) -> None:
        me = (await client.get("/api/v1/users/me", headers=pair.passenger)).json()
        numbers = [me["phone_number"][-9:], world.driver_phone[-9:]]
        trip = f"/api/v1/trips/{world.scenario.trip_id}"
        manifest = f"/api/v1/driver-trips/{world.scenario.trip_id}/passengers"
        started = await _start(client, pair.driver, pair.booking_id)
        answers = [
            started,
            await client.get("/api/v1/calls/current", headers=pair.passenger),
            await _act(client, pair.passenger, started.json()["id"], "answer"),
            await _act(client, pair.passenger, started.json()["id"], "end"),
            await client.get(trip, headers=pair.passenger),
            # Accepting again answers the same, with the riders' names.
            await client.post(
                f"/api/v1/driver-trips/{world.scenario.trip_id}/bookings/{pair.booking_id}/accept",
                headers=pair.driver,
            ),
            await client.get(manifest, headers=pair.driver),
        ]
        for answer in answers:
            assert answer.is_success, answer.text
            assert not any(number in answer.text for number in numbers)
        [entry] = answers[-1].json()
        assert (entry["booking_id"], entry["can_call"]) == (pair.booking_id, True)
        assert entry["phone_number"] == "•••"  # no digit of it, for older apps

    @pytest.mark.parametrize(
        ("who", "status"), [("driver", "declined"), ("passenger", "cancelled")]
    )
    async def test_ending_while_it_rings(
        self, client: AsyncClient, pair: Pair, who: str, status: str
    ) -> None:
        call = (await _start(client, pair.passenger, pair.booking_id)).json()

        ended = await _act(client, getattr(pair, who), call["id"], "end")

        assert ended.json()["status"] == status
        too_late = await _act(client, pair.driver, call["id"], "answer")
        assert (too_late.status_code, too_late.json()["error"]["code"]) == (409, "CALL_OVER")

    async def test_the_caller_cannot_answer_their_own_call(
        self, client: AsyncClient, pair: Pair
    ) -> None:
        call = (await _start(client, pair.passenger, pair.booking_id)).json()
        assert (await _act(client, pair.passenger, call["id"], "answer")).status_code == 409

    async def test_a_call_that_rings_out_is_missed_and_the_person_is_told(
        self, client: AsyncClient, pair: Pair
    ) -> None:
        call = (await _start(client, pair.driver, pair.booking_id)).json()
        await _lapse(call["id"])

        assert await _current(client, pair.passenger) is None
        async with transactional_session() as session:
            assert await CallService(session).sweep() >= 1

        shown = await client.get(f"/api/v1/calls/{call['id']}", headers=pair.driver)
        assert shown.json()["status"] == "missed"
        async with get_session_factory()() as session:
            [told] = (
                await session.scalars(
                    select(Notification).where(
                        Notification.user_id == pair.passenger_id,
                        Notification.title == "Missed call",
                    )
                )
            ).all()
        assert told.data == {"type": "missed_call", "booking_id": pair.booking_id}
        # Calling and hanging up over and over must not send texts or emails.
        assert told.channel_results["sms"] == told.channel_results["email"] == "skipped_opted_out"

    async def test_an_answered_call_ends_at_the_limit(
        self, client: AsyncClient, pair: Pair
    ) -> None:
        call = (await _start(client, pair.driver, pair.booking_id)).json()
        answered = (await _act(client, pair.passenger, call["id"], "answer")).json()
        limit = datetime.fromisoformat(answered["expires_at"]) - datetime.fromisoformat(
            answered["answered_at"]
        )
        assert limit == timedelta(seconds=get_settings().CALL_MAX_SECONDS)
        await _lapse(call["id"])
        async with transactional_session() as session:
            await CallService(session).sweep()
        shown = await client.get(f"/api/v1/calls/{call['id']}", headers=pair.driver)
        assert shown.json()["status"] == "ended"
        assert len(SandboxCallsProvider.closed_rooms) == 1


class TestWhoMayCall:
    async def test_a_stranger_can_neither_start_see_nor_touch_a_call(
        self, client: AsyncClient, pair: Pair
    ) -> None:
        stranger = await _passenger(client)
        assert (await _start(client, stranger, pair.booking_id)).status_code == 404
        call = (await _start(client, pair.passenger, pair.booking_id)).json()
        assert (
            await client.get(f"/api/v1/calls/{call['id']}", headers=stranger)
        ).status_code == 404
        for what in ("answer", "end"):
            assert (await _act(client, stranger, call["id"], what)).status_code == 404
        assert (await _start(client, {}, pair.booking_id)).status_code == 401

    async def test_an_unpaid_booking_cannot_call(
        self,
        client: AsyncClient,
        world: World,  # noqa: F811
    ) -> None:
        headers = await _passenger(client)
        booking = await _book(client, headers, world)

        refused = await _start(client, headers, booking["id"])

        assert (refused.status_code, refused.json()["error"]["code"]) == (409, "CALLS_CLOSED")

    @pytest.mark.parametrize(
        "change",
        [
            {"status": TripStatus.COMPLETED},
            {"status": TripStatus.CANCELLED},
            {"scheduled_departure_at": datetime.now(UTC) + timedelta(hours=9)},
        ],
    )
    async def test_calls_close_with_the_trip_and_open_shortly_before_it(
        self,
        client: AsyncClient,
        pair: Pair,
        world: World,  # noqa: F811
        change: dict,
    ) -> None:
        await _set_trip(world, **change)

        refused = await _start(client, pair.passenger, pair.booking_id)
        trip = await client.get(f"/api/v1/trips/{world.scenario.trip_id}", headers=pair.passenger)

        assert (refused.status_code, refused.json()["error"]["code"]) == (409, "CALLS_CLOSED")
        assert trip.json()["driver"]["can_call"] is False

    async def test_without_a_call_service_there_is_no_button_and_no_call(
        self,
        client: AsyncClient,
        pair: Pair,
        world: World,  # noqa: F811
        monkeypatch: pytest.MonkeyPatch,
    ) -> None:
        monkeypatch.setattr(get_settings(), "CALLS_PROVIDER", CallsProviderName.NONE)

        refused = await _start(client, pair.passenger, pair.booking_id)
        trip = await client.get(f"/api/v1/trips/{world.scenario.trip_id}", headers=pair.passenger)

        assert (refused.status_code, refused.json()["error"]["code"]) == (503, "CALLS_UNAVAILABLE")
        assert trip.json()["driver"]["can_call"] is False


class TestOneCallAtATime:
    async def test_a_driver_on_a_call_is_busy_to_the_next_passenger(
        self,
        client: AsyncClient,
        pair: Pair,
        world: World,  # noqa: F811
    ) -> None:
        other, other_booking, _ = await _paid_passenger(client, world, seat=1)
        await _start(client, pair.passenger, pair.booking_id)

        busy = await _start(client, other, other_booking)

        assert (busy.status_code, busy.json()["error"]["code"]) == (409, "CALLEE_BUSY")

    async def test_ringing_each_other_points_at_the_call_already_there(
        self, client: AsyncClient, pair: Pair
    ) -> None:
        call = (await _start(client, pair.passenger, pair.booking_id)).json()

        crossed = await _start(client, pair.driver, pair.booking_id)

        assert crossed.json()["error"]["code"] == "CALL_INCOMING"
        assert crossed.json()["error"]["details"] == {"call_id": call["id"]}

    async def test_calling_again_ends_the_callers_old_call(
        self, client: AsyncClient, pair: Pair
    ) -> None:
        first = (await _start(client, pair.passenger, pair.booking_id)).json()
        second = await _start(client, pair.passenger, pair.booking_id)
        assert second.status_code == 201, second.text
        shown = await client.get(f"/api/v1/calls/{first['id']}", headers=pair.passenger)
        assert shown.json()["status"] == "cancelled"

    async def test_two_passengers_at_once_get_one_call(
        self,
        client: AsyncClient,
        pair: Pair,
        world: World,  # noqa: F811
    ) -> None:
        other, other_booking, _ = await _paid_passenger(client, world, seat=1)

        answers = await asyncio.gather(
            _start(client, pair.passenger, pair.booking_id), _start(client, other, other_booking)
        )

        assert sorted(a.status_code for a in answers) == [201, 409]

    async def test_a_phone_can_be_rung_only_so_often(self, client: AsyncClient, pair: Pair) -> None:
        answers = [await _start(client, pair.passenger, pair.booking_id) for _ in range(9)]
        assert [a.status_code for a in answers] == [201] * 8 + [429]


class TestTellingPhones:
    async def test_both_phones_hear_of_it_and_a_closed_app_gets_a_push(
        self, client: AsyncClient, pair: Pair
    ) -> None:
        async with get_session_factory()() as session:
            await DeviceRepository(session).upsert(
                user_id=pair.passenger_id,
                device_id="phone-1",
                platform=DevicePlatform.ANDROID,
                push_token="ring-token",
            )
            await session.commit()
        async with get_redis_client().pubsub() as heard:
            await heard.subscribe(calls_channel(pair.passenger_id))
            await heard.get_message(timeout=2)  # the subscription itself

            call = (await _start(client, pair.driver, pair.booking_id)).json()

            message = await heard.get_message(ignore_subscribe_messages=True, timeout=2)
        assert message is not None
        assert json.loads(message["data"]) == {"call_id": call["id"], "status": "ringing"}
        await drain_background_jobs(2)
        [push] = SandboxPushProvider.get_sent("ring-token")
        assert push["title"] == "Your driver is calling"
        assert push["data"] == {
            "type": "incoming_call",
            "call_id": call["id"],
            "deep_link": "/calls/current",
        }
        assert push["urgent"].ttl_seconds == get_settings().CALL_RING_SECONDS

    async def test_a_refused_call_tells_nobody(self, client: AsyncClient, pair: Pair) -> None:
        stranger = await _passenger(client)
        async with get_redis_client().pubsub() as heard:
            await heard.subscribe(calls_channel(pair.passenger_id))
            await heard.get_message(timeout=2)
            await _start(client, stranger, pair.booking_id)
            assert await heard.get_message(ignore_subscribe_messages=True, timeout=0.3) is None


async def test_the_live_statuses_are_the_ones_the_indexes_guard() -> None:
    from app.models.calls import LIVE_CALL_STATUSES

    for name in ("uq_trip_calls_live_passenger", "uq_trip_calls_live_driver"):
        [index] = [i for i in TripCall.__table__.indexes if i.name == name]
        clause = str(
            index.dialect_options["postgresql"]["where"].compile(
                compile_kwargs={"literal_binds": True}
            )
        )
        assert {s for s in CallStatus if f"'{s.value}'" in clause} == set(LIVE_CALL_STATUSES)

"""HTTP checks for the waiting list, route requests and changing the phone
number."""

from __future__ import annotations

import re
import uuid
from datetime import UTC, datetime, timedelta

import pytest
from httpx import AsyncClient

from app.core.config import get_settings
from app.core.database import get_session_factory
from app.core.redis import get_redis_client
from app.providers.email.sandbox import SandboxEmailProvider
from app.providers.sms.sandbox import SandboxSmsProvider
from app.services.waiting_list_service import WaitingListService
from app.workers.tasks.bookings import _offer_free_seats_async
from tests.api.test_booking_acceptance_api import (
    PASSWORD,
    World,
    _login,
    _passenger,
    _world,
    admin,  # noqa: F401 - a fixture
)
from tests.phones import local_phone

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


@pytest.fixture
async def world(seed_identity_data: None, require_redis: None) -> World:
    tomorrow = datetime.now(UTC) + timedelta(days=1)
    return await _world(tomorrow.replace(hour=10, minute=0, second=0, microsecond=0))


@pytest.fixture(autouse=True)
def _clear_sandboxes():
    SandboxSmsProvider.clear()
    SandboxEmailProvider.clear()
    yield
    SandboxSmsProvider.clear()
    SandboxEmailProvider.clear()


async def _fill(client: AsyncClient, world: World, trip: object) -> tuple[dict[str, str], str]:
    passenger = await _passenger(client)
    created = await client.post(
        "/api/v1/bookings",
        headers=passenger,
        json={
            "trip_id": str(trip.trip_id),
            "passengers": [{"seat_id": str(s), "full_name": "Akua"} for s in trip.seat_ids],
        },
    )
    assert created.status_code == 201, created.text
    return passenger, created.json()["id"]


def _wanted(world: World, **changes: object) -> dict[str, object]:
    day = (datetime.now(UTC) + timedelta(days=1)).date()
    return {
        "origin_stop_id": world.stop(0),
        "destination_stop_id": world.stop(2),
        "travel_date": day.isoformat(),
        "seats": 2,
    } | changes


async def test_waiting_for_a_full_vehicle(
    client: AsyncClient,
    world: World,
    admin: dict[str, str],  # noqa: F811
) -> None:
    url = "/api/v1/waiting-list"
    me = await _passenger(client)
    roomy = await client.post(url, headers=me, json=_wanted(world))
    assert (roomy.status_code, roomy.json()["error"]["code"]) == (409, "SEATS_AVAILABLE")

    booker, booking_id = await _fill(client, world, world.first)
    await _fill(client, world, world.second)
    joined = await client.post(url, headers=me, json=_wanted(world))
    assert joined.status_code == 201, joined.text
    entry = joined.json()
    assert (entry["status"], entry["people_ahead"], entry["offered_trip"]) == ("waiting", 0, None)

    assert (await client.get("/api/v1/admin/waiting-list", headers=me)).status_code == 403
    totals = await client.get("/api/v1/admin/waiting-list?limit=100", headers=admin)
    [mine] = [g for g in totals.json()["items"] if g["origin_stop_id"] == world.stop(0)]
    assert (mine["people"], mine["seats"]) == (1, 2)

    cancelled = await client.post(f"/api/v1/bookings/{booking_id}/cancel", headers=booker, json={})
    assert cancelled.status_code == 200, cancelled.text
    counts = await _offer_free_seats_async()
    assert counts["offered"] >= 1
    [offered] = (await client.get(url, headers=me)).json()
    assert offered["status"] == "offered"
    assert offered["offered_trip"]["trip_id"] == str(world.first.trip_id)
    inbox = (await client.get("/api/v1/notifications", headers=me)).json()
    items = inbox["items"] if isinstance(inbox, dict) else inbox
    assert items[0]["deep_link"].startswith("/search?origin_stop_id=")
    assert "travel_date=" in items[0]["deep_link"]

    stranger = await _passenger(client)
    leave = f"{url}/{entry['id']}"
    assert (await client.delete(leave, headers=stranger)).status_code == 404
    assert (await client.delete(leave, headers=me)).status_code == 204
    assert (await client.get(url, headers=me)).json() == []


async def test_one_stretch_failing_does_not_stop_the_others(
    client: AsyncClient, world: World, monkeypatch: pytest.MonkeyPatch
) -> None:
    await _fill(client, world, world.first)
    await _fill(client, world, world.second)
    for origin in (0, 1):
        joined = await client.post(
            "/api/v1/waiting-list",
            headers=await _passenger(client),
            json=_wanted(world, origin_stop_id=world.stop(origin)),
        )
        assert joined.status_code == 201, joined.text
    seen = []

    async def failing(self: WaitingListService, stretch: object) -> dict[str, int]:
        seen.append(stretch)
        raise RuntimeError("no")

    monkeypatch.setattr(WaitingListService, "offer_free_seats", failing)
    assert await _offer_free_seats_async() == {"booked": 0, "expired": 0, "offered": 0}
    assert len(seen) >= 2


@pytest.mark.parametrize(
    "changes",
    [
        {"seats": 0},
        {"seats": 11},
        {"departure_after": "12:00", "departure_before": "09:00"},
        {"departure_after": "12:00+02:00"},
        {"user_id": str(uuid.uuid4())},
    ],
)
async def test_what_cannot_be_waited_for(
    client: AsyncClient, world: World, changes: dict[str, object]
) -> None:
    refused = await client.post(
        "/api/v1/waiting-list", headers=await _passenger(client), json=_wanted(world, **changes)
    )
    assert refused.status_code == 422


async def test_asking_for_a_route(
    client: AsyncClient,
    seed_identity_data: None,
    require_redis: None,
    admin: dict[str, str],  # noqa: F811
) -> None:
    town = f"Kwabenya {uuid.uuid4().hex[:6]}"
    url, admin_url = "/api/v1/route-requests", "/api/v1/admin/route-requests"
    me, other = await _passenger(client), await _passenger(client)
    ask = {"origin_name": town, "destination_name": "Tema-Station", "note": "Mornings"}
    first = await client.post(url, headers=me, json=ask)
    again = await client.post(
        url,
        headers=me,
        json={"origin_name": town.upper(), "destination_name": " tema  station ", "note": "5 am"},
    )
    await client.post(url, headers=other, json=ask | {"note": ""})
    same = await client.post(url, headers=me, json=ask | {"destination_name": town.lower()})

    assert first.status_code == 200, first.text
    assert again.json()["id"] == first.json()["id"]
    assert (again.json()["note"], again.json()["status"]) == ("5 am", "open")
    assert (same.status_code, same.json()["error"]["code"]) == (422, "SAME_PLACE")

    assert (await client.get(admin_url, headers=me)).status_code == 403
    listed = (await client.get(f"{admin_url}?status=open&limit=100", headers=admin)).json()
    [group] = [g for g in listed["items"] if g["origin_name"] == town]
    assert group["people"] == 2
    assert "user_id" not in group
    notes = await client.get(
        f"{admin_url}/notes", headers=admin, params={"pair_key": group["pair_key"]}
    )
    assert notes.json() == ["5 am"]

    decide = f"{admin_url}/decision"
    added = {"pair_key": group["pair_key"], "status": "added"}
    assert (await client.post(decide, headers=me, json=added)).status_code == 403
    assert (await client.post(decide, headers=admin, json=added)).json() == {"changed": 2}
    assert (await client.post(decide, headers=admin, json=added)).json() == {"changed": 0}
    unknown = await client.post(decide, headers=admin, json=added | {"pair_key": "nowhere>none"})
    assert unknown.status_code == 404
    [mine] = (await client.get(f"{url}/mine", headers=me)).json()
    assert mine["status"] == "added"
    inbox = (await client.get("/api/v1/notifications", headers=me)).json()
    items = inbox["items"] if isinstance(inbox, dict) else inbox
    assert [i["title"] for i in items].count("Your route is here") == 1


def _code(text: str) -> str:
    found = re.search(r"\b(\d{6})\b", text)
    assert found is not None, text
    return found.group(1)


async def test_changing_the_phone_number(
    client: AsyncClient, world: World, monkeypatch: pytest.MonkeyPatch
) -> None:
    old = world.phones[world.first.driver_user_id]
    headers = await _login(client, old)
    elsewhere = await _login(client, old)
    new = local_phone()
    e164 = "+233" + new[1:]
    base = "/api/v1/users/me/change-phone"
    monkeypatch.setattr(get_settings(), "OTP_DELIVERY_CHANNEL", "sms")

    async def start(**changes: str):
        body = {"new_phone_number": new, "current_password": PASSWORD} | changes
        return await client.post(base, headers=headers, json=body)

    wrong = await start(current_password="Wr0ngPass")
    same = await start(new_phone_number=old)
    taken = await start(new_phone_number=world.phones[world.second.driver_user_id])
    invalid = await start(new_phone_number="12345")
    assert [(r.status_code, r.json()["error"]["code"]) for r in (wrong, same, taken, invalid)] == [
        (401, "INVALID_CREDENTIALS"),
        (409, "PHONE_UNCHANGED"),
        (409, "PHONE_ALREADY_REGISTERED"),
        (422, "INVALID_PHONE_NUMBER"),
    ]
    started = await start()
    assert started.status_code == 200, started.text
    assert (started.json()["channel"], started.json()["otp_sent_to"]) == ("sms", e164)
    sent = SandboxSmsProvider.get_last_message(e164)
    code = _code(sent if isinstance(sent, str) else sent.body)

    body = {"new_phone_number": e164, "code": code}
    stranger = await client.post(f"{base}/confirm", headers=await _passenger(client), json=body)
    assert stranger.status_code in (400, 404), stranger.text
    done = await client.post(f"{base}/confirm", headers=headers, json=body)
    assert done.status_code == 200, done.text
    assert (done.json()["phone_number"], done.json()["phone_verified"]) == (e164, True)

    # Told on the old number, signed in here still, and from now on by the new.
    assert SandboxSmsProvider.get_last_message("+233" + old[1:]) is not None
    assert (await client.get("/api/v1/users/me", headers=headers)).status_code == 200
    assert (await client.get("/api/v1/users/me", headers=elsewhere)).status_code == 401
    await _login(client, new)
    refused = await client.post(
        "/api/v1/auth/login", json={"identifier": old, "password": PASSWORD}
    )
    assert refused.status_code == 401


async def test_where_codes_are_emailed_the_new_number_is_not_yet_proven(
    client: AsyncClient, world: World, monkeypatch: pytest.MonkeyPatch
) -> None:
    from app.models.identity import User

    user_id = world.first.driver_user_id
    headers = await _login(client, world.phones[user_id])
    monkeypatch.setattr(get_settings(), "OTP_DELIVERY_CHANNEL", "email")
    base, new = "/api/v1/users/me/change-phone", "+233" + local_phone()[1:]
    ask = {"new_phone_number": new, "current_password": PASSWORD}

    no_email = await client.post(base, headers=headers, json=ask)
    assert (no_email.status_code, no_email.json()["error"]["code"]) == (409, "EMAIL_REQUIRED")
    email = f"kojo.{uuid.uuid4().hex[:8]}@gmail.com"
    async with get_session_factory()() as session:
        user = await session.get(User, user_id)
        assert user is not None
        user.email = email
        await session.commit()

    started = await client.post(base, headers=headers, json=ask)
    assert (started.json()["channel"], started.json()["otp_sent_to"]) == ("email", email)
    mail = SandboxEmailProvider.get_last_email(email)
    assert mail is not None
    done = await client.post(
        f"{base}/confirm",
        headers=headers,
        json={"new_phone_number": new, "code": _code(mail.body_text)},
    )
    assert (done.json()["phone_number"], done.json()["phone_verified"]) == (new, False)


async def test_a_code_does_not_follow_the_number_to_its_next_owner(
    client: AsyncClient, world: World, monkeypatch: pytest.MonkeyPatch
) -> None:
    """Where codes are emailed, someone could hold a stranger's number, ask
    for a reset code, let the number go, and use it once the stranger joins."""
    from app.models.identity import User

    ids = (world.first.driver_user_id, world.second.driver_user_id)
    mails = [f"{name}.{uuid.uuid4().hex[:8]}@gmail.com" for name in ("holder", "owner")]
    headers = [await _login(client, world.phones[user_id]) for user_id in ids]
    monkeypatch.setattr(get_settings(), "OTP_DELIVERY_CHANNEL", "email")
    async with get_session_factory()() as session:
        for user_id, mail in zip(ids, mails, strict=True):
            user = await session.get(User, user_id)
            assert user is not None
            user.email = mail
        await session.commit()

    async def take(who: int, number: str) -> None:
        base = "/api/v1/users/me/change-phone"
        ask = {"new_phone_number": number, "current_password": PASSWORD}
        assert (await client.post(base, headers=headers[who], json=ask)).status_code == 200
        mail = SandboxEmailProvider.get_last_email(mails[who])
        assert mail is not None
        body = {"new_phone_number": number, "code": _code(mail.body_text)}
        done = await client.post(f"{base}/confirm", headers=headers[who], json=body)
        assert done.status_code == 200, done.text

    wanted, away = ("+233" + local_phone()[1:] for _ in range(2))
    await take(0, wanted)
    asked = await client.post("/api/v1/auth/password/forgot", json={"identifier": wanted})
    assert asked.status_code in (200, 202), asked.text
    mail = SandboxEmailProvider.get_last_email(mails[0])
    assert mail is not None
    code = _code(mail.body_text)
    await take(0, away)
    # A minute later the number can be asked for again.
    await get_redis_client().delete(f"otp:cooldown:phone_change:{wanted}")
    await take(1, wanted)

    reset = await client.post(
        "/api/v1/auth/password/reset",
        json={"target": wanted, "code": code, "new_password": "Tak3nOver!"},
    )
    assert reset.status_code in (400, 404), reset.text
    await _login(client, wanted)

"""A request sent again because the answer was lost: one withdrawal, one
SOS (contacts texted once) and one incident report, however often the phone
tries, and when two tries arrive together. Also the caller's open SOS and
its reason."""

from __future__ import annotations

import asyncio
import uuid
from collections.abc import Iterator
from datetime import UTC, datetime, timedelta
from decimal import Decimal

import pytest
from httpx import AsyncClient, Response
from sqlalchemy import func, select

from app.core.database import get_session_factory
from app.models.payments import WalletReferenceType, WithdrawalRequest
from app.models.safety import Incident, IncidentStatus, SosAlert
from app.providers.sms.sandbox import SandboxSmsProvider
from app.services.wallet_service import WalletService
from tests.api.test_booking_acceptance_api import World, _driver, _passenger, _world

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]

WITHDRAWALS = "/api/v1/wallet/withdrawals"
SOS = "/api/v1/sos"


@pytest.fixture(autouse=True)
def _clear_sandbox() -> Iterator[None]:
    SandboxSmsProvider.clear()
    yield
    SandboxSmsProvider.clear()


@pytest.fixture
async def world(seed_identity_data: None, require_redis: None) -> World:
    return await _world(datetime.now(UTC) + timedelta(minutes=10))


async def _user_id(client: AsyncClient, headers: dict[str, str]) -> uuid.UUID:
    me = await client.get("/api/v1/users/me", headers=headers)
    return uuid.UUID(me.json()["id"])


async def _funded(client: AsyncClient, amount: str) -> tuple[dict[str, str], uuid.UUID]:
    headers = await _passenger(client)
    user_id = await _user_id(client, headers)
    async with get_session_factory()() as session:
        await WalletService(session).credit(
            user_id,
            amount=Decimal(amount),
            reference_type=WalletReferenceType.WALLET_TOPUP,
            reference_id=None,
            description="Test money",
        )
        await session.commit()
    return headers, user_id


async def _withdraw(
    client: AsyncClient,
    headers: dict[str, str],
    amount: str,
    key: str | None = None,
    number: str = "0244000001",
) -> Response:
    if key is not None:
        headers = {**headers, "Idempotency-Key": key}
    return await client.post(
        WITHDRAWALS,
        headers=headers,
        json={"amount": amount, "channel": "mtn_momo", "destination_phone_number": number},
    )


async def _count(model: type, column: object, value: uuid.UUID) -> int:
    async with get_session_factory()() as session:
        found = await session.scalar(
            select(func.count()).select_from(model).where(column == value)  # type: ignore[arg-type]
        )
        return int(found or 0)


class TestWithdrawals:
    async def test_a_resend_returns_the_first_request(
        self, client: AsyncClient, seed_identity_data: None, require_redis: None
    ) -> None:
        headers, user_id = await _funded(client, "100.00")
        key = str(uuid.uuid4())
        first = await _withdraw(client, headers, "60.00", key)
        # The same number, written another way.
        again = await _withdraw(client, headers, "60", key, number="+233 24 400 0001")
        assert first.status_code == again.status_code == 201, again.text
        assert first.json()["id"] == again.json()["id"]
        assert first.json()["destination_phone_number"] == "+233244000001"
        assert await _count(WithdrawalRequest, WithdrawalRequest.user_id, user_id) == 1

    async def test_two_sent_at_once_file_one(
        self, client: AsyncClient, seed_identity_data: None, require_redis: None
    ) -> None:
        headers, user_id = await _funded(client, "100.00")
        key = str(uuid.uuid4())
        answers = await asyncio.gather(
            *(_withdraw(client, headers, "20.00", key) for _ in range(4))
        )
        assert {a.status_code for a in answers} == {201}, [a.text for a in answers]
        assert len({a.json()["id"] for a in answers}) == 1
        assert await _count(WithdrawalRequest, WithdrawalRequest.user_id, user_id) == 1

    async def test_the_same_key_for_another_payout_is_refused(
        self, client: AsyncClient, seed_identity_data: None, require_redis: None
    ) -> None:
        headers, _ = await _funded(client, "100.00")
        key = str(uuid.uuid4())
        assert (await _withdraw(client, headers, "20.00", key)).status_code == 201
        assert (await _withdraw(client, headers, "30.00", key)).status_code == 409
        other_number = await _withdraw(client, headers, "20.00", key, number="0244000002")
        assert other_number.status_code == 409

    async def test_a_key_belongs_to_one_person(
        self, client: AsyncClient, seed_identity_data: None, require_redis: None
    ) -> None:
        key = str(uuid.uuid4())
        mine, _ = await _funded(client, "50.00")
        theirs, _ = await _funded(client, "50.00")
        first = await _withdraw(client, mine, "20.00", key)
        second = await _withdraw(client, theirs, "20.00", key)
        assert first.status_code == second.status_code == 201
        assert first.json()["id"] != second.json()["id"]

    async def test_waiting_requests_never_ask_for_more_than_the_balance(
        self, client: AsyncClient, seed_identity_data: None, require_redis: None
    ) -> None:
        headers, _ = await _funded(client, "100.00")
        assert (await _withdraw(client, headers, "70.00")).status_code == 201
        refused = await _withdraw(client, headers, "40.00")
        assert refused.status_code == 409, refused.text
        error = refused.json()["error"]
        assert error["code"] == "WITHDRAWAL_EXCEEDS_BALANCE"
        assert error["details"]["awaiting_approval"] == "70.00"
        assert "GHS 30.00 more" in error["message"]
        assert (await _withdraw(client, headers, "30.00")).status_code == 201

    async def test_different_requests_sent_together_cannot_overdraw(
        self, client: AsyncClient, seed_identity_data: None, require_redis: None
    ) -> None:
        headers, _ = await _funded(client, "100.00")
        answers = await asyncio.gather(*(_withdraw(client, headers, "60.00") for _ in range(3)))
        assert sorted(a.status_code for a in answers) == [201, 409, 409]

    async def test_a_number_that_is_not_one_is_refused(
        self, client: AsyncClient, seed_identity_data: None, require_redis: None
    ) -> None:
        headers, _ = await _funded(client, "100.00")
        refused = await _withdraw(client, headers, "20.00", number="12345")
        assert refused.status_code == 422, refused.text


async def _with_contact(client: AsyncClient) -> tuple[dict[str, str], str]:
    headers = await _passenger(client)
    added = await client.post(
        "/api/v1/users/me/emergency-contacts",
        headers=headers,
        json={"name": "Ama", "phone_number": "0244000093"},
    )
    assert added.status_code == 201, added.text
    return headers, added.json()["phone_number"]


class TestSos:
    async def test_a_resend_texts_the_contacts_once(
        self, client: AsyncClient, seed_identity_data: None, require_redis: None
    ) -> None:
        headers, contact = await _with_contact(client)
        keyed = {**headers, "Idempotency-Key": str(uuid.uuid4())}
        first = await client.post(SOS, headers=keyed, json={"reason": "medical"})
        # By now the phone knows where it is.
        again = await client.post(SOS, headers=keyed, json={"latitude": 5.6, "longitude": -0.19})
        assert first.status_code == again.status_code == 201, again.text
        assert first.json()["id"] == again.json()["id"]
        assert first.json()["reason"] == "medical"
        assert len(SandboxSmsProvider.get_sent_messages(contact)) == 1
        async with get_session_factory()() as session:
            alert = await session.get(SosAlert, uuid.UUID(first.json()["id"]))
            assert alert is not None
            assert alert.location is not None

    async def test_two_sent_at_once_raise_one_alert(
        self, client: AsyncClient, seed_identity_data: None, require_redis: None
    ) -> None:
        headers, contact = await _with_contact(client)
        keyed = {**headers, "Idempotency-Key": str(uuid.uuid4())}
        answers = await asyncio.gather(
            *(client.post(SOS, headers=keyed, json={}) for _ in range(4))
        )
        assert {a.status_code for a in answers} == {201}, [a.text for a in answers]
        assert len({a.json()["id"] for a in answers}) == 1
        assert len(SandboxSmsProvider.get_sent_messages(contact)) == 1

    async def test_a_new_emergency_is_a_new_alert(
        self, client: AsyncClient, seed_identity_data: None, require_redis: None
    ) -> None:
        headers, contact = await _with_contact(client)
        ids = set()
        for _ in range(2):
            keyed = {**headers, "Idempotency-Key": str(uuid.uuid4())}
            ids.add((await client.post(SOS, headers=keyed, json={})).json()["id"])
        assert len(ids) == 2
        assert len(SandboxSmsProvider.get_sent_messages(contact)) == 2

    async def test_an_unknown_reason_is_refused(
        self, client: AsyncClient, seed_identity_data: None, require_redis: None
    ) -> None:
        headers = await _passenger(client)
        refused = await client.post(SOS, headers=headers, json={"reason": "bored"})
        assert refused.status_code == 422

    async def test_my_open_alert_until_i_am_safe(
        self, client: AsyncClient, seed_identity_data: None, require_redis: None
    ) -> None:
        headers = await _passenger(client)
        none_yet = await client.get(f"{SOS}/active", headers=headers)
        assert none_yet.status_code == 200, none_yet.text
        assert none_yet.json() is None

        raised = await client.post(SOS, headers=headers, json={})
        mine = await client.get(f"{SOS}/active", headers=headers)
        assert mine.json()["id"] == raised.json()["id"]
        # Nobody else sees it.
        someone = await _passenger(client)
        assert (await client.get(f"{SOS}/active", headers=someone)).json() is None

        await client.post(f"{SOS}/{raised.json()['id']}/resolved", headers=headers)
        assert (await client.get(f"{SOS}/active", headers=headers)).json() is None

    async def test_the_open_alert_needs_a_sign_in(self, client: AsyncClient) -> None:
        assert (await client.get(f"{SOS}/active")).status_code == 401


class TestIncidents:
    async def _report(
        self,
        client: AsyncClient,
        headers: dict[str, str],
        trip_id: uuid.UUID,
        key: str,
        description: str = "Flat tyre near Atomic",
    ) -> Response:
        return await client.post(
            f"/api/v1/trips/{trip_id}/incidents",
            headers={**headers, "Idempotency-Key": key},
            json={"incident_type": "breakdown", "description": description},
        )

    async def test_a_resend_files_one_and_keeps_the_edit(
        self, client: AsyncClient, world: World
    ) -> None:
        driver = await _driver(client, world, world.first)
        key = str(uuid.uuid4())
        first = await self._report(client, driver, world.first.trip_id, key)
        assert first.status_code == 201, first.text
        again = await self._report(
            client, driver, world.first.trip_id, key, "Two flat tyres near Atomic"
        )
        assert again.status_code == 201, again.text
        assert again.json()["id"] == first.json()["id"]
        assert again.json()["description"] == "Two flat tyres near Atomic"
        assert await _count(Incident, Incident.trip_id, world.first.trip_id) == 1

    async def test_a_reviewed_report_is_left_as_it_is(
        self, client: AsyncClient, world: World
    ) -> None:
        driver = await _driver(client, world, world.first)
        key = str(uuid.uuid4())
        first = await self._report(client, driver, world.first.trip_id, key)
        async with get_session_factory()() as session:
            incident = await session.get(Incident, uuid.UUID(first.json()["id"]))
            assert incident is not None
            incident.status = IncidentStatus.RESOLVED
            await session.commit()
        again = await self._report(client, driver, world.first.trip_id, key, "Something else")
        assert again.status_code == 201, again.text
        assert again.json()["description"] == "Flat tyre near Atomic"

    async def test_two_sent_at_once_file_one(self, client: AsyncClient, world: World) -> None:
        driver = await _driver(client, world, world.first)
        key = str(uuid.uuid4())
        answers = await asyncio.gather(
            *(self._report(client, driver, world.first.trip_id, key) for _ in range(4))
        )
        assert {a.status_code for a in answers} == {201}, [a.text for a in answers]
        assert await _count(Incident, Incident.trip_id, world.first.trip_id) == 1

    async def test_a_key_used_on_another_trip_is_refused(
        self, client: AsyncClient, world: World
    ) -> None:
        driver = await _driver(client, world, world.first)
        key = str(uuid.uuid4())
        assert (await self._report(client, driver, world.first.trip_id, key)).status_code == 201
        other = await self._report(client, driver, world.second.trip_id, key)
        assert other.status_code == 409, other.text


async def test_limits_count_per_person_not_per_connection(
    client: AsyncClient, world: World
) -> None:
    """Many phones share one carrier address: one person using up their
    tries must not stop another person's SOS or withdrawal."""
    first = await _passenger(client)
    second = await _passenger(client)
    where = {"latitude": 5.6, "longitude": -0.2}
    for path, body in (
        (SOS, where),
        (
            WITHDRAWALS,
            {"amount": "5.00", "channel": "mtn_momo", "destination_phone_number": "0244000001"},
        ),
    ):
        answers = [await client.post(path, headers=first, json=body) for _ in range(11)]
        assert [a.status_code == 429 for a in answers] == [False] * 10 + [True], path
        assert (await client.post(path, headers=second, json=body)).status_code != 429, path

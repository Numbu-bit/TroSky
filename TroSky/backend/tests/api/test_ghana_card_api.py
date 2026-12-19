"""Through the API: sending a Ghana Card, an admin checking it, and what is
deleted afterwards."""

from __future__ import annotations

import asyncio
import json
import secrets
import uuid
from collections.abc import Iterator
from dataclasses import dataclass
from typing import Any

import pytest
from fastapi import FastAPI
from httpx import AsyncClient, Response
from sqlalchemy import func, select

from app.api import dependencies as api_dependencies
from app.core.database import get_session_factory
from app.core.exceptions import ProviderError
from app.core.permissions import SystemRole
from app.models.admin import AuditLog
from app.models.identity import GhanaCardRequestStatus, GhanaCardVerification
from app.models.notifications import Notification
from app.providers.storage.sandbox import SandboxStorageProvider
from app.workers.tasks.identity import _purge_ghana_card_photos_async
from tests.api.test_admin_dashboard_api import PASSWORD, _committed_user, _login

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]

MINE = "/api/v1/users/me/ghana-card"
QUEUE = "/api/v1/admin/ghana-card-verifications"
REASON = "The photo is too blurred to read."


def _jpeg(size: int = 64) -> bytes:
    return b"\xff\xd8\xff\xe0" + secrets.token_bytes(size - 4)


def _png(size: int = 64) -> bytes:
    return b"\x89PNG\r\n\x1a\n" + secrets.token_bytes(size - 8)


def _card() -> str:
    return f"GHA-{secrets.randbelow(10**9):09d}-{secrets.randbelow(10)}"


def _masked(number: str) -> str:
    return f"GHA-•••••{number[9:]}"


def _photos(**overrides: Any) -> dict[str, Any]:
    files: dict[str, Any] = {
        "card_front": ("Ama Serwaa at home 2026-12-19.jpg", _jpeg(), "image/jpeg"),
        "selfie": ("IMG_0042.png", _png(), "image/png"),
    }
    files.update(overrides)
    return files


async def _send(
    client: AsyncClient,
    headers: dict[str, str],
    number: str,
    *,
    key: uuid.UUID | None = None,
    files: dict[str, Any] | None = None,
) -> Response:
    extra = {"Idempotency-Key": str(key)} if key else {}
    return await client.post(
        MINE,
        headers={**headers, **extra},
        data={"card_number": number},
        files=files or _photos(),
    )


@dataclass(frozen=True)
class Person:
    id: uuid.UUID
    headers: dict[str, str]


async def _person(client: AsyncClient, role: SystemRole = SystemRole.PASSENGER) -> Person:
    headers = await _login(client, await _committed_user(role))
    me = await client.get("/api/v1/users/me", headers=headers)
    return Person(uuid.UUID(me.json()["id"]), headers)


async def _requests(user_id: uuid.UUID) -> list[GhanaCardVerification]:
    async with get_session_factory()() as session:
        rows = await session.scalars(
            select(GhanaCardVerification)
            .where(GhanaCardVerification.user_id == user_id)
            .order_by(GhanaCardVerification.created_at)
        )
        return list(rows.all())


async def _waiting(client: AsyncClient, person: Person, number: str | None = None) -> uuid.UUID:
    """Send a card and return the request's id."""
    response = await _send(client, person.headers, number or _card())
    assert response.status_code == 201, response.text
    return (await _requests(person.id))[-1].id


async def _review(
    client: AsyncClient, admin: Person, request_id: uuid.UUID, **body: Any
) -> Response:
    return await client.post(f"{QUEUE}/{request_id}/review", headers=admin.headers, json=body)


async def _notes(user_id: uuid.UUID) -> list[Notification]:
    async with get_session_factory()() as session:
        rows = await session.scalars(select(Notification).where(Notification.user_id == user_id))
        return list(rows.all())


def _stored(key: str | None) -> bool:
    return key is not None and SandboxStorageProvider.get_object(key) is not None


@pytest.fixture
async def passenger(client: AsyncClient, seed_identity_data: None, require_redis: None) -> Person:
    return await _person(client)


@pytest.fixture
async def admin(client: AsyncClient, seed_identity_data: None, require_redis: None) -> Person:
    return await _person(client, SystemRole.ADMIN)


class TestSending:
    async def test_before_a_card_is_sent(self, client: AsyncClient, passenger: Person) -> None:
        response = await client.get(MINE, headers=passenger.headers)
        assert response.status_code == 200, response.text
        assert response.json() == {
            "status": "unverified",
            "card_number": None,
            "rejection_reason": None,
            "submitted_at": None,
            "verified_at": None,
        }

    async def test_a_sent_card_waits_and_shows_a_masked_number(
        self, client: AsyncClient, passenger: Person
    ) -> None:
        number = _card()
        sent = await _send(client, passenger.headers, number)
        assert sent.status_code == 201, sent.text
        body = sent.json()
        assert body["status"] == "pending"
        assert body["card_number"] == _masked(number)
        assert body["submitted_at"] is not None
        assert number not in sent.text
        assert (await client.get(MINE, headers=passenger.headers)).json() == body

    async def test_the_photos_are_stored_under_names_the_server_made(
        self, client: AsyncClient, passenger: Person
    ) -> None:
        files = _photos()
        assert (await _send(client, passenger.headers, _card(), files=files)).status_code == 201
        (request,) = await _requests(passenger.id)
        for key, part, ending in (
            (request.card_front_key, "card_front", "-card-front.jpg"),
            (request.selfie_key, "selfie", "-selfie.png"),
        ):
            assert key is not None
            assert key.startswith(f"identity/{passenger.id}/")
            assert key.endswith(ending)
            assert "Ama" not in key
            assert "IMG" not in key
            stored = SandboxStorageProvider.get_object(key)
            assert stored is not None
            assert stored[0] == files[part][1]

    @pytest.mark.parametrize("number", ["GHA-12345678-0", "123456789", "GHA-1234567890", " "])
    async def test_a_bad_number_is_refused(
        self, client: AsyncClient, passenger: Person, number: str
    ) -> None:
        response = await _send(client, passenger.headers, number)
        assert response.status_code == 422
        error = response.json()["error"]
        assert error["details"]["param"] == "card_number"
        assert "GHA-123456789-0" in error["message"]
        assert await _requests(passenger.id) == []

    @pytest.mark.parametrize(
        ("part", "file"),
        [
            ("card_front", ("card.pdf", b"%PDF-1.7 not a photo", "application/pdf")),
            ("selfie", ("me.jpg", b"<html>not a photo</html>", "image/jpeg")),
            ("selfie", ("me.png", b"", "image/png")),
            ("card_front", ("card.jpg", _jpeg(5 * 1024 * 1024 + 1), "image/jpeg")),
        ],
        ids=["a-pdf", "not-really-a-jpeg", "empty", "over-5-mb"],
    )
    async def test_a_bad_photo_is_refused_by_name(
        self, client: AsyncClient, passenger: Person, part: str, file: tuple[str, bytes, str]
    ) -> None:
        response = await _send(client, passenger.headers, _card(), files=_photos(**{part: file}))
        assert response.status_code == 422, response.text
        error = response.json()["error"]
        assert error["code"] == "FILE_VALIDATION_ERROR"
        assert error["details"]["param"] == part
        assert await _requests(passenger.id) == []

    async def test_two_large_photos_fit_in_one_request(
        self, client: AsyncClient, passenger: Person
    ) -> None:
        """More together than any other request may send (5 MB)."""
        three_mb = 3 * 1024 * 1024
        files = _photos(
            card_front=("a.jpg", _jpeg(three_mb), "image/jpeg"),
            selfie=("b.jpg", _jpeg(three_mb), "image/jpeg"),
        )
        response = await _send(client, passenger.headers, _card(), files=files)
        assert response.status_code == 201, response.text

    async def test_a_second_card_must_wait_for_the_first(
        self, client: AsyncClient, passenger: Person
    ) -> None:
        await _waiting(client, passenger)
        response = await _send(client, passenger.headers, _card())
        assert response.status_code == 409
        assert response.json()["error"]["code"] == "GHANA_CARD_ALREADY_SUBMITTED"

    async def test_a_resend_with_the_same_key_gets_the_same_answer(
        self, client: AsyncClient, passenger: Person
    ) -> None:
        key, number, files = uuid.uuid4(), _card(), _photos()
        first = await _send(client, passenger.headers, number, key=key, files=files)
        again = await _send(client, passenger.headers, number, key=key, files=files)
        assert (first.status_code, again.status_code) == (201, 201)
        assert again.json() == first.json()
        assert len(await _requests(passenger.id)) == 1

    async def test_the_same_key_with_other_photos_is_refused(
        self, client: AsyncClient, passenger: Person
    ) -> None:
        key, number = uuid.uuid4(), _card()
        await _send(client, passenger.headers, number, key=key)
        response = await _send(client, passenger.headers, number, key=key)
        assert response.status_code == 409
        assert response.json()["error"]["code"] == "IDEMPOTENCY_KEY_REUSED"

    async def test_two_at_once_leave_one_request_and_no_stray_photos(
        self, client: AsyncClient, passenger: Person
    ) -> None:
        responses = await asyncio.gather(
            *(_send(client, passenger.headers, _card()) for _ in range(2))
        )
        assert sorted(r.status_code for r in responses) == [201, 409]
        (request,) = await _requests(passenger.id)
        kept = {
            key
            for key in SandboxStorageProvider._objects
            if key.startswith(f"identity/{passenger.id}/")
        }
        assert kept == {request.card_front_key, request.selfie_key}

    async def test_three_tries_a_day(
        self, client: AsyncClient, passenger: Person, admin: Person
    ) -> None:
        for _ in range(3):
            request_id = await _waiting(client, passenger)
            rejected = await _review(client, admin, request_id, decision="rejected", reason=REASON)
            assert rejected.status_code == 200, rejected.text
        response = await _send(client, passenger.headers, _card())
        assert response.status_code == 409
        assert response.json()["error"]["code"] == "GHANA_CARD_TOO_MANY_TRIES"

    async def test_five_requests_a_day_for_each_person(
        self, client: AsyncClient, passenger: Person
    ) -> None:
        codes = [
            (await _send(client, passenger.headers, "not a number")).status_code for _ in range(6)
        ]
        assert codes == [422] * 5 + [429]
        # Counted per person, not per network: the next one is unaffected.
        someone_else = await _person(client)
        response = await _send(client, someone_else.headers, _card())
        assert response.status_code == 201, response.text


class TestReviewing:
    async def test_the_queue_shows_the_longest_waiting_first_and_masks_numbers(
        self, client: AsyncClient, admin: Person
    ) -> None:
        first, second = await _person(client), await _person(client)
        numbers = [_card(), _card()]
        ids = [
            str(await _waiting(client, person, number))
            for person, number in zip((first, second), numbers, strict=True)
        ]
        listed: list[dict[str, Any]] = []
        while True:
            response = await client.get(
                QUEUE,
                headers=admin.headers,
                params={"status": "pending", "limit": 100, "offset": len(listed)},
            )
            assert response.status_code == 200, response.text
            assert all(number not in response.text for number in numbers)
            page = response.json()
            listed += page["items"]
            if not page["items"] or len(listed) >= page["total"]:
                break
        assert {item["status"] for item in listed} == {"pending"}
        order = [item["id"] for item in listed if item["id"] in ids]
        assert order == ids
        mine = next(item for item in listed if item["id"] == ids[0])
        assert mine["card_number"] == _masked(numbers[0])
        assert mine["user_id"] == str(first.id)

    async def test_an_unknown_status_is_refused(self, client: AsyncClient, admin: Person) -> None:
        response = await client.get(QUEUE, headers=admin.headers, params={"status": "maybe"})
        assert response.status_code == 422

    async def test_opening_one_shows_the_number_and_five_minute_links(
        self, client: AsyncClient, passenger: Person, admin: Person
    ) -> None:
        number = _card()
        request_id = await _waiting(client, passenger, number)
        response = await client.get(f"{QUEUE}/{request_id}", headers=admin.headers)
        assert response.status_code == 200, response.text
        body = response.json()
        assert body["card_number"] == number
        assert body["tries"] == 1
        assert body["verifies_another_account"] is False
        for url in (body["photos"]["card_front_url"], body["photos"]["selfie_url"]):
            assert f"identity/{passenger.id}/" in url
            assert url.endswith("expires_in=300")

    async def test_approving_verifies_the_account(
        self, client: AsyncClient, passenger: Person, admin: Person
    ) -> None:
        number = _card()
        request_id = await _waiting(client, passenger, number)
        response = await _review(client, admin, request_id, decision="approved")
        assert response.status_code == 200, response.text
        assert response.json()["status"] == "approved"
        assert response.json()["reviewed_by"] == str(admin.id)

        standing = (await client.get(MINE, headers=passenger.headers)).json()
        assert standing["status"] == "verified"
        assert standing["card_number"] == _masked(number)
        assert standing["verified_at"] is not None
        assert standing["submitted_at"] is not None

        me = await client.get("/api/v1/users/me", headers=passenger.headers)
        assert me.json()["profile"]["ghana_card_verified"] is True
        assert me.json()["profile"]["ghana_card_number"] == _masked(number)

        (note,) = await _notes(passenger.id)
        assert note.title == "Your Ghana Card is verified"
        assert note.data == {"type": "ghana_card_reviewed", "status": "verified"}

        again = await _send(client, passenger.headers, _card())
        assert again.status_code == 409
        assert again.json()["error"]["code"] == "GHANA_CARD_ALREADY_VERIFIED"

    async def test_rejecting_deletes_the_photos_and_says_why(
        self, client: AsyncClient, passenger: Person, admin: Person
    ) -> None:
        request_id = await _waiting(client, passenger)
        (before,) = await _requests(passenger.id)
        assert _stored(before.card_front_key)
        assert _stored(before.selfie_key)

        response = await _review(client, admin, request_id, decision="rejected", reason=REASON)
        assert response.status_code == 200, response.text
        assert response.json()["status"] == "rejected"

        assert not _stored(before.card_front_key)
        assert not _stored(before.selfie_key)
        (after,) = await _requests(passenger.id)
        assert (after.card_front_key, after.selfie_key) == (None, None)
        opened = await client.get(f"{QUEUE}/{request_id}", headers=admin.headers)
        assert opened.json()["photos"] is None

        standing = (await client.get(MINE, headers=passenger.headers)).json()
        assert standing["status"] == "rejected"
        assert standing["rejection_reason"] == REASON
        assert standing["verified_at"] is None
        (note,) = await _notes(passenger.id)
        assert note.title == "We couldn't verify your Ghana Card"
        assert note.body == f"{REASON} You can send it again from your profile."

        assert (await _send(client, passenger.headers, _card())).status_code == 201
        assert (await client.get(MINE, headers=passenger.headers)).json()["status"] == "pending"

    async def test_rejecting_needs_a_reason(
        self, client: AsyncClient, passenger: Person, admin: Person
    ) -> None:
        request_id = await _waiting(client, passenger)
        response = await _review(client, admin, request_id, decision="rejected")
        assert response.status_code == 422
        assert response.json()["error"]["details"]["param"] == "reason"
        assert (await _requests(passenger.id))[0].status == GhanaCardRequestStatus.PENDING

    async def test_a_decision_is_final(
        self, client: AsyncClient, passenger: Person, admin: Person
    ) -> None:
        request_id = await _waiting(client, passenger)
        assert (await _review(client, admin, request_id, decision="approved")).status_code == 200
        response = await _review(client, admin, request_id, decision="rejected", reason=REASON)
        assert response.status_code == 409
        assert response.json()["error"]["code"] == "GHANA_CARD_ALREADY_REVIEWED"
        assert len(await _notes(passenger.id)) == 1

    async def test_an_unknown_request_is_not_found(
        self, client: AsyncClient, admin: Person
    ) -> None:
        missing = uuid.uuid4()
        assert (await client.get(f"{QUEUE}/{missing}", headers=admin.headers)).status_code == 404
        assert (await _review(client, admin, missing, decision="approved")).status_code == 404


class TestOneCardOneAccount:
    async def test_a_card_that_verifies_someone_else_cannot_be_approved(
        self, client: AsyncClient, passenger: Person, admin: Person
    ) -> None:
        number, other = _card(), await _person(client)
        approved = await _review(
            client, admin, await _waiting(client, other, number), decision="approved"
        )
        assert approved.status_code == 200, approved.text

        # Taken like any other: the sender isn't told whose card it is.
        request_id = await _waiting(client, passenger, number)
        opened = await client.get(f"{QUEUE}/{request_id}", headers=admin.headers)
        assert opened.json()["verifies_another_account"] is True

        response = await _review(client, admin, request_id, decision="approved")
        assert response.status_code == 409
        assert response.json()["error"]["code"] == "GHANA_CARD_IN_USE"
        assert (await client.get(MINE, headers=passenger.headers)).json()["status"] == "pending"
        assert await _notes(passenger.id) == []

        rejected = await _review(client, admin, request_id, decision="rejected", reason=REASON)
        assert rejected.status_code == 200, rejected.text

    async def test_two_approvals_of_one_card_at_once(
        self, client: AsyncClient, admin: Person
    ) -> None:
        number = _card()
        people = [await _person(client), await _person(client)]
        ids = [await _waiting(client, person, number) for person in people]
        responses = await asyncio.gather(
            *(_review(client, admin, request_id, decision="approved") for request_id in ids)
        )
        assert sorted(r.status_code for r in responses) == [200, 409]


class TestAuditTrail:
    async def test_looking_and_deciding_are_recorded_without_the_number(
        self, client: AsyncClient, passenger: Person, admin: Person
    ) -> None:
        number = _card()
        request_id = await _waiting(client, passenger, number)
        await client.get(f"{QUEUE}/{request_id}", headers=admin.headers)
        await _review(client, admin, request_id, decision="approved")
        async with get_session_factory()() as session:
            rows = list(
                (
                    await session.scalars(
                        select(AuditLog).where(AuditLog.actor_user_id == admin.id)
                    )
                ).all()
            )
        looked = [row for row in rows if row.action == "view_ghana_card_verification"]
        assert [(row.method, row.entity_id) for row in looked] == [("GET", str(request_id))]
        assert looked[0].path == "/api/v1/admin/ghana-card-verifications/{request_id}"
        decided = [row for row in rows if row.action == "review_ghana_card_verification"]
        assert {"ghana_card_verifications", "user_profiles"} <= {row.entity_type for row in decided}
        for row in rows:
            assert number not in json.dumps([row.before, row.after, row.reason])


class _StorageThatCannotDelete(SandboxStorageProvider):
    async def delete_object(self, key: str) -> None:
        raise ProviderError("Failed to delete the stored file.")


@pytest.fixture
def _storage_cannot_delete(app_instance: FastAPI) -> Iterator[None]:
    overrides = app_instance.dependency_overrides
    dependency = api_dependencies.get_storage_provider_dep
    usual = overrides[dependency]
    overrides[dependency] = _StorageThatCannotDelete
    yield
    overrides[dependency] = usual


class TestPhotosNobodyMayKeep:
    @pytest.mark.usefixtures("_storage_cannot_delete")
    async def test_the_purge_deletes_what_a_rejection_could_not(
        self, client: AsyncClient, passenger: Person, admin: Person
    ) -> None:
        request_id = await _waiting(client, passenger)
        response = await _review(client, admin, request_id, decision="rejected", reason=REASON)
        assert response.status_code == 200, response.text
        (left,) = await _requests(passenger.id)
        assert left.status == GhanaCardRequestStatus.REJECTED
        assert _stored(left.card_front_key)

        outcomes = await _purge_ghana_card_photos_async(_StorageThatCannotDelete())
        assert outcomes["failed"] >= 1
        assert _stored(left.card_front_key)

        outcomes = await _purge_ghana_card_photos_async(SandboxStorageProvider())
        assert outcomes["purged"] >= 1
        assert not _stored(left.card_front_key)
        assert not _stored(left.selfie_key)
        (after,) = await _requests(passenger.id)
        assert (after.card_front_key, after.selfie_key) == (None, None)

    async def test_a_waiting_or_approved_card_keeps_its_photos(
        self, client: AsyncClient, passenger: Person, admin: Person
    ) -> None:
        request_id = await _waiting(client, passenger)
        await _purge_ghana_card_photos_async(SandboxStorageProvider())
        assert _stored((await _requests(passenger.id))[0].card_front_key)
        await _review(client, admin, request_id, decision="approved")
        await _purge_ghana_card_photos_async(SandboxStorageProvider())
        assert _stored((await _requests(passenger.id))[0].card_front_key)

    async def test_deleting_the_account_removes_the_card_and_frees_it(
        self, client: AsyncClient, passenger: Person, admin: Person
    ) -> None:
        number = _card()
        request_id = await _waiting(client, passenger, number)
        assert (await _review(client, admin, request_id, decision="approved")).status_code == 200
        (kept,) = await _requests(passenger.id)

        deleted = await client.request(
            "DELETE", "/api/v1/users/me", headers=passenger.headers, json={"password": PASSWORD}
        )
        assert deleted.status_code == 200, deleted.text
        opened = await client.get(f"{QUEUE}/{request_id}", headers=admin.headers)
        assert opened.status_code == 404

        await _purge_ghana_card_photos_async(SandboxStorageProvider())
        assert not _stored(kept.card_front_key)
        assert not _stored(kept.selfie_key)
        async with get_session_factory()() as session:
            left = await session.scalar(
                select(func.count(GhanaCardVerification.id)).where(
                    GhanaCardVerification.user_id == passenger.id
                )
            )
        assert left == 0

        newcomer = await _person(client)
        approved = await _review(
            client, admin, await _waiting(client, newcomer, number), decision="approved"
        )
        assert approved.status_code == 200, approved.text

    async def test_it_is_scheduled(self) -> None:
        from app.workers.celery_app import celery_app

        assert (
            celery_app.conf.beat_schedule["purge-ghana-card-photos"]["task"]
            == "app.workers.tasks.identity.purge_ghana_card_photos"
        )

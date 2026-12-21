"""A driver's papers, over HTTP: sent by the driver, checked one by one by an
admin, and needed before the driver can be approved."""

from __future__ import annotations

import uuid
from dataclasses import dataclass
from datetime import UTC, date, datetime, timedelta

import pytest
from httpx import AsyncClient, Response

from app.core.permissions import SystemRole
from tests.api.test_admin_dashboard_api import _committed_user, _login

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]

JPEG = b"\xff\xd8\xff\xe0fake-bytes"
DOCUMENTS = "/api/v1/drivers/me/documents"
# What the app sends: both sides of the licence and the card, and one photo.
FULL_SET = [
    ("driver_license", "front"),
    ("driver_license", "back"),
    ("ghana_card", "front"),
    ("ghana_card", "back"),
    ("profile_photo", None),
]


def _today() -> date:
    return datetime.now(UTC).date()


@dataclass(frozen=True)
class NewDriver:
    headers: dict[str, str]
    driver_id: str


@pytest.fixture
async def admin(client: AsyncClient, seed_identity_data: None, require_redis: None):
    return await _login(client, await _committed_user(SystemRole.ADMIN))


@pytest.fixture
async def driver(client: AsyncClient, seed_identity_data: None, require_redis: None) -> NewDriver:
    return await _new_driver(client)


async def _new_driver(client: AsyncClient) -> NewDriver:
    headers = await _login(client, await _committed_user(SystemRole.PASSENGER))
    response = await client.post(
        "/api/v1/drivers/me",
        headers=headers,
        json={
            "license_number": f"GHA-{uuid.uuid4().hex[:8]}",
            "license_expiry": (_today() + timedelta(days=365)).isoformat(),
        },
    )
    assert response.status_code == 201, response.text
    return NewDriver(headers, response.json()["id"])


async def _upload(
    client: AsyncClient, driver: NewDriver, document_type: str, side: str | None = None
) -> Response:
    data = {"document_type": document_type}
    if side is not None:
        data["side"] = side
    if document_type != "profile_photo":
        data["expiry_date"] = (_today() + timedelta(days=200)).isoformat()
    return await client.post(
        DOCUMENTS,
        headers=driver.headers,
        data=data,
        files={"file": (f"{document_type}.jpg", JPEG, "image/jpeg")},
    )


async def _review(client: AsyncClient, admin: dict[str, str], document_id: str, **body: object):
    response = await client.post(
        f"/api/v1/admin/documents/{document_id}/review", headers=admin, json=body
    )
    assert response.status_code == 200, response.text


async def _approve(client: AsyncClient, admin: dict[str, str], driver: NewDriver) -> Response:
    return await client.post(
        f"/api/v1/admin/drivers/{driver.driver_id}/approve", headers=admin, json={}
    )


async def _inbox(client: AsyncClient, driver: NewDriver) -> list[dict]:
    """Newest first."""
    response = await client.get("/api/v1/notifications", headers=driver.headers)
    assert response.status_code == 200, response.text
    return response.json()["items"]


class TestApprovingADriver:
    async def test_from_first_upload_to_approved(
        self, client: AsyncClient, admin: dict[str, str], driver: NewDriver
    ) -> None:
        refused = await _approve(client, admin, driver)
        assert refused.status_code == 409, refused.text
        error = refused.json()["error"]
        assert error["code"] == "DRIVER_DOCUMENTS_INCOMPLETE"
        assert [d["state"] for d in error["details"]["documents"]] == ["missing"] * 3

        uploaded = {}
        for document_type, side in FULL_SET:
            response = await _upload(client, driver, document_type, side)
            assert response.status_code == 201, response.text
            uploaded[(document_type, side)] = response.json()["id"]

        waiting = (await _approve(client, admin, driver)).json()["error"]["details"]["documents"]
        assert [(d["document_type"], d["side"]) for d in waiting] == FULL_SET
        assert {d["state"] for d in waiting} == {"in_review"}

        last = uploaded.pop(("ghana_card", "back"))
        for document_id in uploaded.values():
            await _review(client, admin, document_id, decision="approved")
        refused = await _approve(client, admin, driver)
        assert refused.status_code == 409
        assert "Ghana Card (back): not approved yet." in refused.json()["error"]["message"]

        await _review(client, admin, last, decision="approved")
        approved = await _approve(client, admin, driver)
        assert approved.status_code == 200, approved.text
        assert approved.json()["status"] == "approved"

    async def test_an_expired_paper_is_refused(
        self, client: AsyncClient, admin: dict[str, str], driver: NewDriver
    ) -> None:
        for document_type in ("driver_license", "ghana_card", "profile_photo"):
            document = (await _upload(client, driver, document_type)).json()
            past = {"expiry_date": (_today() - timedelta(days=1)).isoformat()}
            await _review(
                client,
                admin,
                document["id"],
                decision="approved",
                **(past if document_type == "ghana_card" else {}),
            )

        refused = await _approve(client, admin, driver)

        assert refused.status_code == 409
        assert refused.json()["error"]["details"]["documents"] == [
            {"document_type": "ghana_card", "side": None, "state": "expired"}
        ]
        # Told to renew it, not that it was approved.
        about_the_card = [n["body"] for n in await _inbox(client, driver) if "Card" in n["body"]]
        assert len(about_the_card) == 1
        assert about_the_card[0].startswith("Please upload your Ghana Card again. It expired on")

    async def test_a_refusal_changes_nothing(
        self, client: AsyncClient, admin: dict[str, str], driver: NewDriver
    ) -> None:
        await _approve(client, admin, driver)
        profile = await client.get("/api/v1/drivers/me", headers=driver.headers)
        assert profile.json()["status"] == "pending"


class TestSides:
    async def test_the_side_comes_back_to_the_driver_and_the_admin(
        self, client: AsyncClient, admin: dict[str, str], driver: NewDriver
    ) -> None:
        front = await _upload(client, driver, "ghana_card", "front")
        assert front.json()["side"] == "front"
        whole = await _upload(client, driver, "driver_license")
        assert whole.json()["side"] is None

        mine = (await client.get(DOCUMENTS, headers=driver.headers)).json()
        assert {d["document_type"]: d["side"] for d in mine} == {
            "ghana_card": "front",
            "driver_license": None,
        }
        detail = await client.get(f"/api/v1/admin/drivers/{driver.driver_id}", headers=admin)
        assert {d["document_type"]: d["side"] for d in detail.json()["documents"]} == {
            "ghana_card": "front",
            "driver_license": None,
        }

    async def test_there_are_only_two(self, client: AsyncClient, driver: NewDriver) -> None:
        response = await _upload(client, driver, "ghana_card", "left")
        assert response.status_code == 422


class TestUploadLimit:
    async def test_the_eleventh_in_an_hour_waits(
        self, client: AsyncClient, driver: NewDriver
    ) -> None:
        for _ in range(10):
            response = await _upload(client, driver, "profile_photo")
            assert response.status_code == 201, response.text
        refused = await _upload(client, driver, "profile_photo")
        assert refused.status_code == 429, refused.text

        # Counted per driver, and only uploads: reading still works.
        assert (await client.get(DOCUMENTS, headers=driver.headers)).status_code == 200
        other = await _new_driver(client)
        assert (await _upload(client, other, "profile_photo")).status_code == 201


class TestTellingTheDriver:
    async def test_approved(
        self, client: AsyncClient, admin: dict[str, str], driver: NewDriver
    ) -> None:
        document = (await _upload(client, driver, "driver_license", "front")).json()
        await _review(client, admin, document["id"], decision="approved")

        [note] = await _inbox(client, driver)

        assert note["title"] == "Document approved"
        assert note["body"] == "Your driver's licence (front) has been approved."
        assert note["topic"] == "account"
        assert note["deep_link"] == "/driver/documents"
        assert note["data"] == {
            "type": "document_approved",
            "driver_id": driver.driver_id,
            "document_type": "driver_license",
            "document_id": document["id"],
            "side": "front",
        }

    async def test_correcting_the_date_is_not_news(
        self, client: AsyncClient, admin: dict[str, str], driver: NewDriver
    ) -> None:
        document = (await _upload(client, driver, "driver_license")).json()
        for days in (300, 400):
            expiry = (_today() + timedelta(days=days)).isoformat()
            await _review(client, admin, document["id"], decision="approved", expiry_date=expiry)
        assert len(await _inbox(client, driver)) == 1

    async def test_sent_back_with_the_reason(
        self, client: AsyncClient, admin: dict[str, str], driver: NewDriver
    ) -> None:
        document = (await _upload(client, driver, "ghana_card", "back")).json()
        reason = "The photo is too blurred to read."
        await _review(client, admin, document["id"], decision="rejected", rejection_reason=reason)

        [note] = await _inbox(client, driver)

        assert note["body"] == f"Please upload your Ghana Card (back) again. {reason}"
        assert note["deep_link"] == "/driver/documents"
        assert note["data"]["type"] == "documents_requested"
        assert note["data"]["document_types"] == ["ghana_card"]
        assert note["data"]["document_id"] == document["id"]
        assert note["data"]["side"] == "back"

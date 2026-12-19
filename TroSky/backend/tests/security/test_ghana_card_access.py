"""Who may see or decide on someone's Ghana Card: only staff with
``identity:verify``, and never on their own card."""

from __future__ import annotations

import uuid

import pytest
from httpx import AsyncClient
from sqlalchemy import select

from app.core.database import get_session_factory
from app.core.permissions import Permission, SystemRole
from app.models.identity import Permission as PermissionModel
from app.models.identity import UserPermission
from tests.api.test_ghana_card_api import MINE, QUEUE, Person, _person, _requests, _review, _waiting

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


@pytest.fixture(autouse=True)
def _services(seed_identity_data: None, require_redis: None) -> None:
    """Every test here needs the database, its roles, and Redis."""


async def _staff(client: AsyncClient, *permissions: Permission) -> Person:
    person = await _person(client, SystemRole.STAFF)
    async with get_session_factory()() as session:
        for permission in permissions:
            permission_id = await session.scalar(
                select(PermissionModel.id).where(PermissionModel.code == permission.value)
            )
            session.add(UserPermission(user_id=person.id, permission_id=permission_id))
        await session.commit()
    return person


async def _answers(client: AsyncClient, headers: dict[str, str], request_id: uuid.UUID) -> set[int]:
    return {
        (await client.get(QUEUE, headers=headers)).status_code,
        (await client.get(f"{QUEUE}/{request_id}", headers=headers)).status_code,
        (
            await client.post(
                f"{QUEUE}/{request_id}/review", headers=headers, json={"decision": "approved"}
            )
        ).status_code,
    }


async def test_signed_out_callers_are_turned_away(client: AsyncClient) -> None:
    assert await _answers(client, {}, uuid.uuid4()) == {401}
    assert (await client.get(MINE)).status_code == 401


async def test_only_identity_verify_opens_the_queue(client: AsyncClient) -> None:
    owner = await _person(client)
    request_id = await _waiting(client, owner)
    driver_approver = await _staff(client, Permission.DRIVERS_APPROVE, Permission.USERS_MANAGE)
    for person in (owner, await _person(client), driver_approver):
        assert await _answers(client, person.headers, request_id) == {403}

    verifier = await _staff(client, Permission.IDENTITY_VERIFY)
    assert await _answers(client, verifier.headers, request_id) == {200}


async def test_nobody_reviews_their_own_card(client: AsyncClient) -> None:
    admin = await _person(client, SystemRole.ADMIN)
    request_id = await _waiting(client, admin)
    for body in ({"decision": "approved"}, {"decision": "rejected", "reason": "Not me."}):
        response = await _review(client, admin, request_id, **body)
        assert response.status_code == 403
        assert response.json()["error"]["code"] == "OWN_GHANA_CARD"
    assert (await client.get(MINE, headers=admin.headers)).json()["status"] == "pending"

    colleague = await _person(client, SystemRole.ADMIN)
    assert (await _review(client, colleague, request_id, decision="approved")).status_code == 200
    (reviewed,) = await _requests(admin.id)
    assert reviewed.reviewed_by == colleague.id


async def test_each_person_sees_only_their_own_card(client: AsyncClient) -> None:
    owner, stranger = await _person(client), await _person(client)
    await _waiting(client, owner)
    response = await client.get(MINE, headers=stranger.headers)
    assert response.json()["status"] == "unverified"
    assert response.json()["card_number"] is None

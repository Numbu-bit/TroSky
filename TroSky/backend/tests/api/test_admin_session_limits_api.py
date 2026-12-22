"""A team member's session ends on the server after 30 idle minutes and 12
hours after signing in (``app.services.session_limits``); other accounts'
sessions are untouched. Sessions are moved back in time in the database
rather than waited out."""

from __future__ import annotations

import uuid
from datetime import UTC, datetime, timedelta

import pytest
from httpx import AsyncClient
from sqlalchemy import update

from app.core.config import get_settings
from app.core.database import get_session_factory
from app.core.permissions import SystemRole
from app.models.identity import UserSession
from tests.api.test_admin_dashboard_api import PASSWORD, _committed_user

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


async def _sign_in(client: AsyncClient, role: SystemRole) -> dict[str, str]:
    response = await client.post(
        "/api/v1/auth/login",
        json={"identifier": await _committed_user(role), "password": PASSWORD},
    )
    assert response.status_code == 200, response.text
    return response.json()


def _bearer(tokens: dict[str, str]) -> dict[str, str]:
    return {"Authorization": f"Bearer {tokens['access_token']}"}


async def _age(session_id: str, *, signed_in: timedelta, last_seen: timedelta) -> None:
    now = datetime.now(UTC)
    async with get_session_factory()() as session:
        await session.execute(
            update(UserSession)
            .where(UserSession.id == uuid.UUID(session_id))
            .values(created_at=now - signed_in, last_seen_at=now - last_seen)
        )
        await session.commit()


async def _stored(session_id: str) -> UserSession:
    async with get_session_factory()() as session:
        record = await session.get(UserSession, uuid.UUID(session_id))
        assert record is not None
        return record


@pytest.fixture
async def ready(seed_identity_data: None, require_redis: None) -> None:
    return None


class TestIdle:
    async def test_after_30_idle_minutes_the_next_request_signs_them_out(
        self, client: AsyncClient, ready: None
    ) -> None:
        tokens = await _sign_in(client, SystemRole.ADMIN)
        await _age(
            tokens["session_id"], signed_in=timedelta(hours=1), last_seen=timedelta(minutes=31)
        )

        ended = await client.get("/api/v1/admin/me", headers=_bearer(tokens))
        again = await client.get("/api/v1/admin/me", headers=_bearer(tokens))
        refreshed = await client.post(
            "/api/v1/auth/refresh", json={"refresh_token": tokens["refresh_token"]}
        )

        assert ended.status_code == 401, ended.text
        assert ended.json()["error"]["code"] == "SESSION_EXPIRED"
        assert ended.json()["error"]["details"] == {"reason": "admin_session_idle"}
        assert again.status_code == 401  # revoked for good, not just refused once
        assert refreshed.status_code == 401
        record = await _stored(tokens["session_id"])
        assert (record.revoked_at is not None, record.revoked_reason) == (
            True,
            "admin_session_idle",
        )

    async def test_a_refresh_alone_also_finds_it_idle(
        self, client: AsyncClient, ready: None
    ) -> None:
        tokens = await _sign_in(client, SystemRole.STAFF)
        await _age(
            tokens["session_id"], signed_in=timedelta(hours=1), last_seen=timedelta(minutes=31)
        )

        refreshed = await client.post(
            "/api/v1/auth/refresh", json={"refresh_token": tokens["refresh_token"]}
        )

        assert refreshed.status_code == 401, refreshed.text
        assert refreshed.json()["error"]["code"] == "SESSION_EXPIRED"

    async def test_a_refresh_is_not_activity_for_the_team(
        self, client: AsyncClient, ready: None
    ) -> None:
        tokens = await _sign_in(client, SystemRole.ADMIN)
        await _age(
            tokens["session_id"], signed_in=timedelta(hours=1), last_seen=timedelta(minutes=20)
        )
        before = (await _stored(tokens["session_id"])).last_seen_at

        refreshed = await client.post(
            "/api/v1/auth/refresh", json={"refresh_token": tokens["refresh_token"]}
        )

        assert refreshed.status_code == 200, refreshed.text
        assert (await _stored(tokens["session_id"])).last_seen_at == before


class TestLastActivityHeader:
    async def test_polling_with_an_old_activity_time_does_not_keep_it_alive(
        self, client: AsyncClient, ready: None
    ) -> None:
        tokens = await _sign_in(client, SystemRole.ADMIN)
        await _age(
            tokens["session_id"], signed_in=timedelta(hours=1), last_seen=timedelta(minutes=20)
        )
        before = (await _stored(tokens["session_id"])).last_seen_at
        last_click = int(before.timestamp() * 1000)

        polled = await client.get(
            "/api/v1/admin/me", headers={**_bearer(tokens), "X-Last-Activity": str(last_click)}
        )

        assert polled.status_code == 200, polled.text
        assert (await _stored(tokens["session_id"])).last_seen_at == before

    async def test_a_request_without_it_counts_as_activity(
        self, client: AsyncClient, ready: None
    ) -> None:
        tokens = await _sign_in(client, SystemRole.ADMIN)
        await _age(
            tokens["session_id"], signed_in=timedelta(hours=1), last_seen=timedelta(minutes=20)
        )

        used = await client.get("/api/v1/admin/me", headers=_bearer(tokens))

        assert used.status_code == 200, used.text
        seen = (await _stored(tokens["session_id"])).last_seen_at
        assert datetime.now(UTC) - seen < timedelta(minutes=1)

    async def test_the_browser_may_send_it(self, client: AsyncClient) -> None:
        preflight = await client.options(
            "/api/v1/admin/me",
            headers={
                "Origin": get_settings().cors_origins[0],
                "Access-Control-Request-Method": "GET",
                "Access-Control-Request-Headers": "authorization,x-last-activity",
            },
        )
        allowed = preflight.headers.get("access-control-allow-headers", "").lower()
        assert "x-last-activity" in allowed


class TestMaxAge:
    async def test_12_hours_after_sign_in_it_ends_however_busy(
        self, client: AsyncClient, ready: None
    ) -> None:
        tokens = await _sign_in(client, SystemRole.ADMIN)
        await _age(
            tokens["session_id"], signed_in=timedelta(hours=12, minutes=1), last_seen=timedelta(0)
        )

        ended = await client.get("/api/v1/admin/me", headers=_bearer(tokens))

        assert ended.status_code == 401, ended.text
        assert ended.json()["error"]["details"] == {"reason": "admin_session_max_age"}


class TestOtherAccounts:
    @pytest.mark.parametrize("role", [SystemRole.PASSENGER, SystemRole.FLEET_OWNER])
    async def test_keep_their_sessions(
        self, client: AsyncClient, ready: None, role: SystemRole
    ) -> None:
        tokens = await _sign_in(client, role)
        await _age(tokens["session_id"], signed_in=timedelta(days=20), last_seen=timedelta(days=3))

        me = await client.get("/api/v1/users/me", headers=_bearer(tokens))
        refreshed = await client.post(
            "/api/v1/auth/refresh", json={"refresh_token": tokens["refresh_token"]}
        )

        assert me.status_code == 200, me.text
        assert refreshed.status_code == 200, refreshed.text

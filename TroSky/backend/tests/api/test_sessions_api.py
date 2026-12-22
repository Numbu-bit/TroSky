"""The app's Devices & sessions screen (``GET /auth/sessions``): only devices
that can still act on the account are listed, and each sign-in keeps the
``User-Agent`` it came with, so a session without a device name can still be
named.
"""

from __future__ import annotations

import uuid
from datetime import UTC, datetime, timedelta

import pytest
from httpx import AsyncClient
from sqlalchemy import update

from app.core.database import get_session_factory
from app.models.identity import RefreshToken
from tests.phones import local_phone

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]

PASSWORD = "Str0ngPass"
BROWSER = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/131.0 Safari/537.36"


@pytest.fixture
async def phone(client: AsyncClient, seed_identity_data: None, require_redis: None) -> str:
    number = local_phone()
    registered = await client.post(
        "/api/v1/auth/register",
        json={"phone_number": number, "password": PASSWORD, "full_name": "Kofi Boateng"},
    )
    assert registered.status_code == 201, registered.text
    return number


async def _sign_in(
    client: AsyncClient,
    phone: str,
    *,
    device_name: str | None = None,
    user_agent: str | None = None,
    forwarded_for: str | None = None,
) -> dict:
    body: dict = {"identifier": phone, "password": PASSWORD}
    if device_name is not None:
        body["device"] = {"device_name": device_name}
    headers = {}
    if user_agent is not None:
        headers["User-Agent"] = user_agent
    if forwarded_for is not None:
        headers["X-Forwarded-For"] = forwarded_for
    response = await client.post("/api/v1/auth/login", json=body, headers=headers)
    assert response.status_code == 200, response.text
    return response.json()


def _bearer(tokens: dict) -> dict[str, str]:
    return {"Authorization": f"Bearer {tokens['access_token']}"}


async def _sessions(client: AsyncClient, tokens: dict) -> list[dict]:
    response = await client.get("/api/v1/auth/sessions", headers=_bearer(tokens))
    assert response.status_code == 200, response.text
    return response.json()


class TestOnlyDevicesThatCanStillActAreListed:
    async def test_expired_and_signed_out_sessions_are_left_out(
        self, client: AsyncClient, phone: str
    ) -> None:
        old = await _sign_in(client, phone, device_name="Old dev build")
        gone = await _sign_in(client, phone, device_name="Signed out")
        here = await _sign_in(client, phone, device_name="Android phone")
        # The old build hasn't been opened for 30 days: its refresh token ran out.
        async with get_session_factory()() as session:
            await session.execute(
                update(RefreshToken)
                .where(RefreshToken.session_id == uuid.UUID(old["session_id"]))
                .values(expires_at=datetime.now(UTC) - timedelta(minutes=1))
            )
            await session.commit()
        signed_out = await client.post("/api/v1/auth/logout", headers=_bearer(gone))

        listed = await _sessions(client, here)
        old_refresh = await client.post(
            "/api/v1/auth/refresh", json={"refresh_token": old["refresh_token"]}
        )

        assert signed_out.status_code == 204
        assert [(s["device_name"], s["is_current"]) for s in listed] == [("Android phone", True)]
        assert old_refresh.status_code == 401  # it really can't act any more

    async def test_a_device_in_use_stays_listed(self, client: AsyncClient, phone: str) -> None:
        tokens = await _sign_in(client, phone, device_name="iPhone")
        # Using the app swaps the refresh token for a new one, 30 days ahead.
        refreshed = await client.post(
            "/api/v1/auth/refresh", json={"refresh_token": tokens["refresh_token"]}
        )
        assert refreshed.status_code == 200, refreshed.text

        listed = await _sessions(client, refreshed.json())

        assert [(s["id"], s["is_current"]) for s in listed] == [(tokens["session_id"], True)]


class TestEachSignInKeepsItsUserAgent:
    async def test_saved_and_trimmed_to_255_characters(
        self, client: AsyncClient, phone: str
    ) -> None:
        web = await _sign_in(client, phone, user_agent=BROWSER)
        app = await _sign_in(client, phone, device_name="Android phone", user_agent="Dart/3.6")
        long = await _sign_in(client, phone, user_agent="Dart/3.6 " + "x" * 400)

        listed = {s["id"]: s for s in await _sessions(client, web)}

        assert (
            listed[web["session_id"]]["device_name"],
            listed[web["session_id"]]["user_agent"],
        ) == (
            None,
            BROWSER,
        )
        assert listed[app["session_id"]]["device_name"] == "Android phone"
        assert listed[app["session_id"]]["user_agent"] == "Dart/3.6"
        trimmed = listed[long["session_id"]]["user_agent"]
        assert len(trimmed) == 255
        assert trimmed.startswith("Dart/3.6 xxx")

    async def test_a_forged_forwarded_address_is_not_saved(
        self, client: AsyncClient, phone: str
    ) -> None:
        # The test client is not one of our proxies, so its X-Forwarded-For
        # is its own word and isn't believed.
        tokens = await _sign_in(client, phone, forwarded_for="203.0.113.66")

        [session] = await _sessions(client, tokens)

        assert session["ip_address"] != "203.0.113.66"

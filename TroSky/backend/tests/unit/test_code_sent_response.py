"""A code request's answer says how this server sends codes, the same for
every target: the app then says "check your email" instead of "we texted
you" while codes go by email (OTP_DELIVERY_CHANNEL=email)."""

from __future__ import annotations

import pytest
from httpx import ASGITransport, AsyncClient
from redis.exceptions import RedisError

from app.api.auth_dependencies import get_auth_service
from app.core.config import get_settings
from app.core.redis import get_redis
from app.main import create_app


class _NoRedis:
    """Every call fails at once: the rate limiter fails open (no Redis here)."""

    def __getattr__(self, name: str) -> object:
        def fail(*args: object, **kwargs: object) -> object:
            raise RedisError("no redis in this test")

        return fail


class _QuietAuth:
    async def resend_otp(self, target: str, purpose: object, channel: object) -> None:
        return None

    async def forgot_password(self, identifier: str) -> None:
        return None


@pytest.mark.parametrize("channel", ["sms", "email"])
async def test_code_requests_say_how_codes_are_sent(
    channel: str, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setattr(get_settings(), "OTP_DELIVERY_CHANNEL", channel)
    app = create_app()
    app.dependency_overrides[get_auth_service] = _QuietAuth
    app.dependency_overrides[get_redis] = _NoRedis
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://localhost") as client:
        resend = await client.post(
            "/api/v1/auth/resend-otp", json={"target": "0241234567", "purpose": "login"}
        )
        forgot = await client.post(
            "/api/v1/auth/password/forgot", json={"identifier": "0241234567"}
        )
    assert resend.status_code == 200, resend.text
    assert resend.json()["channel"] == channel
    assert forgot.status_code == 200, forgot.text
    assert forgot.json()["channel"] == channel

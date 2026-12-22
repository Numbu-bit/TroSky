"""The LiveKit adapter: what its tokens allow, and closing a room."""

from __future__ import annotations

import json

import httpx
import jwt
import pytest

from app.core.config import CallsProviderName, Settings
from app.core.exceptions import ProviderError
from app.providers.calls.factory import get_calls_provider
from app.providers.calls.livekit import LiveKitCallsProvider

SECRET = "livekit-secret-for-tests-only-32-chars"


def _settings(**overrides: object) -> Settings:
    values: dict[str, object] = {
        "SECRET_KEY": "x" * 32,
        "DATABASE_URL": "postgresql+asyncpg://u:p@localhost/db",
        "DATABASE_URL_SYNC": "postgresql://u:p@localhost/db",
        "PAYMENTS_WEBHOOK_SIGNING_SECRET": "webhook-secret-value",
        "TICKET_QR_SIGNING_SECRET": "y" * 32,
        "CALLS_PROVIDER": "livekit",
        "LIVEKIT_URL": "wss://trosky.livekit.cloud",
        "LIVEKIT_API_KEY": "APIkey",
        "LIVEKIT_API_SECRET": SECRET,
        **overrides,
    }
    return Settings(**values)  # type: ignore[arg-type]


def test_a_token_lets_one_person_talk_in_one_room() -> None:
    token = LiveKitCallsProvider(_settings()).join_token(
        room="call-1", identity="driver", ttl_seconds=60
    )

    claims = jwt.decode(token, SECRET, algorithms=["HS256"], issuer="APIkey")

    assert claims["sub"] == "driver"
    assert claims["video"] == {
        "room": "call-1",
        "roomJoin": True,
        "canSubscribe": True,
        "canPublish": True,
        "canPublishSources": ["microphone"],
        "canPublishData": False,
    }
    assert claims["roomConfig"]["maxParticipants"] == 2


@pytest.mark.parametrize("missing", ["LIVEKIT_URL", "LIVEKIT_API_KEY", "LIVEKIT_API_SECRET"])
def test_livekit_without_its_settings_does_not_start(missing: str) -> None:
    with pytest.raises(ValueError, match=missing):
        _settings(**{missing: ""})


def test_no_service_by_default() -> None:
    assert get_calls_provider(_settings(CALLS_PROVIDER=CallsProviderName.NONE)) is None


@pytest.mark.parametrize("status", [200, 404])
async def test_closing_a_room(monkeypatch: pytest.MonkeyPatch, status: int) -> None:
    asked: list[httpx.Request] = []
    _answer_with(monkeypatch, lambda request: asked.append(request) or httpx.Response(status))

    await LiveKitCallsProvider(_settings()).close_room("call-1")

    [request] = asked
    assert str(request.url) == ("https://trosky.livekit.cloud/twirp/livekit.RoomService/DeleteRoom")
    assert json.loads(request.content) == {"room": "call-1"}


async def test_a_refusal_is_a_provider_error(monkeypatch: pytest.MonkeyPatch) -> None:
    _answer_with(monkeypatch, lambda _: httpx.Response(401))
    with pytest.raises(ProviderError):
        await LiveKitCallsProvider(_settings()).close_room("call-1")


def _answer_with(monkeypatch: pytest.MonkeyPatch, answer) -> None:
    real = httpx.AsyncClient
    monkeypatch.setattr(
        httpx, "AsyncClient", lambda **kw: real(transport=httpx.MockTransport(answer), **kw)
    )

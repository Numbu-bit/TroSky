"""Hubtel's "simple messaging" request, against a stand-in for its server."""

from __future__ import annotations

import base64
import json

import httpx
import pytest
from pydantic import SecretStr

from app.core.config import Settings, get_settings
from app.core.exceptions import ProviderError
from app.providers.sms.production import HubtelSmsProvider


def _settings(**changes: object) -> Settings:
    keys: dict[str, object] = {
        "SMS_API_KEY": SecretStr("client"),
        "SMS_API_SECRET": SecretStr("secret"),
        "SMS_SENDER_ID": "TroSky",
    }
    return get_settings().model_copy(update=keys | changes)


async def test_the_request_and_a_text_that_was_sent() -> None:
    seen: list[httpx.Request] = []

    def server(request: httpx.Request) -> httpx.Response:
        seen.append(request)
        return httpx.Response(200, json={"status": 0, "messageId": "m-1", "rate": 0.03})

    provider = HubtelSmsProvider(_settings(), transport=httpx.MockTransport(server))
    result = await provider.send_sms("+233244000001", "Your code is 123456")

    assert (result.success, result.provider_reference) == (True, "m-1")
    [request] = seen
    assert str(request.url) == "https://sms.hubtel.com/v1/messages/send"
    assert request.headers["authorization"] == (
        "Basic " + base64.b64encode(b"client:secret").decode()
    )
    assert json.loads(request.content) == {
        "From": "TroSky",
        "To": "233244000001",
        "Content": "Your code is 123456",
    }


@pytest.mark.parametrize(
    "answer",
    [
        httpx.Response(401),
        httpx.Response(200, json={"status": 4, "statusDescription": "no credit"}),
        httpx.Response(200, text="<html>"),
    ],
)
async def test_anything_else_is_a_text_not_sent(answer: httpx.Response) -> None:
    provider = HubtelSmsProvider(_settings(), transport=httpx.MockTransport(lambda request: answer))
    assert not (await provider.send_sms("+233244000001", "Hello")).success


async def test_a_server_out_of_reach_and_missing_keys() -> None:
    def unreachable(request: httpx.Request) -> httpx.Response:
        raise httpx.ConnectError("no route to host")

    provider = HubtelSmsProvider(_settings(), transport=httpx.MockTransport(unreachable))
    with pytest.raises(ProviderError):
        await provider.send_sms("+233244000001", "Hello")
    with pytest.raises(ProviderError):
        HubtelSmsProvider(_settings(SMS_API_SECRET=SecretStr("")))

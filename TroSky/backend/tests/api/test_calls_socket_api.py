"""``/ws/calls``: a person's open app hears of a call the moment it rings."""

from __future__ import annotations

import pytest
from starlette.testclient import TestClient

from app.main import create_app
from app.services.call_service import calls_channel
from tests.api.test_ws_tickets_api import (  # noqa: F401 - a fixture
    _fresh_loop_clients,
    _refusal,
    _sign_in,
    _ticket,
)

pytestmark = [pytest.mark.integration, pytest.mark.usefixtures("_fresh_loop_clients")]


async def test_only_their_own_calls_arrive() -> None:
    from app.core.redis import get_redis_client

    async def publish(user_id: str, message: str) -> None:
        await get_redis_client().publish(calls_channel(user_id), message)

    with TestClient(create_app()) as http:
        mine, theirs = _sign_in(http), _sign_in(http)
        my_id, their_id = (
            http.get("/api/v1/users/me", headers=who).json()["id"] for who in (mine, theirs)
        )
        with http.websocket_connect(f"/api/v1/ws/calls?ticket={_ticket(http, mine)}") as socket:
            assert http.portal is not None
            http.portal.call(publish, their_id, "not mine")
            http.portal.call(publish, my_id, '{"status": "ringing"}')
            assert socket.receive_json() == {"status": "ringing"}


async def test_a_socket_needs_a_live_ticket() -> None:
    with TestClient(create_app()) as http:
        headers = _sign_in(http)
        ticket = _ticket(http, headers)
        assert http.post("/api/v1/auth/logout", headers=headers).status_code == 204
        for query in ("", "?ticket=made-up", f"?ticket={ticket}"):
            assert _refusal(http, f"/api/v1/ws/calls{query}").code == 1008

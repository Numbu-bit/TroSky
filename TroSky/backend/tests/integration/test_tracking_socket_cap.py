"""One account may hold only ``WS_TRACK_MAX_SOCKETS_PER_USER`` open
tracking sockets; the count is in Redis so every worker shares it."""

from __future__ import annotations

import uuid

import pytest

from app.api.v1.tracking import claim_tracking_socket, release_tracking_socket
from app.core.config import get_settings
from app.core.redis import get_redis_client

pytestmark = pytest.mark.integration


async def test_an_account_gets_its_limit_and_no_more(require_redis: None) -> None:
    user = uuid.uuid4()
    limit = get_settings().WS_TRACK_MAX_SOCKETS_PER_USER
    for _ in range(limit):
        assert await claim_tracking_socket(user)
    assert not await claim_tracking_socket(user)

    await release_tracking_socket(user)
    assert await claim_tracking_socket(user)


async def test_other_accounts_are_not_affected(require_redis: None) -> None:
    busy, other = uuid.uuid4(), uuid.uuid4()
    for _ in range(get_settings().WS_TRACK_MAX_SOCKETS_PER_USER):
        assert await claim_tracking_socket(busy)
    assert await claim_tracking_socket(other)


async def test_the_count_goes_when_the_last_socket_closes(require_redis: None) -> None:
    user = uuid.uuid4()
    assert await claim_tracking_socket(user)
    await release_tracking_socket(user)
    assert await get_redis_client().exists(f"ws:track:open:{user}") == 0


async def test_a_stuck_count_expires(require_redis: None) -> None:
    user = uuid.uuid4()
    assert await claim_tracking_socket(user)
    assert await get_redis_client().ttl(f"ws:track:open:{user}") > 0


async def test_another_socket_does_not_push_the_expiry_back(require_redis: None) -> None:
    user = uuid.uuid4()
    key = f"ws:track:open:{user}"
    assert await claim_tracking_socket(user)
    await get_redis_client().expire(key, 100)
    assert await claim_tracking_socket(user)
    assert 0 < await get_redis_client().ttl(key) <= 100

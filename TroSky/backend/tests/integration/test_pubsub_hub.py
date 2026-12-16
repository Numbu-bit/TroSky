"""The shared Redis subscriber behind the live-tracking WebSocket.

Each socket used to hold a pooled Redis connection of its own; past
``REDIS_MAX_CONNECTIONS`` every other Redis call in the process failed.
These tests pin the replacement: one subscriber connection outside the
shared pool, fanned out to every socket in memory."""

from __future__ import annotations

import asyncio
from collections.abc import AsyncIterator, Awaitable, Callable

import pytest

from app.core import pubsub_hub
from app.core.pubsub_hub import QUEUE_SIZE, PubSubHub, close_hub, get_hub
from app.core.redis import get_redis_client, get_redis_pool

pytestmark = pytest.mark.integration


async def _numsub(channel: str) -> int:
    counts = await get_redis_client().pubsub_numsub(channel)
    return int(counts[0][1])


async def _wait_for(check: Callable[[], Awaitable[bool]], seconds: float = 3.0) -> None:
    deadline = asyncio.get_running_loop().time() + seconds
    while not await check():
        assert asyncio.get_running_loop().time() < deadline, "timed out"
        await asyncio.sleep(0.02)


@pytest.fixture
async def hub(require_redis: None) -> AsyncIterator[PubSubHub]:
    yield get_hub()
    await close_hub()


async def test_many_watchers_share_one_subscription(hub: PubSubHub) -> None:
    subs = [await hub.subscribe("trip:one") for _ in range(5)]
    assert hub.channel_count == 1
    assert await _numsub("trip:one") == 1

    await get_redis_client().publish("trip:one", "position-1")
    for sub in subs:
        message = await sub.get_message(timeout=2)
        assert message == {"type": "message", "channel": "trip:one", "data": "position-1"}

    for sub in subs:
        await sub.aclose()


async def test_the_last_watcher_leaving_unsubscribes(hub: PubSubHub) -> None:
    first = await hub.subscribe("trip:two")
    second = await hub.subscribe("trip:two")
    await first.aclose()
    assert await _numsub("trip:two") == 1
    await second.aclose()
    assert hub.channel_count == 0

    async def gone() -> bool:
        return await _numsub("trip:two") == 0

    await _wait_for(gone)


async def test_watchers_take_no_connection_from_the_shared_pool(hub: PubSubHub) -> None:
    pool = get_redis_pool()
    client = get_redis_client()
    await client.ping()
    before = len(pool._available_connections) + len(pool._in_use_connections)

    # More sockets than REDIS_MAX_CONNECTIONS, each on its own trip.
    subs = [await hub.subscribe(f"trip:many:{i}") for i in range(80)]
    assert await client.ping()  # rate limits, OTPs and locks still work
    after = len(pool._available_connections) + len(pool._in_use_connections)
    assert after == before

    await client.publish("trip:many:79", "last")
    message = await subs[79].get_message(timeout=2)
    assert message is not None
    assert message["data"] == "last"
    for sub in subs:
        await sub.aclose()


async def test_a_slow_socket_keeps_only_the_latest_updates(hub: PubSubHub) -> None:
    slow = await hub.subscribe("trip:slow")
    for i in range(QUEUE_SIZE + 10):
        slow.deliver(f"p{i}")
    assert slow.queue.qsize() == QUEUE_SIZE
    first = await slow.get_message(timeout=1)
    assert first is not None
    assert first["data"] == "p10"
    await slow.aclose()


async def test_a_cancelled_socket_still_leaves(hub: PubSubHub) -> None:
    sub = await hub.subscribe("trip:cancelled")

    async def watch() -> None:
        try:
            await sub.get_message(timeout=30)
        finally:
            await sub.aclose()

    task = asyncio.create_task(watch())
    await asyncio.sleep(0.05)
    task.cancel()
    with pytest.raises(asyncio.CancelledError):
        await task
    assert hub.channel_count == 0


async def test_no_message_is_none_after_the_timeout(hub: PubSubHub) -> None:
    sub = await hub.subscribe("trip:quiet")
    assert await sub.get_message(timeout=0.05) is None
    await sub.aclose()


async def test_a_channel_works_again_after_everyone_left(hub: PubSubHub) -> None:
    first = await hub.subscribe("trip:again")
    await first.aclose()
    await asyncio.sleep(0.3)  # the reader has stopped with no channels left
    second = await hub.subscribe("trip:again")
    await get_redis_client().publish("trip:again", "back")
    message = await second.get_message(timeout=2)
    assert message is not None
    assert message["data"] == "back"
    await second.aclose()


async def test_two_trips_get_only_their_own_updates(hub: PubSubHub) -> None:
    a = await hub.subscribe("trip:a")
    b = await hub.subscribe("trip:b")
    client = get_redis_client()
    for i in range(3):
        await client.publish("trip:a", f"a{i}")
        await client.publish("trip:b", f"b{i}")
    got_a = [(await a.get_message(timeout=2) or {}).get("data") for _ in range(3)]
    got_b = [(await b.get_message(timeout=2) or {}).get("data") for _ in range(3)]
    assert got_a == ["a0", "a1", "a2"]
    assert got_b == ["b0", "b1", "b2"]
    await a.aclose()
    await b.aclose()


async def test_a_dropped_connection_reconnects_and_resubscribes(hub: PubSubHub) -> None:
    sub = await hub.subscribe("trip:drop")
    client = get_redis_client()
    await client.client_kill_filter(_type="pubsub")

    async def delivered() -> bool:
        await client.publish("trip:drop", "after-drop")
        message = await sub.get_message(timeout=0.2)
        return message is not None and message["data"] == "after-drop"

    await _wait_for(delivered, seconds=10)
    await sub.aclose()


async def test_a_failed_unsubscribe_reconnects_without_the_channel(hub: PubSubHub) -> None:
    stays = await hub.subscribe("trip:stays")
    goes = await hub.subscribe("trip:goes")
    real = hub._pubsub.unsubscribe

    async def broken(*_: object) -> None:
        raise ConnectionError("lost")

    hub._pubsub.unsubscribe = broken  # type: ignore[method-assign]
    await goes.aclose()
    hub._pubsub.unsubscribe = real  # type: ignore[method-assign]

    async def only_stays() -> bool:
        return await _numsub("trip:goes") == 0 and await _numsub("trip:stays") == 1

    await _wait_for(only_stays, seconds=10)
    await get_redis_client().publish("trip:stays", "still-here")

    async def delivered() -> bool:
        message = await stays.get_message(timeout=0.2)
        return message is not None and message["data"] == "still-here"

    await _wait_for(delivered, seconds=5)
    await stays.aclose()


async def test_get_hub_reuses_the_hub_on_the_same_loop(require_redis: None) -> None:
    hub = get_hub()
    assert hub.loop is asyncio.get_running_loop()
    assert get_hub() is hub
    pubsub_hub._hub = None
    assert get_hub() is not hub
    await hub.close()
    await close_hub()

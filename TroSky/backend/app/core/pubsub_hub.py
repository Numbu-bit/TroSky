"""One Redis subscription per process, shared by every live-tracking socket.

Each tracking WebSocket used to open its own ``redis.pubsub()``, and a
subscription holds a pooled connection for as long as it lives. The pool
is capped at ``REDIS_MAX_CONNECTIONS`` (50) per process, so the 51st
passenger watching a bus took the last connection and every other Redis
call in that process (rate limits, OTPs, seat-hold locks) then failed with
"Too many connections".

The hub keeps one subscriber connection of its own, outside the shared
pool, and fans each message out to the sockets watching that channel
through small in-memory queues. A thousand riders on one trip cost one
Redis channel subscription, not a thousand connections.

It is one subscription per channel per process: with several replicas, a
busy trip has one per replica. Joining or leaving waits at most one short
read (0.2 s) for the reader to let go of the connection.

Positions are latest-wins: when a slow socket's queue is full the oldest
update is dropped, so one stalled phone never grows memory or holds up the
others.
"""

from __future__ import annotations

import asyncio
import contextlib
from typing import Any

import anyio
import redis.asyncio as redis_asyncio
from redis.asyncio import Redis
from redis.asyncio.client import PubSub
from redis.asyncio.connection import ConnectionPool

from app.core.config import get_settings
from app.core.logging import get_logger

logger = get_logger(__name__)

# Updates waiting for one socket. A position arrives every few seconds, so
# 32 is minutes of backlog; past it the oldest go.
QUEUE_SIZE = 32
# How long the reader waits for a message before letting a (un)subscribe in.
_READ_SECONDS = 0.2
_RETRY_MAX_SECONDS = 5.0


class HubSubscription:
    """One socket's view of a channel. Has the ``get_message`` and
    ``aclose`` that the relay loop uses on a redis-py ``PubSub``."""

    def __init__(self, hub: PubSubHub, channel: str) -> None:
        self._hub = hub
        self.channel = channel
        self.queue: asyncio.Queue[str] = asyncio.Queue(maxsize=QUEUE_SIZE)
        self.closed = False

    async def get_message(
        self,
        ignore_subscribe_messages: bool = True,
        timeout: float = 1.0,  # noqa: ASYNC109 - redis-py's PubSub.get_message signature
    ) -> dict[str, Any] | None:
        del ignore_subscribe_messages  # the hub never hands those on
        try:
            data = await asyncio.wait_for(self.queue.get(), timeout)
        except TimeoutError:
            return None
        return {"type": "message", "channel": self.channel, "data": data}

    def deliver(self, data: str) -> None:
        if self.queue.full():
            self.queue.get_nowait()  # latest wins
        self.queue.put_nowait(data)

    async def aclose(self) -> None:
        if self.closed:
            return
        self.closed = True
        await self._hub.leave(self)


class PubSubHub:
    """The process's shared subscriber. Start it lazily with
    :func:`get_hub`; :func:`close_hub` stops it at shutdown."""

    def __init__(self, url: str) -> None:
        # Its own small pool: the subscriber never takes from the shared
        # pool that rate limits and locks depend on.
        self._url = url
        self._pool, self._client = self._connect()
        self._pubsub: PubSub = self._client.pubsub()
        # Set when the connection can't be trusted (a failed unsubscribe);
        # the reader then reconnects.
        self._broken = False
        self._lock = asyncio.Lock()
        self._channels: dict[str, set[HubSubscription]] = {}
        self._reader: asyncio.Task[None] | None = None
        self.loop = asyncio.get_running_loop()

    def _connect(self) -> tuple[ConnectionPool, Redis]:
        # A spare connection, so a connection that failed to close can't
        # leave the hub with none; PINGs while idle and TCP keepalive, so a
        # silently dropped connection raises into the reconnect path rather
        # than reading nothing forever.
        pool = redis_asyncio.ConnectionPool.from_url(
            self._url,
            max_connections=2,
            decode_responses=True,
            health_check_interval=30,
            socket_keepalive=True,
        )
        return pool, redis_asyncio.Redis(connection_pool=pool)

    @property
    def channel_count(self) -> int:
        return len(self._channels)

    async def subscribe(self, channel: str) -> HubSubscription:
        sub = HubSubscription(self, channel)
        async with self._lock:
            watchers = self._channels.get(channel)
            if watchers is None:
                await self._pubsub.subscribe(channel)
                watchers = self._channels[channel] = set()
            watchers.add(sub)
            if self._reader is None or self._reader.done():
                self._reader = asyncio.create_task(self._read(), name="pubsub-hub")
        return sub

    async def leave(self, sub: HubSubscription) -> None:
        # A browser leaving cancels its task; the bookkeeping must still
        # happen or the channel stays subscribed for good.
        with anyio.CancelScope(shield=True):
            async with self._lock:
                watchers = self._channels.get(sub.channel)
                if watchers is None:
                    return
                watchers.discard(sub)
                if watchers:
                    return
                del self._channels[sub.channel]
                try:
                    await self._pubsub.unsubscribe(sub.channel)
                except Exception:
                    # Nothing reaches a socket from it, but reconnect so the
                    # stray subscription goes; the new connection subscribes
                    # only the channels still watched.
                    self._broken = True
                    logger.warning("pubsub_hub_unsubscribe_failed", exc_info=True)

    async def _read(self) -> None:
        backoff = 0.5
        while True:
            try:
                async with self._lock:
                    if not self._channels:
                        return  # the next subscribe starts a new reader
                    if self._broken:
                        raise ConnectionError("pubsub hub marked for reconnect")
                    message = await self._pubsub.get_message(
                        ignore_subscribe_messages=True, timeout=_READ_SECONDS
                    )
                    if message is not None and message.get("type") == "message":
                        for sub in tuple(self._channels.get(message["channel"], ())):
                            sub.deliver(message["data"])
                backoff = 0.5
                # Let a waiting (un)subscribe take the lock.
                await asyncio.sleep(0)
            except asyncio.CancelledError:
                raise
            except Exception:
                logger.warning("pubsub_hub_read_failed", exc_info=True)
                await asyncio.sleep(backoff)
                backoff = min(backoff * 2, _RETRY_MAX_SECONDS)
                await self._reconnect()

    async def _reconnect(self) -> None:
        async with self._lock:
            with anyio.CancelScope(shield=True):
                # Throw the whole pool away, not just the subscription: a
                # connection that failed to close is never handed back.
                for close in (self._pubsub.aclose, self._client.aclose, self._pool.disconnect):
                    try:
                        await close()
                    except Exception:
                        logger.debug("pubsub_hub_close_failed", exc_info=True)
            self._pool, self._client = self._connect()
            self._pubsub = self._client.pubsub()
            self._broken = False
            if self._channels:
                try:
                    await self._pubsub.subscribe(*self._channels)
                except Exception:
                    # Try again after the next backoff.
                    self._broken = True
                    logger.warning("pubsub_hub_resubscribe_failed", exc_info=True)

    async def close(self) -> None:
        if self._reader is not None:
            self._reader.cancel()
            with contextlib.suppress(asyncio.CancelledError):
                await self._reader
        with anyio.CancelScope(shield=True):
            try:
                await self._pubsub.aclose()  # type: ignore[no-untyped-call]
            finally:
                await self._client.aclose()
                await self._pool.disconnect()
        self._channels.clear()


_hub: PubSubHub | None = None


def get_hub() -> PubSubHub:
    """The hub for the running event loop: one per worker process. A hub
    left on an earlier loop (only in tests, which run each case on a new
    loop) is abandoned with that loop."""
    global _hub
    loop = asyncio.get_running_loop()
    if _hub is None or _hub.loop is not loop:
        _hub = PubSubHub(get_settings().REDIS_URL)
    return _hub


async def close_hub() -> None:
    global _hub
    hub, _hub = _hub, None
    if hub is not None and hub.loop is asyncio.get_running_loop():
        await hub.close()

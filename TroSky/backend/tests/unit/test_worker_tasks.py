"""Unit tests for baseline Celery task logic, invoked directly (no broker)."""

from __future__ import annotations

import uuid
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

import pytest
from fakeredis import FakeAsyncRedis

from app.core import alerts
from app.workers import loop
from app.workers.tasks import bookings
from app.workers.tasks.health import heartbeat


class TestHeartbeatTask:
    def test_heartbeat_returns_ok(self, monkeypatch: pytest.MonkeyPatch) -> None:
        # The heartbeat writes to Redis on the worker's loop. A fake client and
        # a loop of this test's own: a real pooled connection opened there
        # couldn't be closed from pytest's loop afterwards.
        client = FakeAsyncRedis(decode_responses=True)
        monkeypatch.setattr(alerts, "get_redis_client", lambda: client)
        monkeypatch.setattr(loop, "_runner", None)
        try:
            # `.run()` (or calling the task instance directly with no bound
            # context) executes the underlying function synchronously without
            # requiring a running broker/worker.
            assert heartbeat.run() == "ok"
        finally:
            if loop._runner is not None:
                loop._runner.close()


class TestFindNextVehicles:
    async def test_one_booking_that_fails_leaves_the_others_moved(
        self, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        first, broken, last = uuid.uuid4(), uuid.uuid4(), uuid.uuid4()
        committed: list[uuid.UUID] = []

        @asynccontextmanager
        async def transaction() -> AsyncIterator[list[uuid.UUID]]:
            handled: list[uuid.UUID] = []
            yield handled
            committed.extend(handled)  # not reached when the body raises

        class NoShows:
            def __init__(self, session: list[uuid.UUID], *_: object) -> None:
                self._session = session

            async def waiting_bookings(self) -> list[uuid.UUID]:
                return [first, broken, last]

            async def find_next_vehicle(self, booking_id: uuid.UUID) -> str:
                self._session.append(booking_id)
                if booking_id == broken:
                    raise RuntimeError("no such trip")
                return "moved" if booking_id == first else "given_up"

        async def settings(_: object) -> None:
            return None

        monkeypatch.setattr(bookings, "transactional_session", transaction)
        monkeypatch.setattr(bookings, "NoShowService", NoShows)
        monkeypatch.setattr(bookings, "effective_settings", settings)
        monkeypatch.setattr(bookings, "get_redis_client", lambda: None)

        assert await bookings._find_next_vehicles_async() == {"moved": 1, "given_up": 1}
        assert committed == [first, last]

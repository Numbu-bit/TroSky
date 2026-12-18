"""Unit tests for baseline Celery task logic, invoked directly (no broker)."""

from __future__ import annotations

import pytest
from fakeredis import FakeAsyncRedis

from app.core import alerts
from app.workers import loop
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

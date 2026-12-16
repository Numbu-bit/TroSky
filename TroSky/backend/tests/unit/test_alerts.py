"""Alerts through Healthchecks.io (app/core/alerts.py): who is pinged, when,
and that a server asleep or a stranger's bad request never raises one."""

from __future__ import annotations

import pathlib
import time
from collections.abc import AsyncIterator
from types import SimpleNamespace
from typing import Any

import httpx
import pytest
import yaml
from fakeredis import FakeAsyncRedis
from pydantic import SecretStr
from starlette.applications import Starlette
from starlette.requests import Request
from starlette.responses import PlainTextResponse
from starlette.routing import Route

from app.api import health
from app.api.v1 import payments as payment_routes
from app.core import alerts
from app.core.background import drain_background_jobs
from app.core.config import AppEnv, get_settings
from app.core.exceptions import InvalidWebhookSignatureError
from app.middleware.error_rate import ErrorRateMiddleware
from app.providers.payments.base import PaymentChannel
from app.workers.loop import run_task
from app.workers.tasks.health import heartbeat

NOW = 1_800_000_000.0  # a fixed moment, at the start of a minute
REPO = pathlib.Path(__file__).resolve().parents[4]


def _settings(key: str = "pk-test-1234567890") -> Any:
    return get_settings().model_copy(
        update={"HEALTHCHECKS_PING_KEY": SecretStr(key), "APP_ENV": AppEnv.STAGING}
    )


@pytest.fixture
async def redis() -> AsyncIterator[FakeAsyncRedis]:
    client = FakeAsyncRedis(decode_responses=True)
    yield client
    await client.aclose()


@pytest.fixture
def pings(monkeypatch: pytest.MonkeyPatch) -> list[tuple[str, bool, str]]:
    sent: list[tuple[str, bool, str]] = []

    async def fake_ping(check: str, *, fail: bool = False, message: str = "", **_: Any) -> bool:
        sent.append((check, fail, message))
        return True

    monkeypatch.setattr(alerts, "ping", fake_ping)
    return sent


class TestPingAddresses:
    def test_off_without_a_ping_key(self) -> None:
        settings = _settings(key="")
        assert alerts.ping_url(settings, alerts.CHECK_ERRORS) is None
        assert not alerts.alerts_enabled(settings)

    def test_one_check_per_environment_created_on_first_ping(self) -> None:
        settings = _settings()
        assert (
            alerts.ping_url(settings, alerts.CHECK_ERRORS)
            == "https://hc-ping.com/pk-test-1234567890/trosky-staging-errors?create=1"
        )
        assert (
            alerts.ping_url(settings, alerts.CHECK_PAYMENTS, fail=True)
            == "https://hc-ping.com/pk-test-1234567890/trosky-staging-payments/fail?create=1"
        )

    async def test_a_ping_posts_the_message(self) -> None:
        seen: list[httpx.Request] = []

        def answer(request: httpx.Request) -> httpx.Response:
            seen.append(request)
            return httpx.Response(200, text="OK")

        sent = await alerts.ping(
            alerts.CHECK_ERRORS,
            fail=True,
            message="3 of 40 requests answered 5xx",
            settings=_settings(),
            transport=httpx.MockTransport(answer),
        )

        assert sent
        assert seen[0].method == "POST"
        assert seen[0].url.path == "/pk-test-1234567890/trosky-staging-errors/fail"
        assert seen[0].content == b"3 of 40 requests answered 5xx"

    async def test_an_unreachable_healthchecks_never_raises(self) -> None:
        def refuse(request: httpx.Request) -> httpx.Response:
            raise httpx.ConnectError("no route", request=request)

        sent = await alerts.ping(
            alerts.CHECK_ERRORS, settings=_settings(), transport=httpx.MockTransport(refuse)
        )

        assert not sent


class TestServerErrors:
    @pytest.mark.parametrize(
        ("requests", "errors", "spike"),
        [
            (19, 19, False),  # too few requests to say anything
            (20, 1, False),  # exactly 5 % is not over 5 %
            (20, 2, True),
            (400, 21, True),
            (0, 0, False),
        ],
    )
    def test_a_spike_is_over_5_percent_of_at_least_20(
        self, requests: int, errors: int, spike: bool
    ) -> None:
        assert alerts.is_error_spike(requests, errors) is spike

    async def test_counts_cover_the_last_five_whole_minutes(self, redis: FakeAsyncRedis) -> None:
        for minutes_ago, status in [(6, 500), (5, 500), (3, 200), (1, 503), (0, 500)]:
            await alerts.record_response(status, now=NOW - 60 * minutes_ago + 1, redis=redis)

        # 5 minutes ago to 1 minute ago: 6 minutes ago is too old, and the
        # minute under way isn't over.
        assert await alerts.recent_error_counts(now=NOW + 1, redis=redis) == (3, 2)

    async def test_a_spike_pings_fail_and_recovery_pings_once(
        self, redis: FakeAsyncRedis, pings: list[tuple[str, bool, str]]
    ) -> None:
        settings = _settings()
        for _ in range(18):
            await alerts.record_response(200, now=NOW - 90, redis=redis)
        for _ in range(4):
            await alerts.record_response(500, now=NOW - 90, redis=redis)

        assert await alerts.check_error_rate(now=NOW, redis=redis, settings=settings)
        assert pings == [
            ("errors", True, "4 of 22 requests answered 5xx in the last 5 min"),
        ]

        # Ten minutes on, the failures have left the window.
        later = NOW + 600
        assert not await alerts.check_error_rate(now=later, redis=redis, settings=settings)
        assert not await alerts.check_error_rate(now=later + 60, redis=redis, settings=settings)
        assert [p[:2] for p in pings] == [("errors", True), ("errors", False)]

    async def test_nothing_is_sent_or_counted_without_a_key(
        self, redis: FakeAsyncRedis, pings: list[tuple[str, bool, str]]
    ) -> None:
        assert not await alerts.check_error_rate(now=NOW, redis=redis, settings=_settings(key=""))
        assert pings == []


async def _ok(request: Request) -> PlainTextResponse:
    return PlainTextResponse("ok")


async def _broken(request: Request) -> PlainTextResponse:
    return PlainTextResponse("no", status_code=502)


async def _raises(request: Request) -> PlainTextResponse:
    raise RuntimeError("boom")


class TestCountingMiddleware:
    @pytest.fixture
    def counted(self, monkeypatch: pytest.MonkeyPatch) -> list[int]:
        statuses: list[int] = []

        async def fake_record(status_code: int, **_: Any) -> None:
            statuses.append(status_code)

        monkeypatch.setattr(alerts, "record_response", fake_record)
        return statuses

    def _app(self, key: str) -> Starlette:
        app = Starlette(
            routes=[
                Route("/ok", _ok),
                Route("/broken", _broken),
                Route("/raises", _raises),
                Route("/metrics", _ok),
            ]
        )
        app.add_middleware(ErrorRateMiddleware, settings=_settings(key=key))
        return app

    async def test_counts_each_answer_and_a_crash_as_500(self, counted: list[int]) -> None:
        transport = httpx.ASGITransport(app=self._app("pk"), raise_app_exceptions=False)
        async with httpx.AsyncClient(transport=transport, base_url="http://t") as client:
            await client.get("/ok")
            await client.get("/broken")
            await client.get("/raises")
            await client.get("/metrics")
        await drain_background_jobs(1)

        assert counted == [200, 502, 500]

    async def test_off_without_a_key(self, counted: list[int]) -> None:
        transport = httpx.ASGITransport(app=self._app(""))
        async with httpx.AsyncClient(transport=transport, base_url="http://t") as client:
            await client.get("/ok")
        await drain_background_jobs(1)

        assert counted == []


class TestWorkerHeartbeat:
    async def test_fresh_stale_and_missing(
        self, redis: FakeAsyncRedis, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        monkeypatch.setattr(alerts, "get_redis_client", lambda: redis)

        response = await health.worker_health()
        assert response.status_code == 503  # never checked in

        await alerts.record_worker_heartbeat(redis=redis)
        response = await health.worker_health()
        assert response.status_code == 200

        await redis.set(alerts.WORKER_HEARTBEAT_KEY, str(int(time.time()) - 16 * 60))
        response = await health.worker_health()
        assert response.status_code == 503
        assert b'"status":"stale"' in response.body

    async def test_the_age_is_counted_from_the_last_heartbeat(self, redis: FakeAsyncRedis) -> None:
        await alerts.record_worker_heartbeat(now=NOW - 90, redis=redis)
        assert await alerts.seconds_since_worker_heartbeat(now=NOW, redis=redis) == 90

    def test_the_heartbeat_task_leaves_a_timestamp(self, monkeypatch: pytest.MonkeyPatch) -> None:
        # Its own client: the task runs on the worker's loop, not the test's.
        client = FakeAsyncRedis(decode_responses=True)
        monkeypatch.setattr(alerts, "get_redis_client", lambda: client)

        assert heartbeat.run() == "ok"
        assert run_task(client.get(alerts.WORKER_HEARTBEAT_KEY)) is not None


def _webhook_request() -> Any:
    async def body() -> bytes:
        return b"{}"

    return SimpleNamespace(body=body, headers={})


class TestPaymentCallbacks:
    @pytest.fixture
    def background(self, monkeypatch: pytest.MonkeyPatch) -> list[tuple[str, bool]]:
        sent: list[tuple[str, bool]] = []
        monkeypatch.setattr(
            alerts,
            "ping_in_background",
            lambda check, *, fail=False, message="": sent.append((check, fail)),
        )
        return sent

    async def test_a_callback_that_crashes_pings_fail(
        self, background: list[tuple[str, bool]]
    ) -> None:
        async def crash(*_: Any) -> None:
            raise RuntimeError("database gone")

        with pytest.raises(RuntimeError):
            await payment_routes.receive_payment_webhook(
                PaymentChannel.MTN_MOMO, _webhook_request(), SimpleNamespace(process_webhook=crash)
            )
        assert background == [("payments", True)]

    async def test_a_bad_signature_is_not_an_alert(
        self, background: list[tuple[str, bool]]
    ) -> None:
        async def refuse(*_: Any) -> None:
            raise InvalidWebhookSignatureError()

        with pytest.raises(InvalidWebhookSignatureError):
            await payment_routes.receive_payment_webhook(
                PaymentChannel.MTN_MOMO, _webhook_request(), SimpleNamespace(process_webhook=refuse)
            )
        assert background == []

    async def test_a_callback_that_works_brings_it_back_up(
        self, background: list[tuple[str, bool]]
    ) -> None:
        async def fine(*_: Any) -> None:
            return None

        await payment_routes.receive_payment_webhook(
            PaymentChannel.MTN_MOMO, _webhook_request(), SimpleNamespace(process_webhook=fine)
        )
        assert background == [("payments", False)]


class TestWiring:
    def test_render_asks_for_the_ping_key_and_never_holds_it(self) -> None:
        blueprint = yaml.safe_load((REPO / "render.yaml").read_text(encoding="utf-8"))
        env = [
            var
            for service in blueprint["services"]
            for var in service.get("envVars", [])
            if var.get("key") == "HEALTHCHECKS_PING_KEY"
        ]
        assert env == [{"key": "HEALTHCHECKS_PING_KEY", "sync": False}]

    @pytest.mark.parametrize("workflow", ["keep-awake.yml", "keep-awake-b.yml"])
    def test_keep_awake_reports_api_and_worker(self, workflow: str) -> None:
        text = (REPO / ".github" / "workflows" / workflow).read_text(encoding="utf-8")
        steps = yaml.safe_load(text)["jobs"]["ping"]["steps"]
        last = steps[-1]
        assert last["if"] == "always()"
        assert last["env"]["HC_PING_KEY"] == "${{ secrets.HEALTHCHECKS_PING_KEY }}"
        assert "/health/worker" in steps[-2]["run"]
        for slug in ("trosky-staging-api", "trosky-staging-worker"):
            assert slug in last["run"]

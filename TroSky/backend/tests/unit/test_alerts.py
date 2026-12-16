"""Alerts through Healthchecks.io (app/core/alerts.py): who is pinged, when,
and that a server asleep or a stranger's bad request never raises one."""

from __future__ import annotations

import json
import logging
import pathlib
import time
from collections.abc import AsyncIterator, Iterator
from types import SimpleNamespace
from typing import Any

import httpx
import pytest
import yaml
from fakeredis import FakeAsyncRedis
from pydantic import SecretStr
from sqlalchemy.exc import DataError
from starlette.applications import Starlette
from starlette.requests import Request
from starlette.responses import PlainTextResponse
from starlette.routing import Route

from app.api import health
from app.api.v1 import payments as payment_routes
from app.core import alerts
from app.core.config import AppEnv, PaymentProviderName, get_settings
from app.core.exceptions import (
    InvalidWebhookPayloadError,
    InvalidWebhookSignatureError,
    ProviderError,
)
from app.middleware.error_rate import ErrorRateMiddleware
from app.providers.payments.base import PaymentChannel
from app.services.payment_service import PaymentService
from app.workers import loop
from app.workers.tasks.health import heartbeat

NOW = 1_800_000_000.0  # a fixed moment, at the start of a minute
REPO = pathlib.Path(__file__).resolve().parents[4]
KEY = "pk-test-1234567890"


def _settings(key: str = KEY, **changes: Any) -> Any:
    return get_settings().model_copy(
        update={"HEALTHCHECKS_PING_KEY": SecretStr(key), "APP_ENV": AppEnv.STAGING, **changes}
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


@pytest.fixture
def fresh_counts(monkeypatch: pytest.MonkeyPatch) -> list[str]:
    """Empty in-memory counts, and no flush task started behind the test's back."""
    started: list[str] = []
    monkeypatch.setattr(alerts, "_pending_counts", {})
    monkeypatch.setattr(alerts, "_flush_scheduled", False)

    def note(job: Any, *, name: str) -> None:
        job.close()
        started.append(name)

    monkeypatch.setattr(alerts, "run_in_background", note)
    return started


class TestPingAddresses:
    def test_off_without_a_ping_key(self) -> None:
        settings = _settings(key="")
        assert alerts.ping_url(settings, alerts.CHECK_ERRORS) is None
        assert not alerts.alerts_enabled(settings)

    def test_one_check_per_environment_created_on_first_ping(self) -> None:
        settings = _settings(key=f" {KEY}\n")  # pasted with spaces around it
        assert (
            alerts.ping_url(settings, alerts.CHECK_ERRORS)
            == f"https://hc-ping.com/{KEY}/trosky-staging-errors?create=1"
        )
        assert (
            alerts.ping_url(settings, alerts.CHECK_PAYMENTS, fail=True)
            == f"https://hc-ping.com/{KEY}/trosky-staging-payments/fail?create=1"
        )

    async def test_a_ping_posts_the_message_and_never_logs_the_key(
        self, caplog: pytest.LogCaptureFixture
    ) -> None:
        caplog.set_level(logging.DEBUG)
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
        assert seen[0].url.path == f"/{KEY}/trosky-staging-errors/fail"
        assert seen[0].content == b"3 of 40 requests answered 5xx"
        # httpx logs every request's full URL at INFO; the key is in it.
        assert logging.getLogger("httpx").getEffectiveLevel() >= logging.WARNING
        assert KEY not in caplog.text

    @pytest.mark.parametrize("error", [httpx.ConnectError("no route"), httpx.InvalidURL("bad")])
    async def test_a_failed_ping_never_raises(self, error: Exception) -> None:
        def refuse(request: httpx.Request) -> httpx.Response:
            raise error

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
            (5000, 49, False),
            (5000, 50, True),  # a flood of other requests can't hide 50 failures
            (0, 0, False),
        ],
    )
    def test_a_spike(self, requests: int, errors: int, spike: bool) -> None:
        assert alerts.is_error_spike(requests, errors) is spike

    async def test_counts_go_to_redis_in_one_flush(
        self, redis: FakeAsyncRedis, fresh_counts: list[str]
    ) -> None:
        for minutes_ago, status in [(6, 500), (5, 500), (3, 200), (1, 503), (0, 500)]:
            alerts.count_response(status, now=NOW - 60 * minutes_ago + 1)

        # One flush task for all of them, however many requests came in.
        assert fresh_counts == ["alert_count_flush"]
        await alerts.flush_counts(redis=redis)

        # 5 minutes ago to 1 minute ago: 6 minutes ago is too old, and the
        # minute under way isn't over.
        assert await alerts.recent_error_counts(now=NOW + 1, redis=redis) == (3, 2)
        assert alerts._pending_counts == {}

    async def test_a_redis_outage_drops_the_counts(
        self, monkeypatch: pytest.MonkeyPatch, fresh_counts: list[str]
    ) -> None:
        class Down:
            def pipeline(self, **_: Any) -> Any:
                raise alerts.RedisError("down")

        alerts.count_response(500, now=NOW)
        await alerts.flush_counts(redis=Down())  # type: ignore[arg-type]

        assert alerts._pending_counts == {}

    async def test_a_spike_pings_fail_and_recovery_pings_once(
        self, redis: FakeAsyncRedis, pings: list[tuple[str, bool, str]], fresh_counts: list[str]
    ) -> None:
        settings = _settings()
        for status in [200] * 18 + [500] * 4:
            alerts.count_response(status, now=NOW - 90)
        await alerts.flush_counts(redis=redis)

        assert await alerts.check_error_rate(now=NOW, redis=redis, settings=settings)
        assert pings == [
            ("errors", True, "4 of 22 requests answered 5xx in the last 5 min"),
        ]

        # Ten minutes on, the failures have left the window.
        later = NOW + 600
        assert not await alerts.check_error_rate(now=later, redis=redis, settings=settings)
        assert not await alerts.check_error_rate(now=later + 60, redis=redis, settings=settings)
        assert [p[:2] for p in pings] == [("errors", True), ("errors", False)]

    async def test_nothing_is_sent_without_a_key(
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


async def _worker_not_yet(request: Request) -> PlainTextResponse:
    return PlainTextResponse("stale", status_code=503)


class TestCountingMiddleware:
    @pytest.fixture
    def counted(self, monkeypatch: pytest.MonkeyPatch) -> list[int]:
        statuses: list[int] = []
        monkeypatch.setattr(alerts, "count_response", lambda status, **_: statuses.append(status))
        return statuses

    def _app(self, key: str) -> Starlette:
        app = Starlette(
            routes=[
                Route("/api/v1/ok", _ok),
                Route("/api/v1/broken", _broken),
                Route("/api/v1/raises", _raises),
                Route("/metrics", _ok),
                Route("/health/worker", _worker_not_yet),
            ]
        )
        app.add_middleware(ErrorRateMiddleware, settings=_settings(key=key))
        return app

    async def test_counts_each_answer_and_a_crash_as_500(self, counted: list[int]) -> None:
        transport = httpx.ASGITransport(app=self._app(KEY), raise_app_exceptions=False)
        async with httpx.AsyncClient(transport=transport, base_url="http://t") as client:
            await client.get("/api/v1/ok")
            await client.get("/api/v1/broken")
            await client.get("/api/v1/raises")

        assert counted == [200, 502, 500]

    async def test_probes_are_not_traffic(self, counted: list[int]) -> None:
        transport = httpx.ASGITransport(app=self._app(KEY))
        async with httpx.AsyncClient(transport=transport, base_url="http://t") as client:
            await client.get("/metrics")
            # 503 by design until the first heartbeat after a wake-up.
            await client.get("/health/worker")

        assert counted == []

    async def test_off_without_a_key(self, counted: list[int]) -> None:
        transport = httpx.ASGITransport(app=self._app(""))
        async with httpx.AsyncClient(transport=transport, base_url="http://t") as client:
            await client.get("/api/v1/broken")

        assert counted == []


@pytest.fixture
def _fresh_loop(monkeypatch: pytest.MonkeyPatch) -> Iterator[None]:
    """The worker's event loop for this test only."""
    monkeypatch.setattr(loop, "_runner", None)
    yield
    if loop._runner is not None:
        loop._runner.close()


class TestWorkerHeartbeat:
    async def test_fresh_stale_and_missing(
        self, redis: FakeAsyncRedis, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        monkeypatch.setattr(alerts, "get_redis_client", lambda: redis)
        details = _settings(EXPOSE_HEALTH_DETAILS=True)

        response = await health.worker_health(details)
        assert response.status_code == 503  # never checked in

        await alerts.record_worker_heartbeat(redis=redis)
        response = await health.worker_health(details)
        assert response.status_code == 200

        await redis.set(alerts.WORKER_HEARTBEAT_KEY, str(int(time.time()) - 16 * 60))
        response = await health.worker_health(details)
        assert response.status_code == 503
        assert b'"status":"stale"' in response.body

    async def test_the_age_is_shown_only_with_health_details(
        self, redis: FakeAsyncRedis, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        monkeypatch.setattr(alerts, "get_redis_client", lambda: redis)
        await alerts.record_worker_heartbeat(redis=redis)

        hidden = await health.worker_health(_settings(EXPOSE_HEALTH_DETAILS=False))
        shown = await health.worker_health(_settings(EXPOSE_HEALTH_DETAILS=True))

        assert json.loads(hidden.body)["seconds_since_heartbeat"] is None
        # Real time: a second may tick over between writing and reading.
        assert json.loads(shown.body)["seconds_since_heartbeat"] in (0, 1)

    async def test_the_age_is_counted_from_the_last_heartbeat(self, redis: FakeAsyncRedis) -> None:
        await alerts.record_worker_heartbeat(now=NOW - 90, redis=redis)
        assert await alerts.seconds_since_worker_heartbeat(now=NOW, redis=redis) == 90

    @pytest.mark.usefixtures("_fresh_loop")
    def test_the_heartbeat_task_leaves_a_timestamp(self, monkeypatch: pytest.MonkeyPatch) -> None:
        # Its own client: the task runs on the worker's loop, not the test's.
        client = FakeAsyncRedis(decode_responses=True)
        monkeypatch.setattr(alerts, "get_redis_client", lambda: client)

        assert heartbeat.run() == "ok"
        assert loop.run_task(client.get(alerts.WORKER_HEARTBEAT_KEY)) is not None
        loop.run_task(client.aclose())


class TestPaymentReports:
    async def test_state_changes_are_sent_and_repeats_held_back(
        self, redis: FakeAsyncRedis, pings: list[tuple[str, bool, str]]
    ) -> None:
        for ok in [False, False, True, True, False]:
            await alerts.send_payment_report(ok=ok, channel="mtn_momo", redis=redis)

        # fail, (fail again within a minute: held back), ok, (ok again: held
        # back), fail: the state changed, so sent at once.
        assert [(check, fail) for check, fail, _ in pings] == [
            ("payments", True),
            ("payments", False),
            ("payments", True),
        ]
        assert pings[0][2] == "A mtn_momo payment callback failed with a server error."

    async def test_a_report_that_didnt_get_through_is_tried_again(
        self, redis: FakeAsyncRedis, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        answers = iter([False, True])
        sent: list[bool] = []

        async def flaky_ping(check: str, *, fail: bool = False, **_: Any) -> bool:
            sent.append(fail)
            return next(answers)

        monkeypatch.setattr(alerts, "ping", flaky_ping)

        await alerts.send_payment_report(ok=False, channel="mtn_momo", redis=redis)
        await alerts.send_payment_report(ok=False, channel="mtn_momo", redis=redis)

        # The first /fail didn't get through, so the second report sends it.
        assert sent == [True, True]


def _webhook_request(body: bytes = b"{}") -> Any:
    async def read() -> bytes:
        return body

    return SimpleNamespace(body=read, headers={})


class TestPaymentCallbacks:
    @pytest.fixture
    def reports(self, monkeypatch: pytest.MonkeyPatch) -> list[bool]:
        sent: list[bool] = []
        monkeypatch.setattr(
            alerts, "report_payment_callback", lambda *, ok, channel: sent.append(ok)
        )
        return sent

    @staticmethod
    def _service(outcome: Any) -> Any:
        async def process_webhook(*_: Any) -> bool:
            if isinstance(outcome, BaseException):
                raise outcome
            return bool(outcome)

        return SimpleNamespace(process_webhook=process_webhook)

    async def _call(self, outcome: Any) -> None:
        await payment_routes.receive_payment_webhook(
            PaymentChannel.MTN_MOMO, _webhook_request(), self._service(outcome)
        )

    @pytest.mark.parametrize(
        "error",
        [RuntimeError("database gone"), ProviderError("MTN is down")],
        ids=["crash", "provider-down"],
    )
    async def test_a_server_failure_reports_fail(
        self, reports: list[bool], error: Exception
    ) -> None:
        with pytest.raises(type(error)):
            await self._call(error)
        assert reports == [False]

    @pytest.mark.parametrize(
        "error", [InvalidWebhookSignatureError(), InvalidWebhookPayloadError()]
    )
    async def test_the_senders_mistakes_are_not_alerts(
        self, reports: list[bool], error: Exception
    ) -> None:
        with pytest.raises(type(error)):
            await self._call(error)
        assert reports == []

    async def test_only_a_callback_for_a_real_payment_reports_ok(self, reports: list[bool]) -> None:
        await self._call(False)  # a repeat, or a payment we don't know
        assert reports == []
        await self._call(True)
        assert reports == [True]

    @pytest.mark.parametrize(
        "body",
        [
            b"not json",
            b"{}",
            b"[]",
            b'{"status": "nope", "reference": "r"}',
            b"[" * 100_000,  # json.loads gives up with RecursionError
            b'{"status": "pending", "reference": "' + b"r" * 41 + b'"}',  # longer than ours
            b'{"status": "pending", "reference": "r\\u0000"}',  # Postgres can't store NUL
            '{"status": "pending", "reference": "r\\u0000"}'.encode("utf-16"),  # UTF-8 only
            b'{"status": "pending", "reference": "r", "n": "\\ud800"}',  # a lone surrogate
            b'{"status": "pending", "reference": "r", "n": NaN}',  # not JSON to Postgres
            b'{"status": "pending", "reference": "r", "n": 1e999}',  # infinity
        ],
        ids=[
            "junk",
            "empty",
            "list",
            "bad-status",
            "deep",
            "long-reference",
            "nul",
            "utf-16",
            "lone-surrogate",
            "nan",
            "infinity",
        ],
    )
    async def test_a_body_that_isnt_a_callback_is_a_400(self, body: bytes) -> None:
        settings = get_settings().model_copy(
            update={"PAYMENTS_ACTIVE_PROVIDER": PaymentProviderName.SANDBOX}
        )
        service = PaymentService(SimpleNamespace(), settings=settings)  # type: ignore[arg-type]

        with pytest.raises(InvalidWebhookPayloadError):
            await service.process_webhook(PaymentChannel.MTN_MOMO, {}, body)

    async def test_a_value_the_database_refuses_is_a_400_too(self) -> None:
        async def refuse(**_: Any) -> Any:
            raise DataError("INSERT ...", {}, Exception("invalid byte sequence"))

        settings = get_settings().model_copy(
            update={"PAYMENTS_ACTIVE_PROVIDER": PaymentProviderName.SANDBOX}
        )
        service = PaymentService(SimpleNamespace(), settings=settings)  # type: ignore[arg-type]
        service._payments = SimpleNamespace(record_webhook_event=refuse)  # type: ignore[assignment]

        with pytest.raises(InvalidWebhookPayloadError):
            await service.process_webhook(
                PaymentChannel.MTN_MOMO, {}, b'{"status": "pending", "reference": "r"}'
            )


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

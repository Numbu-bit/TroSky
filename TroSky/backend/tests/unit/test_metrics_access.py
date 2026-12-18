"""``/metrics`` is for a scraper holding ``METRICS_TOKEN``, not for anyone.

It used to be public: anyone could read how many payments, bookings and SOS
alerts there had been, and the traffic on every route.
"""

from __future__ import annotations

import httpx
import pytest
from fastapi import Depends, FastAPI
from httpx import ASGITransport, AsyncClient

from app.core.config import Settings
from app.core.exceptions import register_exception_handlers
from app.core.telemetry import metrics_access
from app.main import create_app

pytestmark = pytest.mark.asyncio

TOKEN = "m" * 40


def _settings(**overrides: object) -> Settings:
    base: dict[str, object] = {
        "SECRET_KEY": "a" * 40,
        "PAYMENTS_WEBHOOK_SIGNING_SECRET": "b" * 40,
        "TICKET_QR_SIGNING_SECRET": "c" * 40,
        "DATABASE_URL": "postgresql+asyncpg://u:p@localhost:5432/db",
        "DATABASE_URL_SYNC": "postgresql+psycopg://u:p@localhost:5432/db",
    }
    base.update(overrides)
    return Settings(**base)  # type: ignore[arg-type]


def _app(settings: Settings) -> FastAPI:
    app = FastAPI()
    register_exception_handlers(app)

    @app.get("/metrics", dependencies=[Depends(metrics_access(settings))])
    async def metrics() -> dict[str, str]:
        return {"metrics": "here"}

    return app


async def _get(app: FastAPI, headers: dict[str, str] | None = None) -> httpx.Response:
    async with AsyncClient(transport=ASGITransport(app=app), base_url="https://testserver") as c:
        return await c.get("/metrics", headers=headers or {})


class TestMetricsAccess:
    async def test_without_a_token_set_it_is_not_there(self) -> None:
        app = _app(_settings())
        assert (await _get(app)).status_code == 404
        assert (await _get(app, {"Authorization": "Bearer anything"})).status_code == 404

    async def test_a_missing_or_wrong_token_is_refused(self) -> None:
        app = _app(_settings(METRICS_TOKEN=TOKEN))
        assert (await _get(app)).status_code == 401
        assert (await _get(app, {"Authorization": "Bearer " + "x" * 40})).status_code == 401
        assert (await _get(app, {"Authorization": "Basic " + TOKEN})).status_code == 401

    async def test_the_right_token_reads_it(self) -> None:
        app = _app(_settings(METRICS_TOKEN=TOKEN))
        response = await _get(app, {"Authorization": "Bearer " + TOKEN})
        assert response.status_code == 200
        assert response.json() == {"metrics": "here"}
        assert (await _get(app, {"Authorization": "bearer " + TOKEN})).status_code == 200

    async def test_the_app_keeps_it_closed_by_default(self) -> None:
        async with AsyncClient(
            transport=ASGITransport(app=create_app()), base_url="https://testserver"
        ) as client:
            assert (await client.get("/metrics")).status_code == 404

"""Security headers on every reply (``app/middleware/security_headers.py``).

Render and Cloudflare forced HTTPS but sent none of these: a browser was never
told to keep to HTTPS, could guess a reply's type, and could keep a reply
holding tokens or personal data in its cache.
"""

from __future__ import annotations

from collections.abc import AsyncIterator

import httpx
import pytest
from fastapi import FastAPI
from fastapi.responses import HTMLResponse, JSONResponse, StreamingResponse
from httpx import ASGITransport, AsyncClient

from app.core.config import Settings
from app.main import create_app
from app.middleware.security_headers import (
    JSON_CONTENT_SECURITY_POLICY,
    SecurityHeadersMiddleware,
)

pytestmark = pytest.mark.asyncio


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

    @app.get("/api/v1/thing")
    async def thing() -> dict[str, str]:
        return {"ok": "yes"}

    @app.get("/api/v1/cached")
    async def cached() -> JSONResponse:
        return JSONResponse({"ok": "yes"}, headers={"Cache-Control": "public, max-age=60"})

    @app.get("/api/v1/stream")
    async def stream() -> StreamingResponse:
        async def chunks() -> AsyncIterator[bytes]:
            yield b"data: 1\n\n"

        return StreamingResponse(
            chunks(), media_type="text/event-stream", headers={"Cache-Control": "no-cache"}
        )

    @app.get("/share/abc")
    async def page() -> HTMLResponse:
        return HTMLResponse("<!doctype html><p>A shared trip</p>")

    app.add_middleware(SecurityHeadersMiddleware, settings=settings)
    return app


async def _get(app: FastAPI, path: str) -> httpx.Response:
    async with AsyncClient(transport=ASGITransport(app=app), base_url="https://testserver") as c:
        return await c.get(path)


class TestSecurityHeaders:
    async def test_every_reply_gets_the_browser_protections(self) -> None:
        settings = _settings()
        for path in ("/api/v1/thing", "/share/abc", "/not-a-route"):
            response = await _get(_app(settings), path)
            assert response.headers["x-content-type-options"] == "nosniff", path
            assert response.headers["x-frame-options"] == "DENY", path
            assert response.headers["referrer-policy"] == "strict-origin-when-cross-origin", path
            assert response.headers["strict-transport-security"] == (
                f"max-age={settings.SECURITY_HSTS_SECONDS}"
            ), path

    async def test_json_can_load_and_run_nothing(self) -> None:
        response = await _get(_app(_settings()), "/api/v1/thing")
        assert response.headers["content-security-policy"] == JSON_CONTENT_SECURITY_POLICY

    async def test_a_page_keeps_its_own_scripts_and_caching(self) -> None:
        response = await _get(_app(_settings()), "/share/abc")
        assert "content-security-policy" not in response.headers
        assert "cache-control" not in response.headers

    async def test_api_replies_are_not_stored_unless_they_say_otherwise(self) -> None:
        app = _app(_settings())
        assert (await _get(app, "/api/v1/thing")).headers["cache-control"] == "no-store"
        assert (await _get(app, "/api/v1/cached")).headers["cache-control"] == (
            "public, max-age=60"
        )
        streamed = await _get(app, "/api/v1/stream")
        assert streamed.headers["cache-control"] == "no-cache"
        assert streamed.headers["x-content-type-options"] == "nosniff"

    async def test_hsts_can_be_switched_off(self) -> None:
        response = await _get(_app(_settings(SECURITY_HSTS_SECONDS=0)), "/api/v1/thing")
        assert "strict-transport-security" not in response.headers
        assert response.headers["x-content-type-options"] == "nosniff"

    async def test_the_app_sends_them(self) -> None:
        response = await _get(create_app(), "/health/live")
        assert response.headers["x-content-type-options"] == "nosniff"
        assert "strict-transport-security" in response.headers

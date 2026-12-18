"""Counts answered requests and 5xx answers for the server-errors alert.

Plain ASGI, so it sees the status of every HTTP answer, the app's own error
replies included; a request that raises counts as a 500, which is what the
client gets. Counts are kept in memory and one task writes them to Redis
every few seconds (``alerts.count_response``), so a request never waits for
Redis or starts work of its own. Off when alerts are off
(``HEALTHCHECKS_PING_KEY`` empty). ``/metrics`` and ``/health/*`` aren't
counted: they are probes, not traffic. Render asks ``/health/live`` every few
seconds, and ``/health/worker`` answers 503 by design until the worker's
first heartbeat after a wake-up, which would read as a burst of errors.
"""

from __future__ import annotations

from starlette.types import ASGIApp, Message, Receive, Scope, Send

from app.core import alerts
from app.core.config import Settings

_NOT_COUNTED = ("/metrics", "/health/")


class ErrorRateMiddleware:
    def __init__(self, app: ASGIApp, settings: Settings) -> None:
        self.app = app
        self.enabled = alerts.alerts_enabled(settings)

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if not self.enabled or scope["type"] != "http" or scope["path"].startswith(_NOT_COUNTED):
            await self.app(scope, receive, send)
            return

        status_code = 500

        async def send_and_note_status(message: Message) -> None:
            nonlocal status_code
            if message["type"] == "http.response.start":
                status_code = message["status"]
            await send(message)

        try:
            await self.app(scope, receive, send_and_note_status)
        except Exception:
            # Not BaseException: a request cancelled at shutdown isn't a
            # server error.
            alerts.count_response(500)
            raise
        alerts.count_response(status_code)

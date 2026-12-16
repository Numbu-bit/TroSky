"""Counts answered requests and 5xx answers for the server-errors alert.

Plain ASGI, so it sees the status of every HTTP answer, the app's own error
replies included; a request that raises counts as a 500, which is what the
client gets. The count is written in the background (``record_response``),
so a request never waits for Redis. Off when alerts are off
(``HEALTHCHECKS_PING_KEY`` empty). ``/metrics`` isn't counted: a scraper's
requests aren't traffic.
"""

from __future__ import annotations

from starlette.types import ASGIApp, Message, Receive, Scope, Send

from app.core import alerts
from app.core.background import run_in_background
from app.core.config import Settings


class ErrorRateMiddleware:
    def __init__(self, app: ASGIApp, settings: Settings) -> None:
        self.app = app
        self.enabled = alerts.alerts_enabled(settings)

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if not self.enabled or scope["type"] != "http" or scope["path"].startswith("/metrics"):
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
            run_in_background(alerts.record_response(500), name="alert_count")
            raise
        run_in_background(alerts.record_response(status_code), name="alert_count")

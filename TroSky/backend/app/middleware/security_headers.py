"""Security headers on every HTTP response.

Render, and Cloudflare in front of it, redirect plain HTTP to HTTPS but add
none of these, so the API sends them itself:

* ``Strict-Transport-Security``: a browser that has reached the API once
  uses HTTPS for it from then on, even for a typed ``http://`` address.
  ``SECURITY_HSTS_SECONDS`` sets for how long; 0 leaves the header out.
  Browsers ignore it over plain HTTP, so local development is unaffected.
* ``X-Content-Type-Options: nosniff``: a browser takes the declared type at
  its word, so nothing the API returns runs as a script or a page it was
  not sent as.
* ``X-Frame-Options: DENY``: no other site can put the API's pages (the
  shared-trip page, the docs) inside a frame.
* ``Referrer-Policy: strict-origin-when-cross-origin``: another site learns
  at most the API's origin, never a path, so a shared-trip link's token
  doesn't leak to the map tiles its page loads.
* ``Content-Security-Policy: default-src 'none'; frame-ancestors 'none'``,
  on JSON only: a JSON reply opened as a page can load and run nothing.
  HTML (the shared-trip page, the docs) is left alone, as it loads scripts
  from a CDN.
* ``Cache-Control: no-store`` on API replies that don't set their own:
  tokens and personal data are never kept by a browser or a shared cache.

A header the response already set is kept as it is.

Pure ASGI rather than ``BaseHTTPMiddleware``, so it also covers streamed
replies (the admin stream) and the replies other middleware sends itself
(CORS preflights, the size limit's 413).
"""

from __future__ import annotations

from starlette.datastructures import MutableHeaders
from starlette.types import ASGIApp, Message, Receive, Scope, Send

from app.core.config import Settings

JSON_CONTENT_SECURITY_POLICY = "default-src 'none'; frame-ancestors 'none'"


class SecurityHeadersMiddleware:
    def __init__(self, app: ASGIApp, settings: Settings) -> None:
        self.app = app
        self._api_prefix = settings.API_PREFIX.rstrip("/")
        always = {
            "X-Content-Type-Options": "nosniff",
            "X-Frame-Options": "DENY",
            "Referrer-Policy": "strict-origin-when-cross-origin",
        }
        if settings.SECURITY_HSTS_SECONDS:
            always["Strict-Transport-Security"] = f"max-age={settings.SECURITY_HSTS_SECONDS}"
        self._always = always

    def _is_api(self, path: str) -> bool:
        return path == self._api_prefix or path.startswith(self._api_prefix + "/")

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if scope["type"] != "http":
            await self.app(scope, receive, send)
            return

        is_api = self._is_api(scope["path"])

        async def send_with_headers(message: Message) -> None:
            if message["type"] == "http.response.start":
                headers = MutableHeaders(scope=message)
                for name, value in self._always.items():
                    headers.setdefault(name, value)
                if "json" in headers.get("content-type", ""):
                    headers.setdefault("Content-Security-Policy", JSON_CONTENT_SECURITY_POLICY)
                if is_api:
                    headers.setdefault("Cache-Control", "no-store")
            await send(message)

        await self.app(scope, receive, send_with_headers)

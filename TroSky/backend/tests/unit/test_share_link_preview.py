"""The preview card of a shared-trip link (``GET /share/{token}``).

WhatsApp and other apps build the card from the page's Open Graph and Twitter
tags. Every trip gets the same generic card, and search engines stay out.
"""

from __future__ import annotations

import re
import struct

import pytest
from fastapi import FastAPI
from httpx import ASGITransport, AsyncClient, Response

from app.api.v1.shared_trips import page_router

pytestmark = pytest.mark.asyncio

TOKEN = "Ab3_dE-fGhIjKlMnOpQrStUv"
OTHER_TOKEN = "Zy9-xW_vUtSrQpOnMlKjIhGf"


async def _get(path: str, headers: dict[str, str] | None = None) -> Response:
    app = FastAPI()
    app.include_router(page_router)
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://testserver") as c:
        return await c.get(path, headers=headers)


def _meta(page: str) -> dict[str, str]:
    """``property`` or ``name`` -> ``content`` of each <meta> tag."""
    return dict(re.findall(r'<meta (?:property|name)="([^"]+)"\s+content="([^"]*)">', page))


class TestPreviewCard:
    async def test_the_page_has_open_graph_and_twitter_tags(self) -> None:
        meta = _meta((await _get(f"/share/{TOKEN}")).text)

        assert meta["og:title"] == meta["twitter:title"] == "TroSky live trip"
        assert meta["og:description"] == meta["twitter:description"]
        assert meta["og:image"] == meta["twitter:image"]
        assert meta["og:image"] == "http://testserver/share/link-preview.png"
        assert (meta["og:image:width"], meta["og:image:height"]) == ("1200", "630")
        assert meta["og:image:alt"] == meta["twitter:image:alt"]
        assert meta["twitter:card"] == "summary_large_image"

    async def test_search_engines_still_stay_out(self) -> None:
        assert _meta((await _get(f"/share/{TOKEN}")).text)["robots"] == "noindex"

    async def test_every_trip_gets_the_same_card(self) -> None:
        # Nothing about the trip, the passenger or the link is in the tags:
        # the page fetches the trip itself, after it opens.
        one = _meta((await _get(f"/share/{TOKEN}")).text)
        other = _meta((await _get(f"/share/{OTHER_TOKEN}")).text)

        assert one == other
        assert not any(TOKEN in content for content in one.values())

    async def test_the_picture_address_is_https_behind_the_proxy(self) -> None:
        page = await _get(f"/share/{TOKEN}", headers={"X-Forwarded-Proto": "https"})

        assert _meta(page.text)["og:image"] == "https://testserver/share/link-preview.png"

    async def test_every_placeholder_is_filled(self) -> None:
        page = (await _get(f"/share/{TOKEN}")).text

        assert "__IMAGE__" not in page
        assert "__API__" not in page
        assert f'const token = "{TOKEN}";' in page


class TestPreviewPicture:
    async def test_it_is_a_1200_by_630_png(self) -> None:
        response = await _get("/share/link-preview.png")

        assert response.status_code == 200
        assert response.headers["content-type"] == "image/png"
        assert response.content[:8] == b"\x89PNG\r\n\x1a\n"
        assert struct.unpack(">II", response.content[16:24]) == (1200, 630)

    async def test_it_is_small_enough_for_whatsapp(self) -> None:
        # WhatsApp drops preview pictures much over 300 KB.
        assert len((await _get("/share/link-preview.png")).content) < 300_000

    async def test_apps_may_keep_a_copy(self) -> None:
        response = await _get("/share/link-preview.png")

        assert response.headers["cache-control"] == "public, max-age=604800"

    async def test_a_link_still_needs_a_real_token(self) -> None:
        assert (await _get("/share/too-short")).status_code == 422

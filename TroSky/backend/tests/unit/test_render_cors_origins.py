"""The staging API's CORS origins in the root ``render.yaml``.

Browsers send an origin as scheme and host only, so an entry with a path or a
trailing "/" never matches and the site's requests are blocked. ``*`` would
let any site call the API from its visitors' browsers.
"""

from __future__ import annotations

import re
from pathlib import Path

import pytest

from app.core.config import Settings

BLUEPRINT = Path(__file__).resolve().parents[4] / "render.yaml"
ORIGIN = re.compile(r"^(https://[a-z0-9.-]+|http://localhost:\d+)$")


@pytest.fixture
def origins() -> list[str]:
    if not BLUEPRINT.exists():
        pytest.skip("render.yaml is outside this checkout")
    found = re.search(
        r'- key: CORS_ALLOWED_ORIGINS\n\s+value: "([^"]*)"',
        BLUEPRINT.read_text(encoding="utf-8"),
    )
    assert found, "CORS_ALLOWED_ORIGINS not found in render.yaml"
    return Settings(CORS_ALLOWED_ORIGINS=found.group(1)).cors_origins


def test_never_any_origin(origins: list[str]) -> None:
    assert not any("*" in origin for origin in origins)


def test_each_is_an_exact_origin(origins: list[str]) -> None:
    assert [origin for origin in origins if not ORIGIN.match(origin)] == []
    assert len(origins) == len(set(origins))


def test_the_dashboard_and_the_website_may_call_the_api(origins: list[str]) -> None:
    assert "https://trosky-admin.vercel.app" in origins
    assert "https://troskiconnectgh.onrender.com" in origins

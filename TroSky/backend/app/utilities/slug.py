"""Web addresses ("slugs") for what the public website shows.

A slug is the readable part of a page address: the route "Circle - Madina"
lives at ``/routes/circle-madina``. Slugs are given once and then kept: a
stop or route renamed later keeps its slug, so links to it keep working.
"""

from __future__ import annotations

import re
import unicodedata
from collections.abc import Awaitable, Callable, Iterable

SLUG_PATTERN = r"^[a-z0-9]+(?:-[a-z0-9]+)*$"
SLUG_MAX_LENGTH = 120

_NOT_ALPHANUMERIC = re.compile(r"[^a-z0-9]+")


def slugify(text: str, *, max_length: int = SLUG_MAX_LENGTH) -> str:
    """Lower-case letters and digits joined by single hyphens:
    ``"Kwame Nkrumah Circle (Accra)"`` becomes ``"kwame-nkrumah-circle-accra"``.
    Accents are dropped (``é`` becomes ``e``), any other character, such as
    an en dash, separates words, and text with nothing usable gives
    ``"place"``."""
    decomposed = unicodedata.normalize("NFKD", text.lower())
    plain = "".join(ch for ch in decomposed if not unicodedata.combining(ch))
    slug = _NOT_ALPHANUMERIC.sub("-", plain).strip("-")
    slug = slug[:max_length].rstrip("-")
    return slug or "place"


async def unique_slug(
    texts: Iterable[str],
    taken: Callable[[str], Awaitable[bool]],
    *,
    max_length: int = SLUG_MAX_LENGTH,
) -> str:
    """The first of ``texts``' slugs that ``taken`` says is free, else the
    first one numbered (``-2``, ``-3``, ...) until one is free."""
    candidates = [slugify(text, max_length=max_length) for text in texts if text.strip()]
    if not candidates:
        candidates = ["place"]
    for candidate in dict.fromkeys(candidates):
        if not await taken(candidate):
            return candidate
    base = candidates[0]
    number = 2
    while True:
        suffix = f"-{number}"
        candidate = base[: max_length - len(suffix)].rstrip("-") + suffix
        if not await taken(candidate):
            return candidate
        number += 1

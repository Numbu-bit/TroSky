"""Page addresses for the public website (``app.utilities.slug``)."""

from __future__ import annotations

import re

import pytest

from app.utilities.slug import SLUG_PATTERN, slugify, unique_slug


@pytest.mark.parametrize(
    ("text", "slug"),
    [
        ("Circle - Madina", "circle-madina"),
        ("Kwame Nkrumah Circle (Accra)", "kwame-nkrumah-circle-accra"),
        ("  Lapaz   Station  ", "lapaz-station"),
        ("Accra\u2013Kumasi Express", "accra-kumasi-express"),  # an en dash
        ("Café Nima", "cafe-nima"),
        ("37 Station", "37-station"),
        ("!!!", "place"),
        ("", "place"),
    ],
)
def test_slugify(text: str, slug: str) -> None:
    assert slugify(text) == slug
    assert re.match(SLUG_PATTERN, slugify(text))


def test_slugify_keeps_to_the_length_without_a_trailing_hyphen() -> None:
    slug = slugify("a" * 10 + " " + "b" * 10, max_length=11)

    assert slug == "a" * 10


class TestUniqueSlug:
    @staticmethod
    def _taken(*slugs: str):
        async def taken(slug: str) -> bool:
            return slug in slugs

        return taken

    async def test_the_first_free_text_wins(self) -> None:
        assert await unique_slug(["Main Station"], self._taken()) == "main-station"

    async def test_falls_back_to_the_next_text(self) -> None:
        slug = await unique_slug(
            ["Main Station", "Main Station Kumasi"], self._taken("main-station")
        )

        assert slug == "main-station-kumasi"

    async def test_then_numbers_the_first(self) -> None:
        slug = await unique_slug(
            ["Main Station", "Main Station Kumasi"],
            self._taken("main-station", "main-station-kumasi", "main-station-2"),
        )

        assert slug == "main-station-3"

    async def test_a_numbered_slug_stays_within_the_length(self) -> None:
        slug = await unique_slug(["x" * 20], self._taken("x" * 10), max_length=10)

        assert slug == "x" * 8 + "-2"

    async def test_blank_texts_are_skipped(self) -> None:
        assert await unique_slug(["", "  ", "Nima"], self._taken()) == "nima"

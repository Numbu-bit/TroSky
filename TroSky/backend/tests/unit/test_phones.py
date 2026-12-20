"""The test accounts' phone numbers (``tests/phones.py``) can't clash."""

from __future__ import annotations

import re
import secrets
from pathlib import Path

import pytest

from app.utilities.phone import normalize_phone_number
from tests import phones

BACKEND = Path(__file__).resolve().parents[2]


def test_a_number_drawn_twice_is_given_once(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setattr(phones, "_given", set())
    draws = iter([7, 7, 7, 8])
    monkeypatch.setattr(secrets, "randbelow", lambda _: next(draws))

    assert [phones.local_phone(), phones.local_phone()] == ["0540000007", "0540000008"]


@pytest.mark.parametrize("draw", [0, 1_234_567, 10**7 - 1])
def test_numbers_are_valid(monkeypatch: pytest.MonkeyPatch, draw: int) -> None:
    monkeypatch.setattr(phones, "_given", set())
    monkeypatch.setattr(secrets, "randbelow", lambda _: draw)
    local = phones.local_phone()
    phones._given.clear()

    assert phones.international_phone() == normalize_phone_number(local)


def test_nothing_else_uses_the_prefix_or_draws_its_own() -> None:
    own = re.compile(
        rf"\b{phones.PREFIX}\d{{7}}\b|\+?233{phones.PREFIX[1:]}\d{{7}}\b"  # written out
        r"|(?:\b0|\+233)\d\d\{(?:secrets|random)\."  # drawn at random
    )
    files = [*(BACKEND / "tests").rglob("*.py"), *(BACKEND / "scripts").rglob("*.py")]
    here = {Path(__file__).resolve(), Path(phones.__file__).resolve()}

    assert len(files) > 100
    assert [
        f"{file.relative_to(BACKEND)}: {match.group()}"
        for file in files
        if file.resolve() not in here
        for match in own.finditer(file.read_text(encoding="utf-8"))
    ] == []

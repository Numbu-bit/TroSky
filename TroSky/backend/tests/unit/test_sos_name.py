"""The name in an SOS text is typed by whoever sends it: it can't carry a link."""

from __future__ import annotations

import pytest

from app.services.safety_service import _name_for_text


@pytest.mark.parametrize(
    ("typed", "shown"),
    [
        ("Ama  Owusu", "Ama Owusu"),
        ("Nana Afia-Serwaa O'Brien", "Nana Afia-Serwaa O'Brien"),
        ("Kɔkɔɛ Agbéko", "Kɔkɔɛ Agbéko"),
        ("Claim GHS500 https://bit.ly/x1", "Claim GHS https bit ly x"),
        ("0241234567", ""),
    ],
)
def test_letters_only(typed: str, shown: str) -> None:
    assert _name_for_text(typed) == shown


def test_kept_short() -> None:
    assert len(_name_for_text("Ama " * 40)) <= 40

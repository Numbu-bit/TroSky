"""Ghana Card numbers: reading one as typed, and hiding one when shown."""

from __future__ import annotations

import re

# As printed on the card: GHA, nine digits, a check digit.
_CARD_NUMBER = re.compile(r"GHA-[0-9]{9}-[0-9]")


def parse_card_number(raw: str) -> str | None:
    """The number as stored, or ``None`` if it isn't one."""
    number = raw.strip().upper()
    return number if _CARD_NUMBER.fullmatch(number) else None


def mask_card_number(number: str | None) -> str | None:
    """``GHA-123456789-0`` as ``GHA-•••••6789-0``: enough for its owner to
    recognise it, not enough for anyone else to use it."""
    if number is None:
        return None
    if not _CARD_NUMBER.fullmatch(number):
        return "•••••"
    return f"{number[:4]}•••••{number[9:]}"

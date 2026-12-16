"""Booking and ticket references leave out 0, O, 1 and I
(``app/utilities/references.py``); old references still work."""

from __future__ import annotations

import re
from typing import Any, cast

import pytest

from app.repositories.booking_repository import BookingRepository
from app.repositories.ticket_repository import TicketRepository
from app.services.ticket_service import normalise_ticket_reference
from app.utilities.references import READABLE_ALPHABET, readable_code

# The generators touch no database.
_NO_SESSION = cast(Any, None)


def test_the_alphabet_has_no_lookalikes() -> None:
    assert set("01IO").isdisjoint(READABLE_ALPHABET)
    assert len(READABLE_ALPHABET) == len(set(READABLE_ALPHABET)) == 32
    assert READABLE_ALPHABET == "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"


def test_a_code_has_the_length_asked_for() -> None:
    assert len(readable_code()) == 8
    assert len(readable_code(12)) == 12


@pytest.mark.parametrize(
    ("make", "prefix"),
    [
        (BookingRepository(_NO_SESSION).generate_booking_reference, "TRK"),
        (TicketRepository(_NO_SESSION).generate_ticket_reference, "TKT"),
    ],
)
def test_new_references_never_use_0_o_1_or_i(make: Any, prefix: str) -> None:
    shape = re.compile(rf"^{prefix}-[2-9A-HJ-NP-Z]{{8}}$")
    references = [make() for _ in range(2000)]

    assert all(shape.match(reference) for reference in references)
    # Random, not one fixed code: 2000 draws from 32^8 never repeat.
    assert len(set(references)) == len(references)


@pytest.mark.parametrize(
    ("typed", "stored"),
    [
        ("TKT-O0I1QXA7", "TKT-O0I1QXA7"),
        ("tkt-o0i1qxa7", "TKT-O0I1QXA7"),
        ("o0i1 qxa7", "TKT-O0I1QXA7"),
    ],
)
def test_an_old_ticket_reference_is_looked_up_as_it_was_stored(typed: str, stored: str) -> None:
    # Nothing swaps O for 0 or I for 1, which would point an old reference
    # at a different ticket.
    assert normalise_ticket_reference(typed) == stored

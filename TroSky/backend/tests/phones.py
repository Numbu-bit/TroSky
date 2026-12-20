"""Phone numbers for test accounts: never the same one twice in a run.

API tests commit, and ``users.phone_number`` is unique, so two tests that drew
the same random number made one of them fail with ``PHONE_ALREADY_REGISTERED``.
Every test account gets its number here. The numbers written out in tests and
demo data stay clear of ``PREFIX``, so a random one can never match them either.
"""

from __future__ import annotations

import secrets

PREFIX = "054"  # MTN; every number under it is a valid one

_given: set[str] = set()


def local_phone() -> str:
    """A number as people write it at home: ``0541234567``."""
    while (number := f"{PREFIX}{secrets.randbelow(10**7):07d}") in _given:
        pass
    _given.add(number)
    return number


def international_phone() -> str:
    """A number as the database stores it: ``+233541234567``."""
    return "+233" + local_phone()[1:]

"""The random part of booking (``TRK-``) and ticket (``TKT-``) references.

People read these off a screen, type them in and say them over the phone,
so new ones leave out 0, O, 1 and I, the characters most often mixed up.
References made before this change may contain them and still work: every
lookup compares the whole reference as it was stored, and nothing rewrites
an old one.
"""

from __future__ import annotations

import secrets
import string

# 2-9 and A-Z without I and O: 32 characters, so eight of them still give
# about 10^12 references.
READABLE_ALPHABET = "".join(c for c in string.digits + string.ascii_uppercase if c not in "01IO")


def readable_code(length: int = 8) -> str:
    """``length`` random characters from :data:`READABLE_ALPHABET`."""
    return "".join(secrets.choice(READABLE_ALPHABET) for _ in range(length))

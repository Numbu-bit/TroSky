"""The boarding code a driver's phone shows and passengers scan.

``base64url("B1|trip_id|driver_id|window|signature")`` where ``window`` is
``floor(unix_time / rotate_seconds)`` and ``signature`` is
``HMAC-SHA256(key, "B1|trip_id|driver_id|window")``. The key is derived
from ``TICKET_QR_SIGNING_SECRET`` for this one purpose, so a boarding code
and a ticket's QR token can never be swapped for one another.

A valid signature only proves the server made the code. Whether it boards
anyone is decided by :class:`app.services.boarding_service.BoardingService`:
the window still being current, the trip and its driver, the passenger's
own paid ticket, and where their phone is.
"""

from __future__ import annotations

import base64
import hashlib
import hmac
import uuid
from dataclasses import dataclass
from datetime import UTC, datetime

_VERSION = "B1"
_SEPARATOR = "|"
_KEY_LABEL = b"trosky/boarding-code/v1"


@dataclass(frozen=True)
class BoardingCode:
    trip_id: uuid.UUID
    driver_id: uuid.UUID
    window: int


def _key(secret: str) -> bytes:
    return hmac.new(secret.encode("utf-8"), _KEY_LABEL, hashlib.sha256).digest()


def _sign(payload: str, secret: str) -> str:
    return hmac.new(_key(secret), payload.encode("utf-8"), hashlib.sha256).hexdigest()


def current_window(now: datetime, rotate_seconds: int) -> int:
    return int(now.timestamp()) // rotate_seconds


def window_ends_at(window: int, rotate_seconds: int) -> datetime:
    return datetime.fromtimestamp((window + 1) * rotate_seconds, tz=UTC)


def encode_boarding_code(code: BoardingCode, secret: str) -> str:
    payload = _SEPARATOR.join((_VERSION, str(code.trip_id), str(code.driver_id), str(code.window)))
    raw = f"{payload}{_SEPARATOR}{_sign(payload, secret)}"
    return base64.urlsafe_b64encode(raw.encode("utf-8")).decode("ascii").rstrip("=")


def decode_boarding_code(token: str, secret: str) -> BoardingCode | None:
    """The code if it is well formed and signed by this server, else
    ``None``. Never raises: a forged or garbled code is expected input."""
    try:
        padded = token + "=" * (-len(token) % 4)
        raw = base64.urlsafe_b64decode(padded.encode("ascii")).decode("utf-8")
        version, trip_id, driver_id, window, signature = raw.split(_SEPARATOR)
        if version != _VERSION:
            return None
        code = BoardingCode(uuid.UUID(trip_id), uuid.UUID(driver_id), int(window))
    except (ValueError, UnicodeDecodeError):
        return None
    payload = _SEPARATOR.join((version, trip_id, driver_id, window))
    # Bytes, not str: compare_digest raises on non-ASCII str.
    if not hmac.compare_digest(signature.encode("utf-8"), _sign(payload, secret).encode("ascii")):
        return None
    return code


def is_current(code: BoardingCode, now: datetime, rotate_seconds: int) -> bool:
    """Made in this window or the one before: at most two windows old, and
    never from the future."""
    return 0 <= current_window(now, rotate_seconds) - code.window <= 1

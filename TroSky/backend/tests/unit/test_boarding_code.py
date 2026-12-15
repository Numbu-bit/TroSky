"""The boarding-code codec: signed, versioned, and only briefly current."""

from __future__ import annotations

import base64
import uuid
from datetime import UTC, datetime, timedelta

from app.utilities.boarding_code import (
    BoardingCode,
    current_window,
    decode_boarding_code,
    encode_boarding_code,
    is_current,
)
from app.utilities.ticket_qr import decode_qr_token, encode_qr_token

SECRET = "unit-test-secret"
NOW = datetime(2026, 12, 15, 18, 0, 10, tzinfo=UTC)


def _code(window: int | None = None) -> BoardingCode:
    return BoardingCode(uuid.uuid4(), uuid.uuid4(), window or current_window(NOW, 30))


def test_round_trip() -> None:
    code = _code()
    assert decode_boarding_code(encode_boarding_code(code, SECRET), SECRET) == code


def test_a_changed_field_or_key_fails() -> None:
    code = _code()
    token = encode_boarding_code(code, SECRET)
    raw = base64.urlsafe_b64decode(token + "=" * (-len(token) % 4)).decode()
    tampered = raw.replace(str(code.window), str(code.window + 5), 1)
    retoken = base64.urlsafe_b64encode(tampered.encode()).decode().rstrip("=")
    assert decode_boarding_code(retoken, SECRET) is None
    assert decode_boarding_code(token, "another-secret") is None
    assert decode_boarding_code("", SECRET) is None
    assert decode_boarding_code("%%%", SECRET) is None


def test_ticket_tokens_and_boarding_codes_never_cross() -> None:
    ticket_token = encode_qr_token(uuid.uuid4(), NOW, SECRET)
    assert decode_boarding_code(ticket_token, SECRET) is None
    boarding_token = encode_boarding_code(_code(), SECRET)
    assert decode_qr_token(boarding_token, SECRET) is None


def test_current_for_two_windows_only() -> None:
    code = _code(current_window(NOW, 30))
    assert is_current(code, NOW, 30)
    assert is_current(code, NOW + timedelta(seconds=30), 30)
    assert not is_current(code, NOW + timedelta(seconds=60), 30)
    # Never from the future.
    assert not is_current(code, NOW - timedelta(seconds=30), 30)


def test_a_non_ascii_signature_is_refused_not_an_error() -> None:
    code = _code()
    raw = f"B1|{code.trip_id}|{code.driver_id}|{code.window}|\u00e9t\u00e9"
    token = base64.urlsafe_b64encode(raw.encode("utf-8")).decode().rstrip("=")
    assert decode_boarding_code(token, SECRET) is None

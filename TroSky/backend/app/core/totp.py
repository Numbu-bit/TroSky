"""Authenticator-app codes (TOTP, RFC 6238) and recovery codes for two-step
sign-in.

The codes are what Google Authenticator, Microsoft Authenticator, Authy and
the like show: six digits from a shared secret and the time, new every 30
seconds (HMAC-SHA1). A code is accepted for one step either side of now, so
a phone clock a little off still works.

The secret has to be read back to check a code, so it is stored encrypted
(Fernet), with a key derived from ``SECRET_KEY``. Changing ``SECRET_KEY``
therefore switches off everyone's authenticator app: they sign in with a
recovery code, or an admin resets them, and set it up again.
"""

from __future__ import annotations

import base64
import hashlib
import hmac
import secrets
import struct
from datetime import datetime
from urllib.parse import quote, urlencode

from cryptography.fernet import Fernet, InvalidToken
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.kdf.hkdf import HKDF

from app.core.config import Settings, get_settings

DIGITS = 6
PERIOD_SECONDS = 30
# Steps either side of now that are still accepted.
WINDOW = 1
SECRET_BYTES = 20  # 160 bits, as RFC 4226 recommends

RECOVERY_CODE_COUNT = 10
# No 0/O, 1/I/L: a recovery code is often copied by hand.
_RECOVERY_ALPHABET = "23456789ABCDEFGHJKMNPQRSTUVWXYZ"


class SecretUnreadableError(Exception):
    """The stored secret can't be decrypted: ``SECRET_KEY`` changed."""


def new_secret() -> str:
    """A fresh shared secret, base32 as authenticator apps expect."""
    return base64.b32encode(secrets.token_bytes(SECRET_BYTES)).decode("ascii").rstrip("=")


def _key(secret: str) -> bytes:
    padded = secret.upper() + "=" * (-len(secret) % 8)
    return base64.b32decode(padded)


def step_at(moment: datetime) -> int:
    return int(moment.timestamp()) // PERIOD_SECONDS


def code_at_step(secret: str, step: int, digits: int = DIGITS) -> str:
    """RFC 4226 HOTP for ``step``: what the authenticator shows then."""
    digest = hmac.new(_key(secret), struct.pack(">Q", step), hashlib.sha1).digest()
    offset = digest[-1] & 0x0F
    number = struct.unpack(">I", digest[offset : offset + 4])[0] & 0x7FFFFFFF
    return str(number % 10**digits).zfill(digits)


def matching_step(secret: str, code: str, moment: datetime) -> int | None:
    """The step ``code`` belongs to, within ``WINDOW`` steps of ``moment``;
    ``None`` when it matches none. Every step is compared in constant time."""
    cleaned = code.replace(" ", "").replace("-", "")
    if len(cleaned) != DIGITS or not cleaned.isdigit():
        return None
    now = step_at(moment)
    found = None
    for step in range(now - WINDOW, now + WINDOW + 1):
        if hmac.compare_digest(code_at_step(secret, step), cleaned):
            found = step
    return found


def provisioning_uri(secret: str, *, account: str, issuer: str) -> str:
    """The ``otpauth://`` address an authenticator app reads from a QR code."""
    label = quote(f"{issuer}:{account}", safe="")
    query = urlencode(
        {
            "secret": secret,
            "issuer": issuer,
            "algorithm": "SHA1",
            "digits": DIGITS,
            "period": PERIOD_SECONDS,
        }
    )
    return f"otpauth://totp/{label}?{query}"


def _fernet(settings: Settings) -> Fernet:
    key = HKDF(
        algorithm=hashes.SHA256(),
        length=32,
        salt=None,
        info=b"trosky-totp-secret-v1",
    ).derive(settings.SECRET_KEY.get_secret_value().encode("utf-8"))
    return Fernet(base64.urlsafe_b64encode(key))


def encrypt_secret(secret: str, settings: Settings | None = None) -> str:
    return _fernet(settings or get_settings()).encrypt(secret.encode("ascii")).decode("ascii")


def decrypt_secret(stored: str, settings: Settings | None = None) -> str:
    try:
        return _fernet(settings or get_settings()).decrypt(stored.encode("ascii")).decode("ascii")
    except InvalidToken as exc:
        raise SecretUnreadableError from exc


def new_recovery_codes(count: int = RECOVERY_CODE_COUNT) -> list[str]:
    """Single-use codes for when the phone is lost, as ``XXXX-XXXX``."""
    codes = []
    for _ in range(count):
        raw = "".join(secrets.choice(_RECOVERY_ALPHABET) for _ in range(8))
        codes.append(f"{raw[:4]}-{raw[4:]}")
    return codes


def normalize_recovery_code(code: str) -> str:
    """Upper case, without spaces or the dash: how a code is compared."""
    return "".join(ch for ch in code.upper() if ch.isalnum())


def hash_recovery_code(code: str, settings: Settings | None = None) -> str:
    """Keyed with ``SECRET_KEY``, like sign-in codes: a database copy alone
    isn't enough to try them offline."""
    key = (settings or get_settings()).SECRET_KEY.get_secret_value().encode("utf-8")
    return hmac.new(key, normalize_recovery_code(code).encode("ascii"), hashlib.sha256).hexdigest()


def looks_like_recovery_code(code: str) -> bool:
    """Eight characters once cleaned up; an authenticator code is six digits."""
    return len(normalize_recovery_code(code)) == 8

"""Two-step sign-in: an authenticator app (TOTP) and recovery codes.

See ``app.services.mfa_service`` for how they are used and
``app.core.totp`` for the codes themselves.
"""

from __future__ import annotations

import uuid
from datetime import datetime

from sqlalchemy import TIMESTAMP, BigInteger, ForeignKey, Index, Integer, String, Text
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import UUIDAuditBase


class UserTotp(UUIDAuditBase):
    """A person's authenticator app. Until ``confirmed_at`` is set it is only
    being set up, and sign-in doesn't ask for it."""

    __tablename__ = "user_totp"

    user_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, unique=True
    )
    # The shared secret, encrypted (app.core.totp.encrypt_secret).
    secret_encrypted: Mapped[str] = mapped_column(Text, nullable=False)
    confirmed_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)
    # The 30-second step of the last code accepted: the same code can't be
    # used twice, even within its minute.
    last_used_step: Mapped[int | None] = mapped_column(BigInteger, nullable=True)


class MfaRecoveryCode(UUIDAuditBase):
    """One single-use recovery code, as a keyed hash (never the code)."""

    __tablename__ = "mfa_recovery_codes"

    user_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    code_hash: Mapped[str] = mapped_column(String(64), nullable=False)
    used_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)

    __table_args__ = (Index("ix_mfa_recovery_codes_user_id", "user_id"),)


class MfaChallenge(UUIDAuditBase):
    """The step between a right password (or sign-in code) and the
    authenticator code: single use, short-lived, a few tries."""

    __tablename__ = "mfa_challenges"

    user_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    # SHA-256 of the token handed to the client (hash_opaque_token).
    token_hash: Mapped[str] = mapped_column(String(64), nullable=False, unique=True)
    expires_at: Mapped[datetime] = mapped_column(TIMESTAMP(timezone=True), nullable=False)
    attempts: Mapped[int] = mapped_column(Integer, nullable=False, default=0, server_default="0")
    used_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)

    __table_args__ = (Index("ix_mfa_challenges_user_id", "user_id"),)

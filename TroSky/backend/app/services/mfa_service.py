"""Two-step sign-in with an authenticator app (TOTP) and recovery codes.

- Set up: ``start_setup`` gives a secret and its ``otpauth://`` address (the
  QR code); ``confirm_setup`` switches it on once a code from the app is
  right, and returns ten single-use recovery codes, shown once.
- Signing in: after a right password or sign-in code, ``AuthService`` asks
  ``create_challenge`` for a short-lived token, and ``complete_challenge``
  takes it back with the code (``POST /auth/login/mfa``).
- Step-up: money and role actions want a code from the last
  ``MFA_STEP_UP_SECONDS`` (``app.api.auth_dependencies.require_recent_mfa``);
  ``step_up`` renews it for the session.
- An admin can reset someone else's (a lost phone): their authenticator,
  recovery codes and sessions all go.

Team members and fleet owners must use it once ``MFA_ENFORCED`` is on.
"""

from __future__ import annotations

import uuid
from collections.abc import Collection
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta

from redis.asyncio import Redis
from redis.exceptions import RedisError
from sqlalchemy import delete, func, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core import totp
from app.core.config import Settings, get_settings
from app.core.exceptions import (
    ConflictError,
    ForbiddenError,
    MfaChallengeExpiredError,
    MfaCodeInvalidError,
    NotFoundError,
    RateLimitExceededError,
)
from app.core.logging import get_logger
from app.core.permissions import Permission, Principal, SystemRole
from app.core.security import generate_opaque_token, hash_opaque_token
from app.models.identity import User, UserSession
from app.models.mfa import MfaChallenge, MfaRecoveryCode, UserTotp
from app.repositories.session_repository import SessionRepository
from app.repositories.user_repository import UserRepository

logger = get_logger(__name__)

# Who must use two-step sign-in once MFA_ENFORCED is on.
MFA_ROLES = frozenset(
    {
        SystemRole.SUPER_ADMIN.value,
        SystemRole.ADMIN.value,
        SystemRole.STAFF.value,
        SystemRole.FLEET_OWNER.value,
    }
)
_TEAM_RANK = {SystemRole.STAFF.value: 1, SystemRole.ADMIN.value: 2, SystemRole.SUPER_ADMIN.value: 3}


def requires_mfa(roles: Collection[str]) -> bool:
    return any(role in MFA_ROLES for role in roles)


def _rank(roles: Collection[str]) -> int:
    return max((_TEAM_RANK.get(role, 0) for role in roles), default=0)


@dataclass(frozen=True)
class MfaStatus:
    enabled: bool
    enabled_at: datetime | None
    setup_pending: bool
    recovery_codes_left: int
    required: bool
    enforced: bool
    verified_until: datetime | None


class MfaService:
    def __init__(
        self, session: AsyncSession, redis: Redis | None = None, settings: Settings | None = None
    ) -> None:
        self._session = session
        self._redis = redis
        self._settings = settings or get_settings()
        self._sessions = SessionRepository(session)
        self._users = UserRepository(session)

    # ------------------------------------------------------------ reading
    async def _totp(self, user_id: uuid.UUID) -> UserTotp | None:
        record: UserTotp | None = await self._session.scalar(
            select(UserTotp).where(UserTotp.user_id == user_id)
        )
        return record

    async def is_enabled(self, user_id: uuid.UUID) -> bool:
        confirmed = await self._session.scalar(
            select(UserTotp.confirmed_at).where(UserTotp.user_id == user_id)
        )
        return confirmed is not None

    async def status(self, principal: Principal) -> MfaStatus:
        record = await self._totp(principal.user_id)
        left = await self._session.scalar(
            select(func.count(MfaRecoveryCode.id)).where(
                MfaRecoveryCode.user_id == principal.user_id, MfaRecoveryCode.used_at.is_(None)
            )
        )
        enabled = record is not None and record.confirmed_at is not None
        verified_at = principal.mfa_verified_at if enabled else None
        return MfaStatus(
            enabled=enabled,
            enabled_at=record.confirmed_at if record else None,
            setup_pending=record is not None and record.confirmed_at is None,
            recovery_codes_left=int(left or 0) if enabled else 0,
            required=requires_mfa(principal.roles),
            enforced=self._settings.MFA_ENFORCED,
            verified_until=(
                verified_at + timedelta(seconds=self._settings.MFA_STEP_UP_SECONDS)
                if verified_at
                else None
            ),
        )

    # ------------------------------------------------------------- set up
    async def start_setup(self, user: User) -> tuple[str, str]:
        """A new secret and its ``otpauth://`` address. Starting again
        replaces a secret not yet confirmed."""
        record = await self._totp(user.id)
        if record is not None and record.confirmed_at is not None:
            raise ConflictError("Two-step sign-in is already on.", code="MFA_ALREADY_ON")
        secret = totp.new_secret()
        encrypted = totp.encrypt_secret(secret, self._settings)
        if record is None:
            self._session.add(UserTotp(user_id=user.id, secret_encrypted=encrypted))
        else:
            record.secret_encrypted = encrypted
            record.last_used_step = None
        await self._session.flush()
        account = user.email or user.phone_number or str(user.id)
        uri = totp.provisioning_uri(secret, account=account, issuer=self._settings.MFA_ISSUER)
        return secret, uri

    async def confirm_setup(
        self, user_id: uuid.UUID, session_id: uuid.UUID, code: str
    ) -> list[str]:
        """Switch it on with a code from the app; the recovery codes, once."""
        record = await self._totp(user_id)
        if record is None:
            raise ConflictError("Start setting up two-step sign-in first.", code="MFA_NOT_SET_UP")
        if record.confirmed_at is not None:
            raise ConflictError("Two-step sign-in is already on.", code="MFA_ALREADY_ON")
        await self._refuse_if_too_many_failures(user_id)
        now = datetime.now(UTC)
        step = self._matching_step(record, code, now)
        if step is None:
            await self._count_failure(user_id)
            raise MfaCodeInvalidError()
        record.confirmed_at = now
        record.last_used_step = step
        codes = await self._replace_recovery_codes(user_id)
        await self._mark_verified(session_id, now)
        await self._forget_failures(user_id)
        logger.info("mfa_enabled", user_id=str(user_id))
        return codes

    # ---------------------------------------------------- checking a code
    def _matching_step(self, record: UserTotp, code: str, now: datetime) -> int | None:
        try:
            secret = totp.decrypt_secret(record.secret_encrypted, self._settings)
        except totp.SecretUnreadableError:
            # SECRET_KEY changed: only recovery codes (or an admin reset) help.
            logger.warning("mfa_secret_unreadable", user_id=str(record.user_id))
            return None
        step = totp.matching_step(secret, code, now)
        if step is None or (record.last_used_step is not None and step <= record.last_used_step):
            return None
        return step

    async def check_code(self, user_id: uuid.UUID, code: str) -> bool:
        """An authenticator code (not one used before) or an unused recovery
        code, which is then used up. Only once two-step sign-in is on."""
        record = await self._totp(user_id)
        if record is None or record.confirmed_at is None:
            return False
        if totp.looks_like_recovery_code(code):
            used = await self._session.execute(
                update(MfaRecoveryCode)
                .where(
                    MfaRecoveryCode.user_id == user_id,
                    MfaRecoveryCode.code_hash == totp.hash_recovery_code(code, self._settings),
                    MfaRecoveryCode.used_at.is_(None),
                )
                .values(used_at=datetime.now(UTC))
                .returning(MfaRecoveryCode.id)
            )
            if used.first() is None:
                return False
            logger.info("mfa_recovery_code_used", user_id=str(user_id))
            return True
        step = self._matching_step(record, code, datetime.now(UTC))
        if step is None:
            return False
        record.last_used_step = step
        await self._session.flush()
        return True

    async def _require_code(self, user_id: uuid.UUID, code: str) -> None:
        await self._refuse_if_too_many_failures(user_id)
        if not await self.check_code(user_id, code):
            await self._count_failure(user_id)
            raise MfaCodeInvalidError()
        await self._forget_failures(user_id)

    # --------------------------------------------------------- signed in
    async def step_up(self, user_id: uuid.UUID, session_id: uuid.UUID, code: str) -> datetime:
        """A fresh code for this session; until when sensitive actions go
        ahead without another."""
        if not await self.is_enabled(user_id):
            raise ConflictError("Two-step sign-in is off.", code="MFA_NOT_ON")
        await self._require_code(user_id, code)
        now = datetime.now(UTC)
        await self._mark_verified(session_id, now)
        return now + timedelta(seconds=self._settings.MFA_STEP_UP_SECONDS)

    async def new_recovery_codes(self, user_id: uuid.UUID, code: str) -> list[str]:
        """Ten new codes; the old ones stop working."""
        if not await self.is_enabled(user_id):
            raise ConflictError("Two-step sign-in is off.", code="MFA_NOT_ON")
        await self._require_code(user_id, code)
        return await self._replace_recovery_codes(user_id)

    async def disable(self, principal: Principal, code: str) -> None:
        if not await self.is_enabled(principal.user_id):
            raise ConflictError("Two-step sign-in is off.", code="MFA_NOT_ON")
        if self._settings.MFA_ENFORCED and requires_mfa(principal.roles):
            raise ConflictError(
                "Your account must use two-step sign-in.", code="MFA_REQUIRED_FOR_ROLE"
            )
        await self._require_code(principal.user_id, code)
        await self._remove(principal.user_id)
        logger.info("mfa_disabled", user_id=str(principal.user_id))

    async def reset_for(self, user_id: uuid.UUID, *, by: Principal) -> None:
        """An admin switches off someone else's two-step sign-in (a lost
        phone) and signs them out everywhere. A team member's needs
        ``admins:manage`` and a rank at least theirs."""
        if user_id == by.user_id:
            raise ForbiddenError(
                "Switch off your own two-step sign-in in your account settings.",
                code="OWN_MFA_RESET",
            )
        user = await self._users.get_by_id(user_id)
        if user is None:
            raise NotFoundError("User not found.")
        roles = await self._users.get_roles_for_user(user_id)
        if _rank(roles) and (
            not by.has_permission(Permission.ADMINS_MANAGE) or _rank(roles) > _rank(by.roles)
        ):
            raise ForbiddenError(
                "You cannot reset two-step sign-in for this team member.", code="MFA_RESET_REFUSED"
            )
        if await self._totp(user_id) is None:
            raise ConflictError("Two-step sign-in is off for this account.", code="MFA_NOT_ON")
        await self._remove(user_id)
        await self._sessions.revoke_all_sessions_for_user(user_id, reason="mfa_reset")
        logger.info("mfa_reset", user_id=str(user_id), by=str(by.user_id))

    async def _remove(self, user_id: uuid.UUID) -> None:
        for model in (UserTotp, MfaRecoveryCode, MfaChallenge):
            await self._session.execute(delete(model).where(model.user_id == user_id))
        await self._session.flush()

    async def _replace_recovery_codes(self, user_id: uuid.UUID) -> list[str]:
        await self._session.execute(
            delete(MfaRecoveryCode).where(MfaRecoveryCode.user_id == user_id)
        )
        codes = totp.new_recovery_codes()
        self._session.add_all(
            MfaRecoveryCode(
                user_id=user_id, code_hash=totp.hash_recovery_code(code, self._settings)
            )
            for code in codes
        )
        await self._session.flush()
        return codes

    async def _mark_verified(self, session_id: uuid.UUID, at: datetime) -> None:
        await self._session.execute(
            update(UserSession).where(UserSession.id == session_id).values(mfa_verified_at=at)
        )

    async def mark_verified(self, session_id: uuid.UUID) -> None:
        await self._mark_verified(session_id, datetime.now(UTC))

    # --------------------------------------------------------- signing in
    async def create_challenge(self, user_id: uuid.UUID) -> str:
        """The token for ``POST /auth/login/mfa``; only its hash is kept."""
        raw = generate_opaque_token()
        self._session.add(
            MfaChallenge(
                user_id=user_id,
                token_hash=hash_opaque_token(raw),
                expires_at=datetime.now(UTC)
                + timedelta(seconds=self._settings.MFA_CHALLENGE_TTL_SECONDS),
            )
        )
        await self._session.flush()
        return raw

    async def challenge_owner(self, raw_token: str) -> uuid.UUID | None:
        owner: uuid.UUID | None = await self._session.scalar(
            select(MfaChallenge.user_id).where(
                MfaChallenge.token_hash == hash_opaque_token(raw_token)
            )
        )
        return owner

    async def complete_challenge(self, raw_token: str, code: str) -> uuid.UUID:
        """Whose sign-in this is, once the code is right. A wrong code costs
        one of ``MFA_CHALLENGE_MAX_ATTEMPTS`` tries (the caller keeps that
        write); then the challenge is spent and they sign in again."""
        now = datetime.now(UTC)
        challenge = await self._session.scalar(
            select(MfaChallenge)
            .where(MfaChallenge.token_hash == hash_opaque_token(raw_token))
            .with_for_update()
        )
        if (
            challenge is None
            or challenge.used_at is not None
            or challenge.expires_at <= now
            or challenge.attempts >= self._settings.MFA_CHALLENGE_MAX_ATTEMPTS
        ):
            raise MfaChallengeExpiredError()
        if not await self.check_code(challenge.user_id, code):
            challenge.attempts += 1
            if challenge.attempts >= self._settings.MFA_CHALLENGE_MAX_ATTEMPTS:
                challenge.used_at = now
            await self._session.flush()
            raise MfaCodeInvalidError(
                details={
                    "attempts_left": self._settings.MFA_CHALLENGE_MAX_ATTEMPTS - challenge.attempts
                }
            )
        challenge.used_at = now
        await self._session.flush()
        return challenge.user_id

    # ------------------------------------------- wrong codes while signed in
    def _failures_key(self, user_id: uuid.UUID) -> str:
        return f"mfa:failures:{user_id}"

    async def _refuse_if_too_many_failures(self, user_id: uuid.UUID) -> None:
        """429 after ``LOGIN_MAX_FAILED_ATTEMPTS`` wrong codes in a row, for
        ``LOGIN_LOCKOUT_SECONDS``. Without Redis, the route's rate limit is
        all that holds."""
        if self._redis is None:
            return
        try:
            failures = int(await self._redis.get(self._failures_key(user_id)) or 0)
        except RedisError:
            logger.warning("mfa_failures_unavailable")
            return
        if failures >= self._settings.LOGIN_MAX_FAILED_ATTEMPTS:
            raise RateLimitExceededError(
                "Too many wrong codes. Try again later.", code="MFA_TOO_MANY_ATTEMPTS"
            )

    async def _count_failure(self, user_id: uuid.UUID) -> None:
        if self._redis is None:
            return
        try:
            async with self._redis.pipeline(transaction=True) as pipe:
                pipe.incr(self._failures_key(user_id))
                pipe.expire(self._failures_key(user_id), self._settings.LOGIN_LOCKOUT_SECONDS)
                await pipe.execute()
        except RedisError:
            logger.warning("mfa_failures_unavailable")

    async def _forget_failures(self, user_id: uuid.UUID) -> None:
        if self._redis is None:
            return
        try:
            await self._redis.delete(self._failures_key(user_id))
        except RedisError:
            logger.warning("mfa_failures_unavailable")

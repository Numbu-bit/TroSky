"""Identity dependencies: who the caller is, and the auth/user services.

This is where the *real* ``get_current_principal`` (JWT + session
validation, backed by the database) lives. ``app.core.permissions`` defines
only the authorization *mechanism* (``Principal``, ``require_roles``,
``require_permissions``) against a placeholder principal resolver, deferring
to a real implementation to keep that module free of repository/database
imports. ``app.main.create_app`` wires this implementation in via
``app.dependency_overrides`` -- see the comment there for why.
"""

from __future__ import annotations

import uuid
from datetime import UTC, datetime, timedelta
from typing import Annotated

from fastapi import Depends, Request
from fastapi.security import HTTPAuthorizationCredentials
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.common_dependencies import DbSession, EmailProviderDep, RedisClient, SmsProviderDep
from app.core.config import get_settings
from app.core.database import keep_writes_on_failure
from app.core.exceptions import (
    AccountSuspendedError,
    MfaSetupRequiredError,
    StepUpRequiredError,
    UnauthorizedError,
)
from app.core.permissions import Principal, bearer_scheme
from app.core.security import TokenError, TokenType, decode_token
from app.models.mfa import UserTotp
from app.repositories.session_repository import SessionRepository
from app.repositories.user_repository import UserRepository
from app.services.auth_service import AuthService
from app.services.mfa_service import MfaService, requires_mfa
from app.services.session_limits import (
    activity_time,
    is_team,
    moved_on,
    session_ended,
    why_ended,
)
from app.services.user_service import UserService

_bearer_scheme = bearer_scheme  # the same scheme the permission guards declare


async def resolve_principal(
    db: AsyncSession, token: str, *, activity: datetime | None = None
) -> Principal:
    """Everything that makes an access token *currently* valid: signature
    and expiry, a session that has not been revoked, and an account that is
    still active and not suspended. Roles and permissions are loaded fresh
    from the database, never trusted from the token's own claims.

    This is the single implementation behind both transports: HTTP requests
    (``get_current_principal``) and the tracking WebSocket, which cannot use
    FastAPI dependencies. Keeping one copy is what guarantees that a logout
    or a suspension cuts off both in the same way.

    ``activity``: when the person last did something (an HTTP request);
    ``None`` for a WebSocket's re-checks, which aren't activity.

    Raises ``UnauthorizedError`` or ``AccountSuspendedError``.
    """
    try:
        claims = decode_token(token, expected_type=TokenType.ACCESS)
    except TokenError as exc:
        raise UnauthorizedError("Invalid or expired access token.") from exc
    return await principal_for_session(
        db, user_id=claims.subject_user_id, session_id=claims.session_id, activity=activity
    )


async def principal_for_session(
    db: AsyncSession,
    *,
    user_id: uuid.UUID,
    session_id: uuid.UUID,
    activity: datetime | None = None,
) -> Principal:
    """The checks ``resolve_principal`` makes once the token itself is
    accepted: the session is not revoked, the account is active and not
    suspended, a team member's session hasn't run out
    (``app.services.session_limits``), and fresh roles and permissions.
    Also used on its own for a WebSocket opened with a one-time ticket
    (``app.core.ws_tickets``), which names the session it was issued to
    rather than carrying a token.

    Raises ``UnauthorizedError`` or ``AccountSuspendedError``.
    """
    sessions = SessionRepository(db)
    session_record = await sessions.get_active_session(session_id)
    if session_record is None:
        raise UnauthorizedError("This session has been revoked.")

    users = UserRepository(db)
    user = await users.get_by_id(user_id)
    if user is None:
        raise UnauthorizedError("Account no longer exists.")
    if user.is_suspended:
        raise AccountSuspendedError(details={"reason": user.suspended_reason})
    if not user.is_active:
        raise UnauthorizedError("Account is not active.")

    roles = await users.get_roles_for_user(user.id)
    ended = why_ended(session_record, roles, now=datetime.now(UTC), settings=get_settings())
    if ended:
        await sessions.revoke_session(session_id, reason=ended)
        keep_writes_on_failure(db)
        raise session_ended(ended)
    if activity is not None and is_team(roles) and moved_on(session_record, activity):
        session_record.last_seen_at = activity
        await db.flush()

    permissions = await users.get_permissions_for_roles(roles)
    permissions |= await users.get_granted_permissions(user.id)
    mfa_on = await db.scalar(select(UserTotp.confirmed_at).where(UserTotp.user_id == user.id))

    return Principal(
        user_id=user.id,
        session_id=session_id,
        roles=frozenset(roles),
        permissions=frozenset(permissions),
        is_active=True,
        mfa_enabled=mfa_on is not None,
        mfa_verified_at=session_record.mfa_verified_at,
    )


def _may_use_without_mfa(request: Request) -> bool:
    """What someone who must set up two-step sign-in can still reach:
    signing in and out, setting it up (``/auth/...``), and who they are."""
    prefix = get_settings().API_PREFIX
    path = request.url.path
    if path.startswith(f"{prefix}/auth/"):
        return True
    return request.method == "GET" and path in {f"{prefix}/users/me", f"{prefix}/admin/me"}


async def get_current_principal(
    request: Request,
    db: DbSession,
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(_bearer_scheme)],
) -> Principal:
    """Resolve the authenticated caller from the ``Authorization: Bearer``
    header -- see ``resolve_principal`` for what is checked."""
    if credentials is None:
        raise UnauthorizedError("Authentication is required.")
    principal = await resolve_principal(db, credentials.credentials, activity=_activity(request))
    request.state.principal = principal
    if (
        get_settings().MFA_ENFORCED
        and not principal.mfa_enabled
        and requires_mfa(principal.roles)
        and not _may_use_without_mfa(request)
    ):
        raise MfaSetupRequiredError()
    return principal


async def require_recent_mfa(
    principal: Annotated[Principal, Depends(get_current_principal)],
) -> Principal:
    """For money and role actions: when two-step sign-in is on, this
    session must have proved the authenticator code in the last
    ``MFA_STEP_UP_SECONDS`` (403 ``STEP_UP_REQUIRED``; then
    ``POST /auth/mfa/step-up``). Nothing to check while it is off: once
    ``MFA_ENFORCED`` is on, those who must use it can't get this far
    without it."""
    if not principal.mfa_enabled:
        return principal
    seconds = get_settings().MFA_STEP_UP_SECONDS
    verified = principal.mfa_verified_at
    if verified is None or datetime.now(UTC) - verified > timedelta(seconds=seconds):
        raise StepUpRequiredError(details={"step_up_seconds": seconds})
    return principal


RecentMfa = Depends(require_recent_mfa)


async def get_optional_principal(
    request: Request,
    db: DbSession,
) -> Principal | None:
    """Like ``get_current_principal``, but returns ``None`` instead of
    raising when no bearer token is present. For endpoints that remain
    public but gate individual response fields on who's asking
    (``GET /trips/{id}`` driver phone, etc.).

    Reads the Authorization header manually rather than depending on
    ``HTTPBearer`` so that FastAPI does NOT advertise the operation as
    requiring auth in the OpenAPI spec (that would move the endpoint
    out of the published "public" list and confuse Swagger's Authorize
    flow)."""
    header = request.headers.get("authorization")
    if not header:
        return None
    scheme, _, token = header.partition(" ")
    if scheme.lower() != "bearer" or not token:
        return None
    principal = await resolve_principal(db, token, activity=_activity(request))
    request.state.principal = principal
    return principal


def _activity(request: Request) -> datetime:
    """When the person last did something: ``X-Last-Activity`` if the client
    sends it (the dashboard does, so its polling doesn't keep a session
    alive), else now."""
    return activity_time(request.headers.get("x-last-activity"), now=datetime.now(UTC))


CurrentPrincipal = Annotated[Principal, Depends(get_current_principal)]
OptionalPrincipal = Annotated[Principal | None, Depends(get_optional_principal)]


def get_auth_service(
    db: DbSession, redis: RedisClient, sms: SmsProviderDep, email: EmailProviderDep
) -> AuthService:
    """Bundles the four low-level dependencies ``AuthService`` needs into a
    single injectable, so route signatures don't repeat them."""
    return AuthService(db, redis, sms, email)


def get_mfa_service(db: DbSession, redis: RedisClient) -> MfaService:
    return MfaService(db, redis)


def get_user_service(db: DbSession) -> UserService:
    return UserService(db)


AuthServiceDep = Annotated[AuthService, Depends(get_auth_service)]
MfaServiceDep = Annotated[MfaService, Depends(get_mfa_service)]
UserServiceDep = Annotated[UserService, Depends(get_user_service)]

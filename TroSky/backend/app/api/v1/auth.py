"""Authentication and session management endpoints."""

from __future__ import annotations

import uuid
from datetime import UTC, datetime, timedelta

from fastapi import APIRouter, Depends, Request, status

from app.api.auth_dependencies import MfaServiceDep, get_current_principal
from app.api.dependencies import AuthServiceDep, CurrentPrincipal, DbSession, RedisClient
from app.core.client_ip import resolve_client_ip
from app.core.config import get_settings
from app.core.exceptions import NotFoundError
from app.core.ratelimit import rate_limit
from app.core.ws_tickets import issue_ticket
from app.repositories.user_repository import UserRepository
from app.schemas.auth import (
    CodeSentResponse,
    ForgotPasswordRequest,
    LoginRequest,
    MfaCodeRequest,
    MfaLoginRequest,
    MfaSetupResponse,
    MfaStatusResponse,
    OtpLoginRequest,
    RecoveryCodesResponse,
    RefreshRequest,
    RegisterRequest,
    RegisterResponse,
    ResendOtpRequest,
    ResetPasswordRequest,
    SessionResponse,
    StepUpResponse,
    TokenPairResponse,
    VerifyOtpRequest,
    WsTicketResponse,
)
from app.schemas.common import MessageResponse

router = APIRouter()


def _client_ip(request: Request) -> str | None:
    """The address saved on a new session. ``X-Forwarded-For`` is believed
    only from our own proxies (``TRUSTED_PROXY_CIDRS``), as for rate limits:
    anyone else could write any address into it."""
    return resolve_client_ip(request, get_settings().trusted_proxy_networks)


def _user_agent(request: Request) -> str | None:
    return request.headers.get("user-agent")


@router.post(
    "/register",
    response_model=RegisterResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(rate_limit("auth:register"))],
)
async def register(body: RegisterRequest, auth: AuthServiceDep) -> RegisterResponse:
    """Register a passenger, driver, or fleet-owner account. Never creates
    an administrator account — see README security notes."""
    user, otp_target = await auth.register(body)
    response = RegisterResponse(
        user_id=user.id, phone_number=user.phone_number, otp_sent_to=otp_target
    )
    if "@" in otp_target:  # codes go by email (OTP_DELIVERY_CHANNEL=email)
        response.message = "Registration successful. Verify your email address with the code sent."
    return response


@router.post(
    "/verify-otp",
    response_model=MessageResponse,
    dependencies=[Depends(rate_limit("auth:otp_verify"))],
)
async def verify_otp(body: VerifyOtpRequest, auth: AuthServiceDep) -> MessageResponse:
    """Verify an OTP for the given purpose. For ``registration`` /
    ``phone_verification`` / ``email_verification``, this also marks the
    corresponding contact detail as verified."""
    await auth.verify_otp(body.target, body.purpose, body.code)
    return MessageResponse(message="OTP verified successfully.")


@router.post(
    "/resend-otp",
    response_model=CodeSentResponse,
    dependencies=[Depends(rate_limit("auth:otp_request"))],
)
async def resend_otp(body: ResendOtpRequest, auth: AuthServiceDep) -> CodeSentResponse:
    """Request a new OTP for a given target and purpose (registration,
    login, phone/email verification, or password reset).

    The target may be written in any form (``0241234567`` or
    ``+233241234567``). A code is only sent to a registered account; for
    any other target the response is identical but nothing is sent. When
    the server sends codes by email (``OTP_DELIVERY_CHANNEL=email``), the
    code goes to the account's email address whatever channel is asked for;
    ``channel`` in the answer says which (the same for every target)."""
    await auth.resend_otp(body.target, body.purpose, body.channel)
    return CodeSentResponse(
        message="A new verification code has been sent.",
        channel=get_settings().OTP_DELIVERY_CHANNEL,
    )


@router.post(
    "/login",
    response_model=TokenPairResponse,
    dependencies=[Depends(rate_limit("auth:login"))],
)
async def login(body: LoginRequest, request: Request, auth: AuthServiceDep) -> TokenPairResponse:
    """Authenticate with a phone number or email + password."""
    return await auth.login_password(
        body.identifier, body.password, body.device, _client_ip(request), _user_agent(request)
    )


@router.post(
    "/otp-login",
    response_model=TokenPairResponse,
    dependencies=[Depends(rate_limit("auth:login"))],
)
async def otp_login(
    body: OtpLoginRequest, request: Request, auth: AuthServiceDep
) -> TokenPairResponse:
    """Passwordless login: complete with a code previously requested via
    ``POST /auth/resend-otp`` with ``purpose=login``."""
    return await auth.login_otp(
        body.target, body.code, body.device, _client_ip(request), _user_agent(request)
    )


@router.post(
    "/login/mfa",
    response_model=TokenPairResponse,
    dependencies=[Depends(rate_limit("auth:mfa_login"))],
)
async def login_mfa(
    body: MfaLoginRequest, request: Request, auth: AuthServiceDep
) -> TokenPairResponse:
    """Second step of signing in with two-step sign-in on. ``/login`` and
    ``/otp-login`` answer 403 ``MFA_REQUIRED`` with ``details.mfa_token``
    (valid ``MFA_CHALLENGE_TTL_SECONDS``, 5 tries); send it here with the 6
    digits from the authenticator app, or a recovery code.

    400 ``MFA_CODE_INVALID`` (``details.attempts_left``) on a wrong code,
    which also counts towards locking the account as a wrong password does;
    401 ``MFA_CHALLENGE_EXPIRED`` when the token is too old, used, or out of
    tries: sign in again."""
    return await auth.login_mfa(
        body.mfa_token, body.code, body.device, _client_ip(request), _user_agent(request)
    )


@router.get("/mfa", response_model=MfaStatusResponse)
async def mfa_status(principal: CurrentPrincipal, mfa: MfaServiceDep) -> MfaStatusResponse:
    """Whether two-step sign-in is on, whether this account must use it,
    and until when this session may do money and role actions without a
    new code."""
    status_ = await mfa.status(principal)
    return MfaStatusResponse(
        enabled=status_.enabled,
        enabled_at=status_.enabled_at,
        setup_pending=status_.setup_pending,
        recovery_codes_left=status_.recovery_codes_left,
        required=status_.required,
        enforced=status_.enforced,
        verified_until=status_.verified_until,
    )


@router.post(
    "/mfa/totp/setup",
    response_model=MfaSetupResponse,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("auth:mfa"))],
)
async def start_mfa_setup(
    principal: CurrentPrincipal, mfa: MfaServiceDep, db: DbSession
) -> MfaSetupResponse:
    """Start setting up an authenticator app: show ``otpauth_uri`` as a QR
    code (and ``secret`` for typing in), then confirm with a code from the
    app. Starting again replaces an unconfirmed secret. 409
    ``MFA_ALREADY_ON``."""
    user = await UserRepository(db).get_by_id(principal.user_id)
    if user is None:
        raise NotFoundError("User not found.")
    secret, uri = await mfa.start_setup(user)
    return MfaSetupResponse(secret=secret, otpauth_uri=uri)


@router.post(
    "/mfa/totp/confirm",
    response_model=RecoveryCodesResponse,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("auth:mfa"))],
)
async def confirm_mfa_setup(
    body: MfaCodeRequest, principal: CurrentPrincipal, mfa: MfaServiceDep
) -> RecoveryCodesResponse:
    """Switch two-step sign-in on with a code from the app. Returns ten
    recovery codes, shown only this once. 400 ``MFA_CODE_INVALID``; 409
    ``MFA_NOT_SET_UP``, ``MFA_ALREADY_ON``; 429 ``MFA_TOO_MANY_ATTEMPTS``."""
    codes = await mfa.confirm_setup(principal.user_id, principal.session_id, body.code)
    return RecoveryCodesResponse(recovery_codes=codes)


@router.post(
    "/mfa/step-up",
    response_model=StepUpResponse,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("auth:mfa"))],
)
async def mfa_step_up(
    body: MfaCodeRequest, principal: CurrentPrincipal, mfa: MfaServiceDep
) -> StepUpResponse:
    """A fresh code before a money or role action (after 403
    ``STEP_UP_REQUIRED``): they go ahead for ``MFA_STEP_UP_SECONDS`` on
    this session. 400 ``MFA_CODE_INVALID``; 409 ``MFA_NOT_ON``; 429
    ``MFA_TOO_MANY_ATTEMPTS``."""
    until = await mfa.step_up(principal.user_id, principal.session_id, body.code)
    return StepUpResponse(verified_until=until)


@router.post(
    "/mfa/recovery-codes",
    response_model=RecoveryCodesResponse,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("auth:mfa"))],
)
async def new_mfa_recovery_codes(
    body: MfaCodeRequest, principal: CurrentPrincipal, mfa: MfaServiceDep
) -> RecoveryCodesResponse:
    """Ten new recovery codes; the old ones stop working."""
    codes = await mfa.new_recovery_codes(principal.user_id, body.code)
    return RecoveryCodesResponse(recovery_codes=codes)


@router.post(
    "/mfa/disable",
    status_code=status.HTTP_204_NO_CONTENT,
    response_model=None,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("auth:mfa"))],
)
async def disable_mfa(
    body: MfaCodeRequest, principal: CurrentPrincipal, mfa: MfaServiceDep
) -> None:
    """Switch two-step sign-in off, with a current code. 409
    ``MFA_REQUIRED_FOR_ROLE`` while it is enforced for this account's
    role."""
    await mfa.disable(principal, body.code)


@router.post(
    "/refresh",
    response_model=TokenPairResponse,
    dependencies=[Depends(rate_limit("auth:token_refresh"))],
)
async def refresh(body: RefreshRequest, auth: AuthServiceDep) -> TokenPairResponse:
    """Rotate the refresh token and issue a new access/refresh token pair."""
    return await auth.refresh_tokens(body.refresh_token)


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT, response_model=None)
async def logout(principal: CurrentPrincipal, auth: AuthServiceDep) -> None:
    """Log out the current device (revokes the current session only). A
    driver signed in nowhere else goes offline, unless a trip of theirs is
    under way."""
    await auth.logout(principal.session_id)


@router.post("/logout-all", status_code=status.HTTP_204_NO_CONTENT, response_model=None)
async def logout_all(principal: CurrentPrincipal, auth: AuthServiceDep) -> None:
    """Log out every device (revokes all sessions for this account). A driver
    goes offline, unless a trip of theirs is under way."""
    await auth.logout_all(principal.user_id)


@router.post(
    "/password/forgot",
    response_model=CodeSentResponse,
    dependencies=[Depends(rate_limit("auth:password_reset"))],
)
async def forgot_password(body: ForgotPasswordRequest, auth: AuthServiceDep) -> CodeSentResponse:
    """Send a 6-digit password reset code to the account behind
    ``identifier`` (a phone number or email). Always the same answer, whether
    or not such an account exists. Then call ``/password/reset`` with the
    code. ``channel`` says how this server sends codes."""
    await auth.forgot_password(body.identifier)
    return CodeSentResponse(
        message="If an account exists, a reset code has been sent.",
        channel=get_settings().OTP_DELIVERY_CHANNEL,
    )


@router.post(
    "/password/reset",
    response_model=MessageResponse,
    dependencies=[Depends(rate_limit("auth:password_reset"))],
)
async def reset_password(body: ResetPasswordRequest, auth: AuthServiceDep) -> MessageResponse:
    """Set a new password with the code ``/password/forgot`` sent --
    ``{"target", "code", "new_password"}``, where ``target`` is the phone or
    email the code was requested for -- or with an older long ``token``.
    Signs out every session on success."""
    if body.token is not None:
        await auth.reset_password(body.token, body.new_password)
    elif body.target is not None and body.code is not None:
        await auth.reset_password_with_code(body.target, body.code, body.new_password)
    return MessageResponse(message="Password reset successfully. Please log in again.")


@router.get("/sessions", response_model=list[SessionResponse])
async def list_sessions(principal: CurrentPrincipal, auth: AuthServiceDep) -> list[SessionResponse]:
    """List the devices that can still act on this account, most recently
    used first. Sessions that were signed out, or whose refresh token expired
    (unused for ``REFRESH_TOKEN_TTL_SECONDS``, 30 days), are left out.
    ``user_agent`` is the sign-in's ``User-Agent`` header (up to 255
    characters), for naming a session that has no ``device_name``."""
    sessions = await auth.list_sessions(principal.user_id)
    return [
        SessionResponse.model_validate(s).model_copy(
            update={"is_current": s.id == principal.session_id}
        )
        for s in sessions
    ]


@router.delete(
    "/sessions/{session_id}", status_code=status.HTTP_204_NO_CONTENT, response_model=None
)
async def revoke_session(
    session_id: uuid.UUID, principal: CurrentPrincipal, auth: AuthServiceDep
) -> None:
    """Revoke a specific device session (e.g. remote sign-out of a lost phone).
    A driver left signed in nowhere goes offline, unless a trip of theirs is
    under way."""
    await auth.revoke_session_for_user(principal.user_id, session_id)


@router.post(
    "/ws/ticket",
    response_model=WsTicketResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("auth:ws_ticket"))],
)
async def issue_websocket_ticket(
    principal: CurrentPrincipal, redis: RedisClient
) -> WsTicketResponse:
    """A one-time ticket for opening a WebSocket without putting the access
    token in its URL: ``wss://…/api/v1/ws/trips/{id}/track?ticket=<ticket>``.

    It opens one socket and is used up by it (a second socket with the same
    ticket is closed with 1008 "Invalid or expired ticket"), and dies unused
    after ``expires_in`` seconds (60). Ask for a new one for every
    connection, reconnects included. The socket then stays open for as long
    as this session is signed in and allowed to watch the trip.

    The admin dashboard opens its live stream the same way:
    ``GET /admin/stream?ticket=<ticket>``."""
    ttl = get_settings().WS_TICKET_TTL_SECONDS
    ticket = await issue_ticket(redis, principal, ttl_seconds=ttl)
    return WsTicketResponse(
        ticket=ticket, expires_in=ttl, expires_at=datetime.now(UTC) + timedelta(seconds=ttl)
    )

"""Application exception hierarchy and standardized error responses.

Every client-facing error uses the shape::

    {
        "error": {
            "code": "SEAT_NOT_AVAILABLE",
            "message": "The selected seat is no longer available.",
            "details": {},
            "request_id": "..."
        }
    }

Route handlers and services should raise a subclass of :class:`AppError`
rather than returning ad-hoc error payloads or leaking internal exceptions.
Unhandled exceptions are converted to a generic ``INTERNAL_SERVER_ERROR``
response — the original exception is logged with full detail server-side but
never echoed to the client.
"""

from __future__ import annotations

from typing import Any

from fastapi import FastAPI, Request, status
from fastapi.encoders import jsonable_encoder
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException

from app.core.logging import REDACTED, get_logger, is_sensitive_field, redact

logger = get_logger(__name__)


class AppError(Exception):
    """Base class for all application-raised, client-facing errors."""

    code: str = "APP_ERROR"
    status_code: int = status.HTTP_400_BAD_REQUEST
    message: str = "An unexpected error occurred."

    def __init__(
        self,
        message: str | None = None,
        *,
        code: str | None = None,
        status_code: int | None = None,
        details: dict[str, Any] | None = None,
    ) -> None:
        self.message = message or self.message
        self.code = code or self.code
        self.status_code = status_code or self.status_code
        self.details = details or {}
        super().__init__(self.message)


class ValidationAppError(AppError):
    code = "VALIDATION_ERROR"
    status_code = status.HTTP_422_UNPROCESSABLE_CONTENT
    message = "The submitted data is invalid."


class NotFoundError(AppError):
    code = "NOT_FOUND"
    status_code = status.HTTP_404_NOT_FOUND
    message = "The requested resource was not found."


class ConflictError(AppError):
    code = "CONFLICT"
    status_code = status.HTTP_409_CONFLICT
    message = "The request conflicts with the current state of the resource."


class UnauthorizedError(AppError):
    code = "UNAUTHORIZED"
    status_code = status.HTTP_401_UNAUTHORIZED
    message = "Authentication is required."


class ForbiddenError(AppError):
    code = "FORBIDDEN"
    status_code = status.HTTP_403_FORBIDDEN
    message = "You do not have permission to perform this action."


class DriverBlockedError(AppError):
    code = "DRIVER_BLOCKED"
    status_code = status.HTTP_403_FORBIDDEN
    message = "This driver account is blocked, so it can't take trips."


class RateLimitExceededError(AppError):
    code = "RATE_LIMIT_EXCEEDED"
    status_code = status.HTTP_429_TOO_MANY_REQUESTS
    message = "Too many requests. Please try again later."


class AccountLockedError(AppError):
    code = "ACCOUNT_LOCKED"
    status_code = status.HTTP_423_LOCKED
    message = "This account is temporarily locked due to repeated failed attempts."


class AccountSuspendedError(AppError):
    code = "ACCOUNT_SUSPENDED"
    status_code = status.HTTP_403_FORBIDDEN
    message = "This account has been suspended."


class AccountNotVerifiedError(AppError):
    code = "ACCOUNT_NOT_VERIFIED"
    status_code = status.HTTP_403_FORBIDDEN
    message = "Verify your account with the code sent to you first."


class IdempotencyConflictError(AppError):
    code = "IDEMPOTENCY_KEY_REUSED"
    status_code = status.HTTP_409_CONFLICT
    message = "This idempotency key was already used with a different request payload."


class MfaRequiredError(AppError):
    """The password (or sign-in code) was right; now the authenticator code.
    ``details.mfa_token`` goes to ``POST /auth/login/mfa``."""

    code = "MFA_REQUIRED"
    status_code = status.HTTP_403_FORBIDDEN
    message = "Enter the code from your authenticator app."


class MfaCodeInvalidError(AppError):
    code = "MFA_CODE_INVALID"
    status_code = status.HTTP_400_BAD_REQUEST
    message = "That code is not right. Check your authenticator app and try again."


class MfaChallengeExpiredError(AppError):
    """Too late, too many tries, or already used: sign in again."""

    code = "MFA_CHALLENGE_EXPIRED"
    status_code = status.HTTP_401_UNAUTHORIZED
    message = "Sign in again: this sign-in has expired."


class MfaSetupRequiredError(AppError):
    code = "MFA_SETUP_REQUIRED"
    status_code = status.HTTP_403_FORBIDDEN
    message = "Set up two-step sign-in to continue."


class StepUpRequiredError(AppError):
    """A sensitive action, and the last authenticator code is too old."""

    code = "STEP_UP_REQUIRED"
    status_code = status.HTTP_403_FORBIDDEN
    message = "Enter the code from your authenticator app to continue."


class InvalidCredentialsError(AppError):
    code = "INVALID_CREDENTIALS"
    status_code = status.HTTP_401_UNAUTHORIZED
    message = "The provided credentials are incorrect."


class OtpNotFoundError(AppError):
    code = "OTP_NOT_FOUND"
    status_code = status.HTTP_404_NOT_FOUND
    message = "No active OTP challenge was found for this target."


class OtpInvalidError(AppError):
    code = "OTP_INVALID"
    status_code = status.HTTP_400_BAD_REQUEST
    message = "The OTP code is incorrect."


class OtpExpiredError(AppError):
    code = "OTP_EXPIRED"
    status_code = status.HTTP_400_BAD_REQUEST
    message = "The OTP code has expired."


class OtpAttemptsExceededError(AppError):
    code = "OTP_ATTEMPTS_EXCEEDED"
    status_code = status.HTTP_429_TOO_MANY_REQUESTS
    message = "Too many incorrect OTP attempts. Request a new code."


class TokenReuseDetectedError(AppError):
    code = "REFRESH_TOKEN_REUSE_DETECTED"
    status_code = status.HTTP_401_UNAUTHORIZED
    message = "This refresh token has already been used. All sessions have been revoked."


class PasswordResetTokenInvalidError(AppError):
    code = "PASSWORD_RESET_TOKEN_INVALID"
    status_code = status.HTTP_400_BAD_REQUEST
    message = "This password reset link is invalid or has expired."


class FileValidationError(AppError):
    code = "FILE_VALIDATION_ERROR"
    status_code = status.HTTP_422_UNPROCESSABLE_CONTENT
    message = "The uploaded file failed validation."


class InvalidStateTransitionError(AppError):
    code = "INVALID_STATE_TRANSITION"
    status_code = status.HTTP_409_CONFLICT
    message = "This action is not valid for the current status."


class NoPickupNearbyError(AppError):
    """The passenger's location resolved to no stop within walking distance.

    Raised instead of silently picking a far-away stop: the client should
    fall back to letting the passenger search for a pickup point by name."""

    code = "NO_PICKUP_NEARBY"
    status_code = status.HTTP_422_UNPROCESSABLE_CONTENT
    message = "No pickup point is within walking distance of your location."


class FeatureDisabledError(AppError):
    """A feature an admin has switched off (or not yet rolled out to this
    user); see /admin/feature-flags."""

    code = "FEATURE_DISABLED"
    status_code = status.HTTP_403_FORBIDDEN
    message = "This feature is not available right now."


class ShareLinkGoneError(AppError):
    """A live-trip link that has expired, or whose booking was cancelled."""

    code = "SHARE_LINK_GONE"
    status_code = status.HTTP_410_GONE
    message = "This trip is no longer being shared."


class StopNotOnRouteError(AppError):
    code = "STOP_NOT_ON_ROUTE"
    status_code = status.HTTP_422_UNPROCESSABLE_CONTENT
    message = "The selected stop is not on this trip's route."


class SeatNotAvailableError(AppError):
    code = "SEAT_NOT_AVAILABLE"
    status_code = status.HTTP_409_CONFLICT
    message = "The selected seat is no longer available."


class SeatNotInZoneError(AppError):
    code = "SEAT_NOT_IN_ZONE"
    status_code = status.HTTP_409_CONFLICT
    message = "This seat is for a different length of ride. Choose one of the seats offered."


class PaymentError(AppError):
    code = "PAYMENT_ERROR"
    status_code = status.HTTP_402_PAYMENT_REQUIRED
    message = "The payment could not be processed."


class ProviderError(AppError):
    """Raised when an upstream provider (payments, SMS, email, maps) fails."""

    code = "PROVIDER_ERROR"
    status_code = status.HTTP_502_BAD_GATEWAY
    message = "An upstream provider is currently unavailable."


class ExternalServiceUnavailableError(AppError):
    code = "SERVICE_UNAVAILABLE"
    status_code = status.HTTP_503_SERVICE_UNAVAILABLE
    message = "A required service is temporarily unavailable."


class InsufficientWalletBalanceError(AppError):
    code = "INSUFFICIENT_WALLET_BALANCE"
    status_code = status.HTTP_402_PAYMENT_REQUIRED
    message = "The wallet balance is insufficient for this transaction."


class WalletFrozenError(AppError):
    """An admin froze the wallet while looking into possible fraud: no
    money leaves it, by payment or payout, until it is unfrozen."""

    code = "WALLET_FROZEN"
    status_code = status.HTTP_403_FORBIDDEN
    message = "This wallet is frozen. Please contact TroSky support."


class DeviceBlockedError(AppError):
    code = "DEVICE_BLOCKED"
    status_code = status.HTTP_403_FORBIDDEN
    message = "Signing in from this device is not allowed. Please contact TroSky support."


class InvalidWebhookSignatureError(AppError):
    code = "INVALID_WEBHOOK_SIGNATURE"
    status_code = status.HTTP_401_UNAUTHORIZED
    message = "The webhook signature could not be verified."


class InvalidWebhookPayloadError(AppError):
    code = "INVALID_WEBHOOK_PAYLOAD"
    status_code = status.HTTP_400_BAD_REQUEST
    message = "The webhook payload could not be read."


class RefundNotAllowedError(AppError):
    code = "REFUND_NOT_ALLOWED"
    status_code = status.HTTP_409_CONFLICT
    message = "This payment is not eligible for a refund."


class TicketValidationError(AppError):
    code = "TICKET_VALIDATION_FAILED"
    status_code = status.HTTP_400_BAD_REQUEST
    message = "This ticket could not be validated."


class BoardingCodeError(AppError):
    """The driver's boarding code was forged, expired, for another trip, or
    from a driver no longer on it. The passenger scans the code again."""

    code = "BOARDING_CODE_INVALID"
    status_code = status.HTTP_400_BAD_REQUEST
    message = "This boarding code isn't valid. Scan the driver's code again."


class TooFarFromVehicleError(AppError):
    """The passenger's phone is not near the vehicle the code belongs to:
    a code sent on by photo or message doesn't board anyone."""

    code = "TOO_FAR_FROM_VEHICLE"
    status_code = status.HTTP_422_UNPROCESSABLE_CONTENT
    message = "You need to be at the vehicle to board. Scan the code there."


class DriverOfflineError(AppError):
    code = "DRIVER_OFFLINE"
    status_code = status.HTTP_409_CONFLICT
    message = "Go online first."


class PassengersOnBoardError(AppError):
    """A driver can't go offline while a trip of theirs is under way or
    anyone is still aboard."""

    code = "PASSENGERS_ON_BOARD"
    status_code = status.HTTP_409_CONFLICT
    message = "Drop off your passengers and end the trip before going offline."


def _request_id(request: Request) -> str:
    return getattr(request.state, "request_id", "unknown")


def _error_body(
    *, code: str, message: str, details: dict[str, Any], request_id: str
) -> dict[str, Any]:
    return {
        "error": {
            "code": code,
            "message": message,
            "details": details,
            "request_id": request_id,
        }
    }


def register_exception_handlers(app: FastAPI) -> None:
    """Attach standardized exception handlers to the FastAPI application."""

    @app.exception_handler(AppError)
    async def handle_app_error(request: Request, exc: AppError) -> JSONResponse:
        request_id = _request_id(request)
        logger.info(
            "app_error",
            code=exc.code,
            status_code=exc.status_code,
            path=request.url.path,
            request_id=request_id,
        )
        return JSONResponse(
            status_code=exc.status_code,
            content=_error_body(
                code=exc.code, message=exc.message, details=exc.details, request_id=request_id
            ),
        )

    @app.exception_handler(RequestValidationError)
    async def handle_validation_error(
        request: Request, exc: RequestValidationError
    ) -> JSONResponse:
        request_id = _request_id(request)
        # Pydantic puts the originating exception object in each error's
        # "ctx" (e.g. ctx={"error": ValueError(...)} for a field validator
        # that raised). That object is not JSON serializable, and rendering
        # it would fail *inside this handler*, downgrading a clean 422 into
        # a 500. "msg" already carries the same text, so drop "ctx" and run
        # the rest through jsonable_encoder to catch any other exotic input.
        details = {"errors": jsonable_encoder([_without_secrets(error) for error in exc.errors()])}
        logger.info(
            "validation_error", path=request.url.path, request_id=request_id, errors=details
        )
        return JSONResponse(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            content=_error_body(
                code="VALIDATION_ERROR",
                message="The submitted data is invalid.",
                details=details,
                request_id=request_id,
            ),
        )

    @app.exception_handler(StarletteHTTPException)
    async def handle_http_exception(request: Request, exc: StarletteHTTPException) -> JSONResponse:
        request_id = _request_id(request)
        code = {
            status.HTTP_404_NOT_FOUND: "NOT_FOUND",
            status.HTTP_401_UNAUTHORIZED: "UNAUTHORIZED",
            status.HTTP_403_FORBIDDEN: "FORBIDDEN",
            status.HTTP_405_METHOD_NOT_ALLOWED: "METHOD_NOT_ALLOWED",
            status.HTTP_413_CONTENT_TOO_LARGE: "PAYLOAD_TOO_LARGE",
            status.HTTP_429_TOO_MANY_REQUESTS: "RATE_LIMIT_EXCEEDED",
        }.get(exc.status_code, "HTTP_ERROR")
        return JSONResponse(
            status_code=exc.status_code,
            content=_error_body(
                code=code,
                message=str(exc.detail),
                # e.g. PayloadTooLargeError carries max_bytes, so a limit
                # hit mid-stream reports the same details as a declared one.
                details=getattr(exc, "details", None) or {},
                request_id=request_id,
            ),
        )

    @app.exception_handler(Exception)
    async def handle_unexpected_exception(request: Request, exc: Exception) -> JSONResponse:
        request_id = _request_id(request)
        logger.error(
            "unhandled_exception",
            path=request.url.path,
            request_id=request_id,
            exc_info=exc,
            exception_type=type(exc).__name__,
        )
        return JSONResponse(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            content=_error_body(
                code="INTERNAL_SERVER_ERROR",
                message="An unexpected error occurred. Please try again later.",
                details={},
                request_id=request_id,
            ),
        )


def _without_secrets(error: dict[str, Any]) -> dict[str, Any]:
    """One validation error, safe to log and return.

    Pydantic copies the submitted value into ``input``. For a password or a
    one-time code that would put the secret in the logs (and echo it back),
    so its value is masked; a whole-body ``input`` has its sensitive keys
    masked the same way.
    """
    cleaned = {k: v for k, v in error.items() if k != "ctx"}
    if "input" in cleaned:
        location = [part for part in cleaned.get("loc", ()) if isinstance(part, str)]
        if any(is_sensitive_field(part) for part in location):
            cleaned["input"] = REDACTED
        else:
            cleaned["input"] = redact(cleaned["input"])
    return cleaned

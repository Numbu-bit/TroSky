"""Request/response schemas for authentication and session management."""

from __future__ import annotations

import uuid
from datetime import datetime
from enum import StrEnum
from typing import Annotated

from pydantic import EmailStr, Field, field_validator, model_validator

from app.models.identity import DevicePlatform, OtpChannel, OtpPurpose
from app.schemas.common import ApiModel, MessageResponse, RequestModel
from app.utilities.phone import InvalidPhoneNumberError, normalize_phone_number


class RegistrableRole(StrEnum):
    """Roles selectable at public self-registration. Admin accounts are
    never created through this endpoint (see README security notes)."""

    PASSENGER = "passenger"
    DRIVER = "driver"
    FLEET_OWNER = "fleet_owner"


def _validate_phone(value: str) -> str:
    try:
        return normalize_phone_number(value)
    except InvalidPhoneNumberError as exc:
        raise ValueError(str(exc)) from exc


class RegisterRequest(RequestModel):
    phone_number: str = Field(..., examples=["0241234567"])
    email: EmailStr | None = Field(
        default=None,
        description=(
            "Where verification codes are sent. The server can require one on "
            "specific domains; by default a Gmail address (@gmail.com)."
        ),
        examples=["ama.mensah@gmail.com"],
    )
    password: str = Field(
        ...,
        min_length=8,
        max_length=128,
        description=(
            "At least 8 characters, with an uppercase letter, a lowercase letter and a digit."
        ),
    )
    full_name: str = Field(..., min_length=2, max_length=200)
    role: RegistrableRole = RegistrableRole.PASSENGER
    preferred_language: str = Field(default="en", max_length=10)
    latitude: float | None = Field(
        default=None,
        ge=-90,
        le=90,
        description=(
            "Where the person is now, from the phone's GPS. Required to sign up "
            "as a passenger, and it must be where TroSky runs (for now, Ghana)."
        ),
        examples=[5.6037],
    )
    longitude: float | None = Field(default=None, ge=-180, le=180, examples=[-0.187])

    _normalize_phone = field_validator("phone_number")(_validate_phone)

    @model_validator(mode="after")
    def _location_comes_whole(self) -> RegisterRequest:
        if (self.latitude is None) != (self.longitude is None):
            raise ValueError("Send both latitude and longitude, or neither.")
        return self


class RegisterResponse(ApiModel):
    user_id: uuid.UUID
    phone_number: str
    otp_sent_to: str
    message: str = "Registration successful. Verify your phone number with the OTP sent."


def _public_only(purpose: OtpPurpose) -> OtpPurpose:
    """Codes that change an account are asked for and used signed in."""
    if purpose in (OtpPurpose.EMAIL_CHANGE, OtpPurpose.PHONE_CHANGE):
        path = purpose.value.replace("_change", "")
        raise ValueError(f"Use POST /users/me/change-{path} and its /confirm for this purpose.")
    if purpose == OtpPurpose.PAYOUT_NUMBER:
        raise ValueError("Use POST /wallet/payout-number/send-code and /confirm for this purpose.")
    return purpose


class VerifyOtpRequest(RequestModel):
    target: str = Field(..., description="Phone (E.164) or email the OTP was sent to.")
    purpose: OtpPurpose
    code: str = Field(..., min_length=4, max_length=10)

    @field_validator("purpose")
    @classmethod
    def _public_purpose(cls, value: OtpPurpose) -> OtpPurpose:
        return _public_only(value)


class ResendOtpRequest(RequestModel):
    target: str
    purpose: OtpPurpose
    channel: OtpChannel = OtpChannel.SMS

    @field_validator("purpose")
    @classmethod
    def _public_purpose(cls, value: OtpPurpose) -> OtpPurpose:
        return _public_only(value)


class CodeSentResponse(MessageResponse):
    """The answer to a code request. ``channel`` is how this server sends
    codes (``OTP_DELIVERY_CHANNEL``), the same for every target, so it says
    nothing about whether an account exists. With ``email`` the code goes to
    the account's email address even when a phone number was given: the app
    says "check your email", not "we texted you"."""

    channel: OtpChannel


class DeviceContext(RequestModel):
    device_id: str | None = Field(default=None, max_length=255)
    device_name: str | None = Field(default=None, max_length=255)
    platform: DevicePlatform | None = None
    push_token: str | None = Field(default=None, max_length=500)


class LoginRequest(RequestModel):
    identifier: str = Field(..., description="Phone number (E.164 or local) or email.")
    password: str = Field(..., min_length=1, max_length=128)
    device: DeviceContext | None = None


class OtpLoginRequest(RequestModel):
    target: str
    code: str = Field(..., min_length=4, max_length=10)
    device: DeviceContext | None = None


class RefreshRequest(RequestModel):
    refresh_token: str = Field(..., min_length=20)


class TokenPairResponse(ApiModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    expires_in: int
    session_id: uuid.UUID


class WsTicketResponse(ApiModel):
    ticket: str = Field(
        ...,
        description="Opaque, single use: pass as ?ticket= when opening the WebSocket. "
        "Don't store or log it.",
    )
    expires_in: int = Field(..., description="Seconds the ticket can wait before it is used.")
    expires_at: datetime


class ForgotPasswordRequest(RequestModel):
    identifier: str = Field(..., description="Phone number or email to send a reset code to.")


class ResetPasswordRequest(RequestModel):
    """Prove it is you with the 6-digit ``code`` sent by ``/password/forgot``
    (plus the ``target`` you asked it for), or with an older long ``token``."""

    target: str | None = Field(
        default=None,
        description="The phone number or email the code was requested for.",
        examples=["+233241234567"],
    )
    code: str | None = Field(default=None, min_length=4, max_length=10, examples=["482913"])
    token: str | None = Field(
        default=None, min_length=20, description="Older reset links' long token."
    )
    new_password: str = Field(..., min_length=8, max_length=128)

    @model_validator(mode="after")
    def _one_proof(self) -> ResetPasswordRequest:
        with_code = self.target is not None or self.code is not None
        if self.token is not None and with_code:
            raise ValueError("Send either target and code, or token -- not both.")
        if self.token is None and (self.target is None or self.code is None):
            raise ValueError("Send target and code (or the older token).")
        return self


class SessionResponse(ApiModel):
    id: uuid.UUID
    device_name: str | None
    ip_address: str | None
    user_agent: str | None
    created_at: datetime
    last_seen_at: datetime
    is_current: bool = False


# --- Two-step sign-in -------------------------------------------------------
MfaCode = Annotated[
    str,
    Field(
        min_length=6,
        max_length=20,
        description="The 6 digits from the authenticator app, or a recovery code (XXXX-XXXX).",
    ),
]


class MfaLoginRequest(RequestModel):
    mfa_token: str = Field(
        ..., min_length=20, max_length=200, description="details.mfa_token from MFA_REQUIRED."
    )
    code: MfaCode
    device: DeviceContext | None = None


class MfaCodeRequest(RequestModel):
    code: MfaCode


class MfaStatusResponse(ApiModel):
    enabled: bool
    enabled_at: datetime | None
    setup_pending: bool = Field(description="Set-up started but not confirmed with a code.")
    recovery_codes_left: int
    required: bool = Field(description="This account's role must use it once it is enforced.")
    enforced: bool = Field(description="Whether the server enforces it now (MFA_ENFORCED).")
    verified_until: datetime | None = Field(
        description="Until when money and role actions go ahead without a new code."
    )


class MfaSetupResponse(ApiModel):
    secret: str = Field(description="For typing into the app by hand. Show it once.")
    otpauth_uri: str = Field(description="Show as a QR code for the authenticator app to scan.")


class RecoveryCodesResponse(ApiModel):
    recovery_codes: list[str] = Field(
        description="Ten single-use codes. Shown only now: ask the person to keep them safe."
    )


class StepUpResponse(ApiModel):
    verified_until: datetime

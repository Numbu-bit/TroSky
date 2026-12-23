"""Proving a mobile money number before payouts go to it.

A stolen password must not be enough to send a driver's earnings somewhere
else. (Someone holding the unlocked phone, signed in, can still add their own
number: only the administrator's approval of the payout is left then.)

A payout number counts as the person's when it is their account's own number,
proven when they signed up, or when they entered a code texted to it; the
number is then saved among their payment methods.
"""

from __future__ import annotations

import uuid
from datetime import UTC, datetime

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings, get_settings
from app.core.exceptions import NotFoundError, OtpNotFoundError, ValidationAppError
from app.core.logging import get_logger
from app.models.identity import OtpChannel, OtpPurpose
from app.models.notifications import NotificationTopic
from app.models.payments import PaymentMethod
from app.providers.payments.base import PaymentChannel
from app.repositories.payment_method_repository import PaymentMethodRepository
from app.repositories.user_repository import UserRepository
from app.services.notification_service import NotificationService
from app.services.otp_service import OtpService
from app.services.payment_method_service import SAVABLE_CHANNELS, PaymentMethodService
from app.utilities.phone import (
    InvalidPhoneNumberError,
    mask_phone_number,
    normalize_phone_number,
)

logger = get_logger(__name__)


def _payout_number(channel: PaymentChannel, typed: str) -> str:
    if channel not in SAVABLE_CHANNELS:
        raise ValidationAppError(
            "Payouts go to mobile money numbers only.", details={"field": "channel"}
        )
    try:
        number = normalize_phone_number(typed)
    except InvalidPhoneNumberError as exc:
        raise ValidationAppError(
            "Enter a valid mobile money number.", details={"field": "phone_number"}
        ) from exc
    # Mobile money here is Ghana's, and each code is a text TroSky pays for.
    if not number.startswith("+233"):
        raise ValidationAppError(
            "Enter a Ghana mobile money number (+233).", details={"field": "phone_number"}
        )
    return number


class PayoutNumberService:
    def __init__(
        self, session: AsyncSession, otp: OtpService, settings: Settings | None = None
    ) -> None:
        self._session = session
        self._settings = settings or get_settings()
        self._otp = otp
        self._users = UserRepository(session)
        self._methods = PaymentMethodRepository(session)
        self._saved = PaymentMethodService(session, self._settings)

    @staticmethod
    async def is_confirmed(session: AsyncSession, user_id: uuid.UUID, number: str) -> bool:
        """Whether payouts may go to ``number`` (E.164)."""
        user = await UserRepository(session).get_by_id(user_id)
        if user is not None and user.phone_number == number and user.phone_verified_at is not None:
            return True
        return await PaymentMethodRepository(session).is_confirmed(user_id, number)

    async def send_code(self, user_id: uuid.UUID, *, channel: PaymentChannel, typed: str) -> str:
        """Text a code to the number; returns the number, masked."""
        number = _payout_number(channel, typed)
        if await self._methods.find(user_id, channel, number) is None:
            await self._saved.refuse_if_full(user_id)
        await self._otp.request_otp(
            target=number,
            channel=OtpChannel.SMS,
            purpose=OtpPurpose.PAYOUT_NUMBER,
            user_id=user_id,
        )
        logger.info("payout_number_code_sent", user_id=str(user_id))
        return mask_phone_number(number)

    async def confirm(
        self, user_id: uuid.UUID, *, channel: PaymentChannel, typed: str, code: str
    ) -> PaymentMethod:
        """Check the code and save the number as confirmed. The person is
        told on every channel, in case it wasn't them."""
        number = _payout_number(channel, typed)
        challenge = await self._otp.verify_otp(
            target=number, purpose=OtpPurpose.PAYOUT_NUMBER, code=code
        )
        if challenge.user_id != user_id or challenge.channel != OtpChannel.SMS:
            # Someone else's request for the same number, or a code that
            # never went to it: as if no code.
            raise OtpNotFoundError()
        if await self._users.get_by_id(user_id) is None:
            raise NotFoundError("User not found.")
        method = await self._methods.find(user_id, channel, number)
        if method is None:
            method = await self._saved.add_method(
                user_id, channel=channel, phone_number=number, label=None, make_default=False
            )
        method.verified_at = datetime.now(UTC)
        await self._session.flush()
        await NotificationService(self._session, self._settings).notify(
            user_id,
            topic=NotificationTopic.ACCOUNT,
            title="New payout number",
            body=(
                f"Your TroSky wallet can now pay out to {mask_phone_number(number)}. "
                "If this wasn't you, change your password and contact support now."
            ),
            data={"type": "payout_number_confirmed"},
        )
        logger.info("payout_number_confirmed", user_id=str(user_id))
        return method

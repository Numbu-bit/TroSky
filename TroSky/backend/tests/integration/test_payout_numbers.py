"""Payouts go only to a number its owner confirmed with a code."""

from __future__ import annotations

import re
from datetime import UTC, datetime
from decimal import Decimal

import pytest
from pydantic import SecretStr
from sqlalchemy import update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import SmsProviderName, get_settings
from app.core.exceptions import (
    ConflictError,
    OtpInvalidError,
    OtpNotFoundError,
    ValidationAppError,
)
from app.core.redis import get_redis_client
from app.models.identity import OtpChallenge, OtpChannel
from app.models.payments import WalletReferenceType, WithdrawalStatus
from app.providers.email.sandbox import SandboxEmailProvider
from app.providers.payments.base import PaymentChannel
from app.providers.sms.sandbox import SandboxSmsProvider
from app.services.otp_service import OtpService
from app.services.payment_method_service import PaymentMethodService
from app.services.payout_number_service import PayoutNumberService
from app.services.wallet_service import WalletService
from app.services.withdrawal_service import WithdrawalService
from tests.phones import international_phone

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]

MTN = PaymentChannel.MTN_MOMO


@pytest.fixture(autouse=True)
def _confirmation_on(monkeypatch: pytest.MonkeyPatch, require_redis: None):
    monkeypatch.setattr(get_settings(), "PAYOUT_NUMBER_MUST_BE_CONFIRMED", True)


def _numbers(session: AsyncSession) -> PayoutNumberService:
    otp = OtpService(session, get_redis_client(), SandboxSmsProvider(), SandboxEmailProvider())
    return PayoutNumberService(session, otp)


async def _driver(session: AsyncSession, make_user):
    user = await make_user()
    await WalletService(session).credit(
        user.id,
        amount=Decimal("100.00"),
        reference_type=WalletReferenceType.TRIP_EARNING,
        reference_id=None,
        description="Trip earning",
    )
    return user


async def _withdraw(session: AsyncSession, user_id, number: str):
    return await WithdrawalService(session).request_withdrawal(
        user_id, amount=Decimal("20.00"), channel=MTN, destination_phone_number=number
    )


def _code(number: str) -> str:
    message = SandboxSmsProvider.get_last_message(number)
    assert message is not None
    found = re.search(r"\b(\d{6})\b", message)
    assert found is not None
    return found[1]


async def test_a_new_number_needs_its_code_first(db_session: AsyncSession, make_user) -> None:
    user, number = await _driver(db_session, make_user), international_phone()

    with pytest.raises(ConflictError) as refused:
        await _withdraw(db_session, user.id, number)
    assert refused.value.code == "PAYOUT_NUMBER_NOT_CONFIRMED"

    numbers = _numbers(db_session)
    masked = await numbers.send_code(user.id, channel=MTN, typed=number)
    assert masked.endswith(number[-4:])
    assert number not in masked
    with pytest.raises(OtpInvalidError):
        await numbers.confirm(user.id, channel=MTN, typed=number, code="000000x")
    method = await numbers.confirm(user.id, channel=MTN, typed=number, code=_code(number))
    assert method.verified_at is not None

    withdrawal = await _withdraw(db_session, user.id, number)
    assert withdrawal.destination_phone_number == number


async def test_saving_a_number_is_not_confirming_it(db_session: AsyncSession, make_user) -> None:
    user, number = await _driver(db_session, make_user), international_phone()
    saved = await PaymentMethodService(db_session).add_method(
        user.id, channel=MTN, phone_number=number, label="Mine", make_default=True
    )
    with pytest.raises(ConflictError):
        await _withdraw(db_session, user.id, number)

    numbers = _numbers(db_session)
    await numbers.send_code(user.id, channel=MTN, typed=number)
    method = await numbers.confirm(user.id, channel=MTN, typed=number, code=_code(number))
    assert method.id == saved.id  # not saved twice


async def test_the_accounts_own_number_only_once_proven(
    db_session: AsyncSession, make_user
) -> None:
    user = await _driver(db_session, make_user)
    with pytest.raises(ConflictError):
        await _withdraw(db_session, user.id, user.phone_number)
    user.phone_verified_at = datetime.now(UTC)
    await db_session.flush()
    await _withdraw(db_session, user.id, user.phone_number)


async def test_someone_elses_code_confirms_nothing(db_session: AsyncSession, make_user) -> None:
    owner, thief = await _driver(db_session, make_user), await _driver(db_session, make_user)
    number = international_phone()
    numbers = _numbers(db_session)
    await numbers.send_code(owner.id, channel=MTN, typed=number)
    with pytest.raises(OtpNotFoundError):
        await numbers.confirm(thief.id, channel=MTN, typed=number, code=_code(number))
    with pytest.raises(ConflictError):
        await _withdraw(db_session, thief.id, number)


async def test_a_code_that_never_went_to_the_number_confirms_nothing(
    db_session: AsyncSession, make_user
) -> None:
    user, number = await _driver(db_session, make_user), international_phone()
    numbers = _numbers(db_session)
    await numbers.send_code(user.id, channel=MTN, typed=number)
    await db_session.execute(
        update(OtpChallenge).where(OtpChallenge.user_id == user.id).values(channel=OtpChannel.EMAIL)
    )
    with pytest.raises(OtpNotFoundError):
        await numbers.confirm(user.id, channel=MTN, typed=number, code=_code(number))


async def test_a_request_from_before_the_check_is_not_paid_out(
    db_session: AsyncSession, make_user, monkeypatch: pytest.MonkeyPatch
) -> None:
    user, admin = await _driver(db_session, make_user), await make_user()
    number = international_phone()
    monkeypatch.setattr(get_settings(), "PAYOUT_NUMBER_MUST_BE_CONFIRMED", False)
    withdrawal = await _withdraw(db_session, user.id, number)
    monkeypatch.setattr(get_settings(), "PAYOUT_NUMBER_MUST_BE_CONFIRMED", True)

    service = WithdrawalService(db_session)
    with pytest.raises(ConflictError) as refused:
        await service.approve(withdrawal.id, reviewer_id=admin.id, notes=None)
    assert refused.value.code == "PAYOUT_NUMBER_NOT_CONFIRMED"
    assert await WalletService(db_session).get_balance(user.id) == Decimal("100.00")

    numbers = _numbers(db_session)
    await numbers.send_code(user.id, channel=MTN, typed=number)
    await numbers.confirm(user.id, channel=MTN, typed=number, code=_code(number))
    paid = await service.approve(withdrawal.id, reviewer_id=admin.id, notes=None)
    assert paid.status == WithdrawalStatus.APPROVED


@pytest.mark.parametrize(
    ("channel", "typed"), [(PaymentChannel.CARD, "0241234567"), (MTN, "+447911123456")]
)
async def test_no_code_to_a_card_or_abroad(
    db_session: AsyncSession, make_user, channel: PaymentChannel, typed: str
) -> None:
    user = await make_user()
    with pytest.raises(ValidationAppError):
        await _numbers(db_session).send_code(user.id, channel=channel, typed=typed)


def test_it_turns_on_with_real_texts() -> None:
    settings = get_settings().model_copy(update={"PAYOUT_NUMBER_MUST_BE_CONFIRMED": None})
    assert not settings.payout_numbers_need_a_code
    live = settings.model_copy(
        update={"SMS_PROVIDER": SmsProviderName.HUBTEL, "SMS_API_KEY": SecretStr("k")}
    )
    assert live.payout_numbers_need_a_code

"""How often a code may be asked for, and tried."""

from __future__ import annotations

import asyncio

import pytest
from sqlalchemy import delete, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.database import get_session_factory
from app.core.exceptions import (
    AppError,
    OtpAttemptsExceededError,
    OtpInvalidError,
    OtpNotFoundError,
    RateLimitExceededError,
)
from app.core.redis import get_redis_client
from app.core.security import hash_otp_code
from app.models.identity import OtpChallenge, OtpChannel, OtpPurpose
from app.providers.email.sandbox import SandboxEmailProvider
from app.providers.sms.sandbox import SandboxSmsProvider
from app.services.otp_service import OtpService
from tests.phones import international_phone

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]

LOGIN = OtpPurpose.LOGIN


def _service(session: AsyncSession) -> OtpService:
    return OtpService(session, get_redis_client(), SandboxSmsProvider(), SandboxEmailProvider())


async def _ask(session: AsyncSession, target: str, purpose: OtpPurpose = LOGIN) -> None:
    """Ask for a code once the wait between two codes is over."""
    await get_redis_client().delete(f"otp:cooldown:{purpose.value}:{target}")
    await _service(session).request_otp(target=target, channel=OtpChannel.SMS, purpose=purpose)


async def test_a_number_gets_a_limited_number_of_codes_a_day(
    db_session: AsyncSession, require_redis: None
) -> None:
    target = international_phone()
    for _ in range(get_settings().OTP_MAX_PER_DAY):
        await _ask(db_session, target)

    with pytest.raises(RateLimitExceededError) as refused:
        await _ask(db_session, target)
    assert 0 < refused.value.details["cooldown_seconds"] <= 24 * 60 * 60

    # Asked again at once: the same answer, not the minute between two codes,
    # which the apps read as a code just sent.
    with pytest.raises(RateLimitExceededError) as again:
        await _service(db_session).request_otp(target=target, channel=OtpChannel.SMS, purpose=LOGIN)
    assert again.value.details["cooldown_seconds"] > get_settings().OTP_RESEND_COOLDOWN_SECONDS

    # Another purpose and another number are not affected.
    await _ask(db_session, target, OtpPurpose.PASSWORD_RESET)
    await _ask(db_session, international_phone())


async def _try_at_once(target: str, codes: list[str]) -> list[AppError | None]:
    async def once(code: str) -> AppError | None:
        async with get_session_factory()() as session:
            try:
                await _service(session).verify_otp(target=target, purpose=LOGIN, code=code)
            except AppError as error:
                await session.commit()  # as the request does: the try is kept
                return error
            await session.commit()
            return None

    return await asyncio.gather(*(once(code) for code in codes))


async def _sent(target: str, code: str) -> None:
    async with get_session_factory()() as session:
        await _ask(session, target)
        challenge = (
            await session.execute(select(OtpChallenge).where(OtpChallenge.target == target))
        ).scalar_one()
        challenge.code_hash = hash_otp_code(code)
        await session.commit()


async def _forget(target: str) -> None:
    async with get_session_factory()() as session:
        await session.execute(delete(OtpChallenge).where(OtpChallenge.target == target))
        await session.commit()


async def test_wrong_codes_sent_at_once_each_count(require_redis: None) -> None:
    target = international_phone()
    await _sent(target, "123456")
    try:
        answers = await _try_at_once(target, ["000000"] * 8)
        tries = get_settings().OTP_MAX_ATTEMPTS
        assert sum(isinstance(a, OtpInvalidError) for a in answers) == tries
        assert sum(isinstance(a, OtpAttemptsExceededError) for a in answers) == 8 - tries
        # Even the right code is too late now.
        assert isinstance((await _try_at_once(target, ["123456"]))[0], OtpAttemptsExceededError)
    finally:
        await _forget(target)


async def test_a_code_sent_twice_at_once_works_once(require_redis: None) -> None:
    target = international_phone()
    await _sent(target, "123456")
    try:
        answers = await _try_at_once(target, ["123456"] * 4)
        assert answers.count(None) == 1
        assert sum(isinstance(a, OtpNotFoundError) for a in answers) == 3
    finally:
        await _forget(target)

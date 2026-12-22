"""An account nobody ever proved is theirs neither keeps the owner of the
number out nor is handed to them with someone else's password on it."""

from __future__ import annotations

from datetime import UTC, datetime, timedelta

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.identity import OtpChallenge, OtpChannel, OtpPurpose, User
from app.repositories.user_repository import UserRepository
from app.repositories.wallet_repository import WalletRepository
from app.services.unverified_accounts import release_unverified_holder

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


async def _unproven(session: AsyncSession, make_user, **fields: object) -> User:
    user = await make_user(**fields)
    user.phone_verified_at = user.email_verified_at = None
    await session.flush()
    return user


async def _open_code(session: AsyncSession, user: User, *, minutes: int) -> None:
    session.add(
        OtpChallenge(
            user_id=user.id,
            target=user.phone_number,
            channel=OtpChannel.SMS,
            purpose=OtpPurpose.REGISTRATION,
            code_hash="x",
            expires_at=datetime.now(UTC) + timedelta(minutes=minutes),
        )
    )
    await session.flush()


async def test_an_unproven_account_gives_its_number_up(db_session: AsyncSession, make_user) -> None:
    user = await _unproven(db_session, make_user)
    await _open_code(db_session, user, minutes=-1)
    phone = user.phone_number

    assert await release_unverified_holder(db_session, phone_number=phone)

    assert user.deleted_at is not None
    assert await UserRepository(db_session).contacts_taken(phone, None) == (False, False)


async def test_a_proven_account_keeps_it(db_session: AsyncSession, make_user) -> None:
    user = await make_user()
    user.phone_verified_at = None
    user.email_verified_at = datetime.now(UTC)
    await db_session.flush()
    assert not await release_unverified_holder(db_session, phone_number=user.phone_number)
    assert user.deleted_at is None


async def test_someone_signing_up_right_now_is_not_replaced(
    db_session: AsyncSession, make_user
) -> None:
    """Their code must not come to verify the other person's sign-up."""
    user = await _unproven(db_session, make_user)
    await _open_code(db_session, user, minutes=3)
    assert not await release_unverified_holder(db_session, phone_number=user.phone_number)


async def test_an_account_with_money_is_kept(db_session: AsyncSession, make_user) -> None:
    user = await _unproven(db_session, make_user)
    wallet = await WalletRepository(db_session).get_or_create_for_update(user.id)
    wallet.balance_minor_units = 500
    await db_session.flush()
    assert not await release_unverified_holder(db_session, phone_number=user.phone_number)


async def test_neither_number_nor_email_frees_nothing(db_session: AsyncSession) -> None:
    assert not await release_unverified_holder(db_session)

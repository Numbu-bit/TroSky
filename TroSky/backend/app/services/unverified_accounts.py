"""Accounts whose owner never entered a code: whoever typed the phone number
or email has not shown that it is theirs.

Such an account must not keep the real owner out
(``release_unverified_holder``: signing up with the same number or email
replaces it), nor hand them an account someone else holds the password to
(``forget_unproven_details``: when the owner first proves the number by
signing in with a code, nothing chosen before that is kept).
"""

from __future__ import annotations

from datetime import UTC, datetime

from sqlalchemy import exists, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.logging import get_logger
from app.models.bookings import Booking
from app.models.drivers import Driver
from app.models.identity import OtpChallenge, OtpChannel, User
from app.models.vehicles import FleetOwner
from app.repositories.otp_repository import OtpRepository
from app.repositories.profile_repository import DeviceRepository
from app.repositories.session_repository import SessionRepository
from app.repositories.user_repository import UserRepository
from app.repositories.wallet_repository import WalletRepository
from app.services.account_closure import AccountClosure
from app.services.mfa_service import requires_mfa
from app.services.session_limits import is_team

logger = get_logger(__name__)

NO_PASSWORD = "!"  # noqa: S105 -- matches no password


async def release_unverified_holder(
    session: AsyncSession, *, phone_number: str | None = None, email: str | None = None
) -> bool:
    """Free ``phone_number`` and ``email`` from accounts that never proved
    them, by closing those accounts. True if at least one was closed; an
    account that must be kept still holds them, so check again afterwards.

    Kept: an account with a code still good (someone is signing up right
    now, and that code must not come to verify another person's sign-up),
    and one with a booking, money, a driver or fleet record, or a team role.
    """
    users = UserRepository(session)
    released = False
    for user in await users.unverified_holders(phone_number, email):
        if await _in_use(session, users, user):
            continue
        await SessionRepository(session).revoke_all_sessions_for_user(
            user.id, reason="unverified_account_replaced"
        )
        await DeviceRepository(session).deactivate_all_for_user(user.id)
        await AccountClosure(session).forget_saved_details(user)
        await users.soft_delete(user)
        logger.info("unverified_account_released", user_id=str(user.id))
        released = True
    return released


async def _in_use(session: AsyncSession, users: UserRepository, user: User) -> bool:
    kept = await session.scalar(
        select(
            exists().where(
                OtpChallenge.user_id == user.id,
                OtpChallenge.consumed_at.is_(None),
                OtpChallenge.expires_at > datetime.now(UTC),
            )
            | exists().where(Booking.passenger_id == user.id)
            | exists().where(Driver.user_id == user.id)
            | exists().where(FleetOwner.user_id == user.id)
        )
    )
    if kept or is_team(await users.get_roles_for_user(user.id)):
        return True
    wallets = WalletRepository(session)
    wallet = await wallets.get_by_user_id(user.id)
    return wallet is not None and (
        wallet.balance_minor_units != 0 or await wallets.pending_withdrawals_total(user.id) > 0
    )


async def forget_unproven_details(session: AsyncSession, user: User, channel: OtpChannel) -> None:
    """The owner of ``user``'s phone or email just proved it for the first
    time, by a code sent over ``channel``. The password, the sessions, the
    codes still unused (one may be in another person's inbox) and what was
    saved may be someone else's, who signed up with it first: drop them,
    and an email address the proof says nothing about.

    Two-step sign-in goes as well, or it would lock the owner out, except on
    the accounts that must use it: once it is set up there, a texted code
    alone never opens them."""
    user.password_hash = NO_PASSWORD
    if channel == OtpChannel.SMS:
        user.email = None
        user.email_verified_at = None
    await OtpRepository(session).consume_all_for_user(user.id)
    await SessionRepository(session).revoke_all_sessions_for_user(
        user.id, reason="first_proof_of_contact"
    )
    await DeviceRepository(session).deactivate_all_for_user(user.id)
    roles = await UserRepository(session).get_roles_for_user(user.id)
    await AccountClosure(session).forget_saved_details(user, keep_two_step=requires_mfa(roles))
    await session.flush()
    logger.info("unproven_details_forgotten", user_id=str(user.id), channel=channel.value)

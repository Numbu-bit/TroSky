"""What deleting any account needs (``DELETE /users/me``), besides a driver's
own checks (driver_account_closure.py).

Refused while the person would lose something:

* 409 ``ACCOUNT_HAS_BOOKINGS``: a booking whose trip isn't over, or a refund
  on its way (``details.booking_references``).
* 409 ``ACCOUNT_HAS_BALANCE``: money in the wallet, or a withdrawal not paid
  out yet.

Then what no record needs goes at once: emergency contacts, saved mobile
money numbers, favourite journeys and places, waiting list places, route
requests and two-step sign-in (the authenticator app's secret and the recovery
codes). The profile photo and, when
``ACCOUNT_ERASE_AFTER_DAYS`` is set, the name, number and email follow in
the hourly job (app/workers/tasks/accounts.py).
"""

from __future__ import annotations

import uuid

from sqlalchemy import delete, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import from_minor_units
from app.core.exceptions import ConflictError
from app.models.drivers import Driver
from app.models.identity import User
from app.models.mfa import MfaChallenge, MfaRecoveryCode, UserTotp
from app.repositories.booking_repository import BookingRepository
from app.repositories.demand_repository import RouteRequestRepository, WaitingListRepository
from app.repositories.payment_method_repository import PaymentMethodRepository
from app.repositories.profile_repository import (
    EmergencyContactRepository,
    FavouritePlaceRepository,
    FavouriteRouteRepository,
)
from app.repositories.user_repository import ERASED_PHONE_PREFIX
from app.repositories.wallet_repository import WalletRepository

ERASED_NAME = "Deleted account"


class AccountClosure:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session
        self._wallets = WalletRepository(session)

    async def refuse_if_bookings_are_open(self, user_id: uuid.UUID) -> None:
        bookings = await BookingRepository(self._session).open_for_passenger(user_id)
        if not bookings:
            return
        raise ConflictError(
            "You have a booking that isn't finished, or a refund on its way. Take the trip or "
            "cancel the booking, and wait for any refund, before you delete your account.",
            code="ACCOUNT_HAS_BOOKINGS",
            details={"booking_references": [b.booking_reference for b in bookings]},
        )

    async def refuse_if_money_is_waiting(self, user_id: uuid.UUID) -> None:
        wallet = await self._wallets.get_by_user_id(user_id)
        balance = from_minor_units(wallet.balance_minor_units if wallet is not None else 0)
        pending = await self._wallets.pending_withdrawals_total(user_id)
        if balance < 0:
            raise ConflictError(
                f"You owe TroSky GHS {-balance:.2f} from cash trips. Top up your wallet to pay it "
                "before you delete your account.",
                code="ACCOUNT_OWES_MONEY",
                details={"balance": f"{balance:.2f}"},
            )
        if balance <= 0 and pending <= 0:
            return
        raise ConflictError(
            f"Your wallet still has GHS {balance:.2f}. Spend it on a trip, or contact the TroSky "
            "team to get it back, before you delete your account."
            if balance > 0
            else f"Your withdrawal of GHS {pending:.2f} has not been paid out yet. "
            "You can delete your account once it has.",
            code="ACCOUNT_HAS_BALANCE",
            details={"balance": f"{balance:.2f}", "pending_withdrawals": f"{pending:.2f}"},
        )

    async def forget_saved_details(self, user: User, *, keep_two_step: bool = False) -> None:
        """Delete what the person saved and no trip or payment record needs.
        ``keep_two_step`` leaves their authenticator app switched on."""
        await EmergencyContactRepository(self._session).delete_all_for_user(user.id)
        await PaymentMethodRepository(self._session).delete_all_for_user(user.id)
        await FavouriteRouteRepository(self._session).delete_all_for_user(user.id)
        await FavouritePlaceRepository(self._session).delete_all_for_user(user.id)
        await WaitingListRepository(self._session).delete_all_for_user(user.id)
        await RouteRequestRepository(self._session).delete_all_for_user(user.id)
        if not keep_two_step:
            for model in (UserTotp, MfaRecoveryCode, MfaChallenge):
                await self._session.execute(delete(model).where(model.user_id == user.id))
        if user.profile is not None:
            user.profile.avatar_url = None

    async def erase_identity(self, user: User) -> None:
        """Take the person out of a deleted account's row. The row stays, for
        the trips and payments that point at it."""
        user.phone_number = f"{ERASED_PHONE_PREFIX}{user.id.hex[-12:]}"
        user.email = None
        user.password_hash = "!"  # noqa: S105 -- matches no password
        if user.profile is not None:
            user.profile.full_name = ERASED_NAME
            user.profile.date_of_birth = None
            user.profile.gender = None
            user.profile.avatar_url = None
        await self._session.execute(
            update(Driver).where(Driver.user_id == user.id).values(phone_number=None)
        )
        await self._session.flush()

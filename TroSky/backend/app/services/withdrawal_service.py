"""Wallet withdrawals: a driver/fleet-owner cashing out to mobile money.

The wallet is debited at *approval*, not at request time (see
``app.models.payments.WithdrawalRequest`` for the reasoning) — so a
request that's later rejected never touched the balance at all, and one
that's approved-but-fails is reversed by crediting the same amount back
rather than leaving the requester's funds in limbo.
"""

from __future__ import annotations

import hashlib
import uuid
from datetime import UTC, datetime
from decimal import Decimal

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings, get_settings
from app.core.exceptions import (
    ConflictError,
    ForbiddenError,
    IdempotencyConflictError,
    InvalidStateTransitionError,
    NotFoundError,
    ValidationAppError,
    WalletFrozenError,
)
from app.core.logging import get_logger
from app.models.payments import WalletReferenceType, WithdrawalRequest, WithdrawalStatus
from app.providers.payments.base import PaymentChannel
from app.repositories.payment_repository import PaymentRepository
from app.repositories.wallet_repository import WalletRepository
from app.services.payout_number_service import PayoutNumberService
from app.services.wallet_service import WalletService
from app.utilities.phone import InvalidPhoneNumberError, mask_phone_number, normalize_phone_number

logger = get_logger(__name__)

_WITHDRAWABLE_CHANNELS = frozenset(
    {PaymentChannel.MTN_MOMO, PaymentChannel.TELECEL_CASH, PaymentChannel.AIRTELTIGO_MONEY}
)


def _refuse_own(withdrawal: WithdrawalRequest, reviewer_id: uuid.UUID) -> None:
    """No admin approves, rejects, completes or fails their own payout."""
    if withdrawal.user_id == reviewer_id:
        raise ForbiddenError(
            "You can't act on your own withdrawal. Another admin has to.",
            code="OWN_WITHDRAWAL",
        )


class WithdrawalService:
    def __init__(self, session: AsyncSession, settings: Settings | None = None) -> None:
        self._session = session
        self._settings = settings or get_settings()
        self._withdrawals = PaymentRepository(session)
        self._wallets = WalletService(session)

    async def request_withdrawal(
        self,
        user_id: uuid.UUID,
        *,
        amount: Decimal,
        channel: PaymentChannel,
        destination_phone_number: str,
        idempotency_key: uuid.UUID | None = None,
    ) -> WithdrawalRequest:
        """Ask for a payout. Sent again with the same ``idempotency_key``
        (the answer was lost), it returns the first request instead of
        filing a second one.

        Requests still waiting for approval count against the balance, so
        together they never ask for more than the wallet holds. They don't
        hold the money: it can still pay for a ride until approval.
        """
        if channel not in _WITHDRAWABLE_CHANNELS:
            raise ConflictError(
                "Withdrawals must go to a mobile money channel.",
                code="INVALID_WITHDRAWAL_CHANNEL",
            )
        try:
            number = normalize_phone_number(destination_phone_number)
        except InvalidPhoneNumberError as exc:
            raise ValidationAppError(
                "Enter a valid mobile money number.",
                details={"field": "destination_phone_number"},
            ) from exc
        # One request at a time per wallet, so two sent together see each other.
        await WalletRepository(self._session).get_or_create_for_update(user_id)
        request_hash = hashlib.sha256(f"{channel.value}:{amount:.2f}:{number}".encode()).hexdigest()
        if idempotency_key is not None:
            existing = await self._withdrawals.get_withdrawal_by_idempotency_key(
                user_id, idempotency_key
            )
            if existing is not None:
                if existing.idempotency_request_hash != request_hash:
                    raise IdempotencyConflictError()
                return existing
        await self._refuse_if_frozen(user_id)
        if amount < self._settings.MIN_WITHDRAWAL_AMOUNT_GHS:
            raise ConflictError(
                f"Minimum withdrawal amount is GHS {self._settings.MIN_WITHDRAWAL_AMOUNT_GHS}.",
                code="WITHDRAWAL_BELOW_MINIMUM",
            )
        balance = await self._wallets.get_balance(user_id)
        if amount > balance:
            raise ConflictError(
                "Requested amount exceeds the current wallet balance.",
                code="WITHDRAWAL_EXCEEDS_BALANCE",
                details={"balance": str(balance), "requested": str(amount)},
            )
        waiting = await WalletRepository(self._session).withdrawals_awaiting_approval_total(user_id)
        if amount > balance - waiting:
            raise ConflictError(
                f"You already asked to withdraw GHS {waiting:.2f}, which is waiting for approval. "
                f"You can ask for up to GHS {max(balance - waiting, Decimal(0)):.2f} more.",
                code="WITHDRAWAL_EXCEEDS_BALANCE",
                details={
                    "balance": str(balance),
                    "requested": str(amount),
                    "awaiting_approval": f"{waiting:.2f}",
                },
            )
        # Last, so that nobody is asked for a code only to be refused.
        await self._refuse_unconfirmed(
            user_id, number, "Confirm this number with the code we send to it, then ask again."
        )

        withdrawal = await self._withdrawals.create_withdrawal_request(
            user_id=user_id,
            amount=amount,
            channel=channel,
            destination_phone_number=number,
            idempotency_key=idempotency_key,
            idempotency_request_hash=request_hash,
        )
        logger.info("withdrawal_requested", withdrawal_id=str(withdrawal.id), amount=str(amount))
        return withdrawal

    async def _refuse_unconfirmed(self, user_id: uuid.UUID, number: str, message: str) -> None:
        if self._settings.payout_numbers_need_a_code and not await PayoutNumberService.is_confirmed(
            self._session, user_id, number
        ):
            raise ConflictError(
                message,
                code="PAYOUT_NUMBER_NOT_CONFIRMED",
                details={"masked_number": mask_phone_number(number)},
            )

    async def _refuse_if_frozen(self, user_id: uuid.UUID) -> None:
        """No payout from a wallet frozen while fraud is looked into."""
        wallet = await WalletRepository(self._session).get_by_user_id(user_id)
        if wallet is not None and wallet.frozen_at is not None:
            raise WalletFrozenError()

    async def get_withdrawal(
        self,
        withdrawal_id: uuid.UUID,
        *,
        requesting_user_id: uuid.UUID,
        is_privileged: bool = False,
    ) -> WithdrawalRequest:
        withdrawal = await self._withdrawals.get_withdrawal_request_by_id(withdrawal_id)
        if withdrawal is None:
            raise NotFoundError("Withdrawal request not found.")
        if not is_privileged and withdrawal.user_id != requesting_user_id:
            raise NotFoundError("Withdrawal request not found.")
        return withdrawal

    async def list_own_withdrawals(
        self, user_id: uuid.UUID, *, limit: int, offset: int
    ) -> tuple[list[WithdrawalRequest], int]:
        return await self._withdrawals.list_withdrawal_requests_for_user(
            user_id, limit=limit, offset=offset
        )

    async def list_all_withdrawals(
        self, *, status: WithdrawalStatus | None, limit: int, offset: int
    ) -> tuple[list[WithdrawalRequest], int]:
        return await self._withdrawals.list_all_withdrawal_requests(
            status=status, limit=limit, offset=offset
        )

    async def approve(
        self,
        withdrawal_id: uuid.UUID,
        *,
        reviewer_id: uuid.UUID,
        notes: str | None,
        second_admin: bool = False,
    ) -> WithdrawalRequest:
        """``second_admin``: a second admin approved it too, as a payout of
        SECOND_APPROVAL_FROM_AMOUNT or more needs
        (``app.services.second_approval_service``)."""
        withdrawal = await self._withdrawals.get_withdrawal_request_for_update(withdrawal_id)
        if withdrawal is None:
            raise NotFoundError("Withdrawal request not found.")
        _refuse_own(withdrawal, reviewer_id)
        if withdrawal.amount >= self._settings.SECOND_APPROVAL_FROM_AMOUNT and not second_admin:
            raise ConflictError(
                "A payout this large needs a second admin's approval.",
                code="SECOND_APPROVAL_REQUIRED",
            )
        if withdrawal.status != WithdrawalStatus.PENDING:
            raise InvalidStateTransitionError(
                f"Cannot approve a withdrawal request in status '{withdrawal.status.value}'."
            )
        # Asked for before numbers had to be confirmed, or no longer theirs.
        await self._refuse_unconfirmed(
            withdrawal.user_id,
            withdrawal.destination_phone_number,
            "This number was never confirmed by its owner. Reject the request: they can confirm "
            "the number in the app and ask again.",
        )

        await self._wallets.debit(
            withdrawal.user_id,
            amount=withdrawal.amount,
            reference_type=WalletReferenceType.WITHDRAWAL,
            reference_id=withdrawal.id,
            description=f"Withdrawal to {withdrawal.destination_phone_number}",
            idempotency_key=str(withdrawal.id),
        )
        withdrawal.status = WithdrawalStatus.APPROVED
        withdrawal.reviewed_by = reviewer_id
        withdrawal.reviewed_at = datetime.now(UTC)
        withdrawal.decision_notes = notes
        await self._session.flush()
        logger.info("withdrawal_approved", withdrawal_id=str(withdrawal_id))
        return withdrawal

    async def reject(
        self, withdrawal_id: uuid.UUID, *, reviewer_id: uuid.UUID, notes: str | None
    ) -> WithdrawalRequest:
        withdrawal = await self._withdrawals.get_withdrawal_request_for_update(withdrawal_id)
        if withdrawal is None:
            raise NotFoundError("Withdrawal request not found.")
        _refuse_own(withdrawal, reviewer_id)
        if withdrawal.status != WithdrawalStatus.PENDING:
            raise InvalidStateTransitionError(
                f"Cannot reject a withdrawal request in status '{withdrawal.status.value}'."
            )
        withdrawal.status = WithdrawalStatus.REJECTED
        withdrawal.reviewed_by = reviewer_id
        withdrawal.reviewed_at = datetime.now(UTC)
        withdrawal.decision_notes = notes
        await self._session.flush()
        logger.info("withdrawal_rejected", withdrawal_id=str(withdrawal_id))
        return withdrawal

    async def complete(
        self, withdrawal_id: uuid.UUID, *, reviewer_id: uuid.UUID, provider_reference: str | None
    ) -> WithdrawalRequest:
        """Marks the payout as actually sent — an explicit admin
        confirmation, not an automated disbursement (see the model
        docstring)."""
        withdrawal = await self._withdrawals.get_withdrawal_request_for_update(withdrawal_id)
        if withdrawal is None:
            raise NotFoundError("Withdrawal request not found.")
        _refuse_own(withdrawal, reviewer_id)
        if withdrawal.status == WithdrawalStatus.COMPLETED:
            return withdrawal  # idempotent
        if withdrawal.status != WithdrawalStatus.APPROVED:
            raise InvalidStateTransitionError(
                f"Cannot complete a withdrawal request in status '{withdrawal.status.value}'."
            )
        await self._refuse_if_frozen(withdrawal.user_id)
        withdrawal.status = WithdrawalStatus.COMPLETED
        withdrawal.provider_reference = provider_reference
        await self._session.flush()
        logger.info("withdrawal_completed", withdrawal_id=str(withdrawal_id))
        return withdrawal

    async def mark_failed(
        self, withdrawal_id: uuid.UUID, *, reviewer_id: uuid.UUID, reason: str
    ) -> WithdrawalRequest:
        """The payout could not be completed after approval — reverses the
        debit by crediting the same amount back."""
        withdrawal = await self._withdrawals.get_withdrawal_request_for_update(withdrawal_id)
        if withdrawal is None:
            raise NotFoundError("Withdrawal request not found.")
        _refuse_own(withdrawal, reviewer_id)
        if withdrawal.status != WithdrawalStatus.APPROVED:
            raise InvalidStateTransitionError(
                f"Cannot fail a withdrawal request in status '{withdrawal.status.value}'."
            )
        await self._wallets.credit(
            withdrawal.user_id,
            amount=withdrawal.amount,
            reference_type=WalletReferenceType.WITHDRAWAL,
            reference_id=withdrawal.id,
            description=f"Withdrawal reversal: {reason}",
            idempotency_key=f"{withdrawal.id}-reversal",
        )
        withdrawal.status = WithdrawalStatus.FAILED
        withdrawal.failure_reason = reason
        await self._session.flush()
        logger.info("withdrawal_failed", withdrawal_id=str(withdrawal_id), reason=reason)
        return withdrawal

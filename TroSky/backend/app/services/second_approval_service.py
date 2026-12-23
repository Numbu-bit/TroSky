"""Money actions one admin can't do alone.

A wallet adjustment or a payout of ``SECOND_APPROVAL_FROM_AMOUNT`` (GH₵1,000)
or more, and any change to the platform fees or the drivers' share, isn't
done when an admin asks for it. It waits as a ``SecondApproval`` until a
*different* admin approves it, and is carried out then; either of them can
stop it first (the one who asked cancels, another rejects).

A payout's first approval is ``POST /admin/withdrawals/{id}/approve``; a
second admin sends the same request, or approves it from the list. Wallet
adjustments and settings are approved from the list.
"""

from __future__ import annotations

import uuid
from collections.abc import Mapping, Sequence
from datetime import UTC, datetime
from decimal import Decimal
from typing import Any, Literal

from sqlalchemy import ColumnElement, func, select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.admin_events import announce
from app.core.config import Settings, get_settings
from app.core.exceptions import (
    ConflictError,
    ForbiddenError,
    InsufficientWalletBalanceError,
    InvalidStateTransitionError,
    NotFoundError,
)
from app.core.permissions import Permission
from app.models.admin import SecondApproval, SecondApprovalKind, SecondApprovalStatus
from app.models.payments import WalletReferenceType, WithdrawalRequest, WithdrawalStatus
from app.repositories.payment_repository import PaymentRepository
from app.services.system_settings_service import SystemSettingsService
from app.services.wallet_service import WalletService
from app.services.withdrawal_service import WithdrawalService

# Settings that decide who gets how much of a fare, or how much TroSky lends.
MONEY_SETTINGS = frozenset(
    {
        "platform_fee_flat_per_seat",
        "platform_fee_percent",
        "driver_earnings_share_percent",
        "digital_discount_percent",
        "cash_driver_debt_limit",
    }
)
# Who may see and decide each kind.
KIND_PERMISSIONS: dict[SecondApprovalKind, Permission] = {
    SecondApprovalKind.WALLET_ADJUSTMENT: Permission.WALLET_ADJUST,
    SecondApprovalKind.WITHDRAWAL: Permission.WITHDRAWALS_REVIEW,
    SecondApprovalKind.MONEY_SETTINGS: Permission.SYSTEM_SETTINGS_MANAGE,
}


def _second_admin_required() -> ForbiddenError:
    return ForbiddenError(
        "You asked for this, so a different admin has to approve it.",
        code="SECOND_ADMIN_REQUIRED",
    )


def _own(kind: SecondApprovalKind) -> ForbiddenError:
    """Nobody approves money moving in or out of their own wallet."""
    if kind == SecondApprovalKind.WITHDRAWAL:
        return ForbiddenError(
            "You can't act on your own withdrawal. Another admin has to.", code="OWN_WITHDRAWAL"
        )
    return ForbiddenError(
        "You can't adjust your own wallet. Another admin has to.", code="OWN_WALLET"
    )


def adjustment_description(reason: str, reference: str | None) -> str:
    """What the wallet's owner sees on the transaction."""
    text = f"Adjustment by TroSky: {reason}"
    return (f"{text} (ref {reference})" if reference else text)[:255]


class SecondApprovalService:
    def __init__(self, session: AsyncSession, settings: Settings | None = None) -> None:
        self._session = session
        self._settings = settings or get_settings()

    def needs_second(self, amount: Decimal) -> bool:
        return amount >= self._settings.SECOND_APPROVAL_FROM_AMOUNT

    # ------------------------------------------------------------ asking
    async def ask_wallet_adjustment(
        self,
        user_id: uuid.UUID,
        *,
        direction: Literal["credit", "debit"],
        amount: Decimal,
        reason: str,
        reference: str | None,
        by: uuid.UUID,
        idempotency_key: str | None,
    ) -> SecondApproval:
        if user_id == by:
            raise _own(SecondApprovalKind.WALLET_ADJUSTMENT)
        if direction == "debit":
            balance = await WalletService(self._session).get_balance(user_id)
            if balance < amount:
                raise InsufficientWalletBalanceError(
                    details={"available": str(balance), "requested": str(amount)}
                )
        return await self._ask(
            SecondApproval(
                kind=SecondApprovalKind.WALLET_ADJUSTMENT,
                subject_user_id=user_id,
                amount=amount,
                payload={
                    "direction": direction,
                    "amount": str(amount),
                    "reason": reason,
                    "reference": reference,
                },
                reason=reason,
                requested_by=by,
                idempotency_key=idempotency_key,
            )
        )

    async def ask_settings_change(
        self, changes: Mapping[str, Any], *, reason: str | None, by: uuid.UUID
    ) -> SecondApproval:
        """Checked now, so a mistake shows at once; checked again when it is
        approved, against the settings then."""
        await SystemSettingsService(self._session).check_settings(dict(changes))
        return await self._ask(
            SecondApproval(
                kind=SecondApprovalKind.MONEY_SETTINGS,
                payload={"changes": {k: _json(v) for k, v in changes.items()}},
                reason=reason,
                requested_by=by,
            )
        )

    async def approve_withdrawal(
        self, withdrawal_id: uuid.UUID, *, by: uuid.UUID, notes: str | None
    ) -> WithdrawalRequest | SecondApproval:
        """Approve a payout, or, from SECOND_APPROVAL_FROM_AMOUNT, give it its
        first approval (the ``SecondApproval`` returned) or its second."""
        withdrawal = await PaymentRepository(self._session).get_withdrawal_request_for_update(
            withdrawal_id
        )
        if withdrawal is None:
            raise NotFoundError("Withdrawal request not found.")
        if not self.needs_second(withdrawal.amount):
            return await WithdrawalService(self._session, self._settings).approve(
                withdrawal_id, reviewer_id=by, notes=notes
            )
        if withdrawal.user_id == by:
            raise _own(SecondApprovalKind.WITHDRAWAL)
        waiting = await self._waiting_for(withdrawal_id)
        if waiting is not None:
            if waiting.requested_by == by:
                raise _second_admin_required()
            return await self.decide(waiting.id, by=by, approve=True, note=notes)
        if withdrawal.status != WithdrawalStatus.PENDING:
            raise InvalidStateTransitionError(
                f"Cannot approve a withdrawal request in status '{withdrawal.status.value}'."
            )
        return await self._ask(
            SecondApproval(
                kind=SecondApprovalKind.WITHDRAWAL,
                subject_user_id=withdrawal.user_id,
                withdrawal_id=withdrawal.id,
                amount=withdrawal.amount,
                payload={"notes": notes},
                reason=notes,
                requested_by=by,
            )
        )

    async def reject_withdrawal(
        self, withdrawal_id: uuid.UUID, *, by: uuid.UUID, notes: str | None
    ) -> WithdrawalRequest:
        """Reject a payout; a second approval it was waiting for is cancelled."""
        withdrawal = await WithdrawalService(self._session, self._settings).reject(
            withdrawal_id, reviewer_id=by, notes=notes
        )
        await self._session.execute(
            update(SecondApproval)
            .where(
                SecondApproval.withdrawal_id == withdrawal_id,
                SecondApproval.status == SecondApprovalStatus.PENDING,
            )
            .values(
                status=SecondApprovalStatus.CANCELLED,
                decided_by=by,
                decided_at=datetime.now(UTC),
                decision_note="The payout was rejected.",
            )
        )
        return withdrawal

    # ---------------------------------------------------------- deciding
    async def decide(
        self, approval_id: uuid.UUID, *, by: uuid.UUID, approve: bool, note: str | None
    ) -> WithdrawalRequest | SecondApproval:
        """Approve (a different admin; it is carried out now) or stop it (the
        one who asked cancels it, another admin rejects it). A payout
        approved returns the payout; everything else the request."""
        approval = await self._for_update(approval_id)
        if approval.status != SecondApprovalStatus.PENDING:
            raise ConflictError(
                f"This request was already {approval.status.value}.",
                code="SECOND_APPROVAL_DECIDED",
            )
        if not approve:
            approval.status = (
                SecondApprovalStatus.CANCELLED
                if approval.requested_by == by
                else SecondApprovalStatus.REJECTED
            )
            return await self._decided(approval, by=by, note=note)
        if approval.requested_by == by:
            raise _second_admin_required()
        if approval.subject_user_id == by:
            raise _own(approval.kind)
        done = await self._carry_out(approval, by=by, note=note)
        approval.status = SecondApprovalStatus.APPROVED
        await self._decided(approval, by=by, note=note)
        return done if isinstance(done, WithdrawalRequest) else approval

    async def _carry_out(
        self, approval: SecondApproval, *, by: uuid.UUID, note: str | None
    ) -> WithdrawalRequest | None:
        payload = approval.payload
        if approval.kind == SecondApprovalKind.WALLET_ADJUSTMENT:
            assert approval.subject_user_id is not None
            assert approval.amount is not None
            wallets = WalletService(self._session)
            adjust = wallets.credit if payload["direction"] == "credit" else wallets.debit
            transaction = await adjust(
                approval.subject_user_id,
                amount=approval.amount,
                reference_type=WalletReferenceType.ADMIN_ADJUSTMENT,
                reference_id=approval.requested_by,
                description=adjustment_description(payload["reason"], payload.get("reference")),
                idempotency_key=f"second-approval-{approval.id}",
            )
            approval.result = {"transaction_id": str(transaction.id)}
            return None
        if approval.kind == SecondApprovalKind.WITHDRAWAL:
            assert approval.withdrawal_id is not None
            withdrawal = await WithdrawalService(self._session, self._settings).approve(
                approval.withdrawal_id,
                reviewer_id=by,
                notes=note or payload.get("notes"),
                second_admin=True,
            )
            approval.result = {"withdrawal_id": str(withdrawal.id)}
            return withdrawal
        await SystemSettingsService(self._session).update_settings(dict(payload["changes"]), by=by)
        approval.result = {"changes": payload["changes"]}
        return None

    # ------------------------------------------------------------ reading
    async def get(self, approval_id: uuid.UUID) -> SecondApproval:
        approval = await self._session.get(SecondApproval, approval_id)
        if approval is None:
            raise NotFoundError("Request not found.")
        return approval

    async def list(
        self,
        *,
        kinds: Sequence[SecondApprovalKind],
        status: SecondApprovalStatus | None,
        limit: int,
        offset: int,
    ) -> tuple[list[SecondApproval], int]:
        conditions: list[ColumnElement[bool]] = [SecondApproval.kind.in_(kinds)]
        if status is not None:
            conditions.append(SecondApproval.status == status)
        total = await self._session.scalar(select(func.count(SecondApproval.id)).where(*conditions))
        rows = await self._session.scalars(
            select(SecondApproval)
            .where(*conditions)
            .order_by(SecondApproval.created_at.desc(), SecondApproval.id)
            .limit(limit)
            .offset(offset)
        )
        return list(rows), int(total or 0)

    # ------------------------------------------------------------ helpers
    async def _ask(self, approval: SecondApproval) -> SecondApproval:
        """Save a new request, or return the one a resend (same requester and
        Idempotency-Key, or the same payout) already made."""
        if approval.idempotency_key is not None:
            existing = await self._by_key(approval)
            if existing is not None:
                return existing
        try:
            async with self._session.begin_nested():
                self._session.add(approval)
                await self._session.flush()
        except IntegrityError:
            existing = (
                await self._by_key(approval)
                if approval.idempotency_key is not None
                else await self._waiting_for(approval.withdrawal_id)
            )
            if existing is None:
                raise
            return existing
        announce(
            self._session,
            "second_approval.requested",
            id=approval.id,
            kind=approval.kind.value,
            amount=approval.amount,
            requested_by=approval.requested_by,
        )
        return approval

    async def _by_key(self, approval: SecondApproval) -> SecondApproval | None:
        result: SecondApproval | None = await self._session.scalar(
            select(SecondApproval).where(
                SecondApproval.requested_by == approval.requested_by,
                SecondApproval.idempotency_key == approval.idempotency_key,
            )
        )
        return result

    async def _waiting_for(self, withdrawal_id: uuid.UUID | None) -> SecondApproval | None:
        if withdrawal_id is None:
            return None
        result: SecondApproval | None = await self._session.scalar(
            select(SecondApproval).where(
                SecondApproval.withdrawal_id == withdrawal_id,
                SecondApproval.status == SecondApprovalStatus.PENDING,
            )
        )
        return result

    async def _for_update(self, approval_id: uuid.UUID) -> SecondApproval:
        approval: SecondApproval | None = await self._session.scalar(
            select(SecondApproval).where(SecondApproval.id == approval_id).with_for_update()
        )
        if approval is None:
            raise NotFoundError("Request not found.")
        return approval

    async def _decided(
        self, approval: SecondApproval, *, by: uuid.UUID, note: str | None
    ) -> SecondApproval:
        approval.decided_by, approval.decided_at = by, datetime.now(UTC)
        approval.decision_note = note
        await self._session.flush()
        announce(
            self._session,
            "second_approval.decided",
            id=approval.id,
            kind=approval.kind.value,
            status=approval.status.value,
            decided_by=by,
        )
        return approval


def _json(value: Any) -> Any:
    """Settings values as JSON: money as strings, so nothing is rounded."""
    return str(value) if isinstance(value, Decimal) else value

"""Request/response schemas for wallet withdrawals."""

from __future__ import annotations

import uuid
from datetime import datetime
from decimal import Decimal

from pydantic import Field

from app.models.payments import HeldEarningStatus, WithdrawalStatus
from app.providers.payments.base import PaymentChannel
from app.schemas.common import ApiModel, RequestModel


class RequestWithdrawalRequest(RequestModel):
    amount: Decimal = Field(..., gt=0, max_digits=12, decimal_places=2)
    channel: PaymentChannel
    destination_phone_number: str = Field(..., min_length=1, max_length=20)


class PayoutNumberRequest(RequestModel):
    channel: PaymentChannel
    phone_number: str = Field(..., min_length=1, max_length=20, examples=["0241234567"])


class ConfirmPayoutNumberRequest(PayoutNumberRequest):
    code: str = Field(..., min_length=4, max_length=10, examples=["482913"])


class PayoutNumberCodeResponse(ApiModel):
    masked_number: str = Field(..., examples=["+23324•••4567"])
    expires_in_seconds: int


class WithdrawalResponse(ApiModel):
    id: uuid.UUID
    user_id: uuid.UUID
    amount: Decimal
    channel: PaymentChannel
    destination_phone_number: str
    status: WithdrawalStatus
    reviewed_by: uuid.UUID | None
    reviewed_at: datetime | None
    decision_notes: str | None
    provider_reference: str | None
    failure_reason: str | None
    created_at: datetime


class WithdrawalDecisionRequest(RequestModel):
    notes: str | None = Field(default=None, max_length=1000)


class CompleteWithdrawalRequest(RequestModel):
    provider_reference: str | None = Field(default=None, max_length=100)


class FailWithdrawalRequest(RequestModel):
    reason: str = Field(..., min_length=1, max_length=500)


class HeldEarningResponse(ApiModel):
    """Driver pay waiting for the team, as no ticket was scanned or another
    driver has the cash."""

    id: uuid.UUID
    booking_id: uuid.UUID
    trip_id: uuid.UUID
    amount: Decimal
    passengers_not_scanned: int
    cash_with_other_driver: bool = Field(
        ..., description="Held because the driver before them took the passengers' cash."
    )
    status: HeldEarningStatus
    decided_at: datetime | None
    created_at: datetime


class AdminHeldEarningResponse(HeldEarningResponse):
    driver_user_id: uuid.UUID
    decided_by: uuid.UUID | None
    decision_note: str | None

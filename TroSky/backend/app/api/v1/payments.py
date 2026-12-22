"""Payment, wallet, and inbound-webhook endpoints.

``POST /payments/webhooks/{channel}`` is deliberately unauthenticated (no
``Authorization`` header — the caller is a payment provider, not one of our
users) and reads the raw request body directly rather than binding to a
Pydantic model, because signature verification must run against the exact
bytes the provider signed before any of it is trusted or parsed as JSON.
"""

from __future__ import annotations

import uuid

from fastapi import APIRouter, Depends, Request, status

from app.api.auth_dependencies import get_current_principal
from app.api.dependencies import (
    CurrentPrincipal,
    OptionalIdempotencyKey,
    Pagination,
    PaymentServiceDep,
    WalletServiceDep,
    WithdrawalServiceDep,
)
from app.api.payment_dependencies import (
    HeldEarningsServiceDep,
    PaymentMethodServiceDep,
    PayoutNumberServiceDep,
)
from app.api.v1.views import payment_method_response, payment_source
from app.core import alerts
from app.core.config import from_minor_units, get_settings
from app.core.exceptions import AppError
from app.core.permissions import Permission
from app.core.ratelimit import rate_limit
from app.models.payments import HeldEarningStatus, Payment, WalletReferenceType
from app.providers.payments.base import PaymentChannel
from app.schemas.common import MessageResponse, PaginatedResponse
from app.schemas.payment import (
    PaymentMethodResponse,
    PaymentResponse,
    WalletResponse,
    WalletTopupRequest,
    WalletTransactionResponse,
)
from app.schemas.withdrawal import (
    ConfirmPayoutNumberRequest,
    HeldEarningResponse,
    PayoutNumberCodeResponse,
    PayoutNumberRequest,
    RequestWithdrawalRequest,
    WithdrawalResponse,
)

router = APIRouter()


def _payment_response(payment: Payment) -> PaymentResponse:
    return PaymentResponse.model_validate(payment)


@router.post("/payments/webhooks/{channel}", response_model=MessageResponse)
# The same for PUT, left out of the API description (one operation there).
@router.put("/payments/webhooks/{channel}", response_model=MessageResponse, include_in_schema=False)
async def receive_payment_webhook(
    channel: PaymentChannel, request: Request, service: PaymentServiceDep
) -> MessageResponse:
    """A payment provider reports an outcome. POST or PUT: MTN MoMo has
    been seen to call back with either. An MTN callback is not believed
    itself: the payment it names is checked with MTN."""
    raw_body = await request.body()
    try:
        matched = await service.process_webhook(channel, dict(request.headers), raw_body)
    except AppError as error:
        # A bad signature or a body that isn't a callback is the sender's
        # problem, and anyone can send one: no alert. A provider that is down
        # while the payment is checked (502/503) is ours.
        if error.status_code >= 500:
            alerts.report_payment_callback(ok=False, channel=channel.value)
        raise
    except Exception:
        alerts.report_payment_callback(ok=False, channel=channel.value)
        raise
    # Only a callback for one of our payments says callbacks work again. The
    # request's commit comes after this (SQL errors surface above, as the
    # repository flushes); if the commit itself fails, the reconciliation
    # sweep asks the provider about the payment again.
    if matched:
        alerts.report_payment_callback(ok=True, channel=channel.value)
    return MessageResponse(message="Received.")


@router.get("/payments", response_model=PaginatedResponse[PaymentResponse])
async def list_my_payments(
    principal: CurrentPrincipal, service: PaymentServiceDep, pagination: Pagination
) -> PaginatedResponse[PaymentResponse]:
    payments, total = await service.list_own_payments(
        principal.user_id, limit=pagination.limit, offset=pagination.offset
    )
    return PaginatedResponse(
        items=[_payment_response(p) for p in payments],
        total=total,
        limit=pagination.limit,
        offset=pagination.offset,
    )


@router.get("/payments/{payment_id}", response_model=PaymentResponse)
async def get_payment(
    payment_id: uuid.UUID, principal: CurrentPrincipal, service: PaymentServiceDep
) -> PaymentResponse:
    is_privileged = principal.has_permission(Permission.PAYMENTS_REVIEW)
    payment = await service.get_payment(
        payment_id, requesting_user_id=principal.user_id, is_privileged=is_privileged
    )
    return _payment_response(payment)


@router.post("/payments/{payment_id}/sync", response_model=PaymentResponse)
async def sync_payment(
    payment_id: uuid.UUID, principal: CurrentPrincipal, service: PaymentServiceDep
) -> PaymentResponse:
    """Manually re-polls the provider for a payment stuck pending — the
    passenger-facing fallback for a delayed webhook (ownership-checked via
    ``get_payment`` first; the sync call itself trusts the id after that)."""
    await service.get_payment(payment_id, requesting_user_id=principal.user_id)
    payment = await service.sync_payment_status(payment_id)
    return _payment_response(payment)


@router.post(
    "/wallet/topups",
    response_model=PaymentResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("payments:initiate"))],
)
async def create_wallet_topup(
    body: WalletTopupRequest,
    principal: CurrentPrincipal,
    service: PaymentServiceDep,
    methods: PaymentMethodServiceDep,
    idempotency_key: OptionalIdempotencyKey,
) -> PaymentResponse:
    channel, payer_phone = await payment_source(body, principal.user_id, methods)
    payment = await service.initiate_wallet_topup(
        principal.user_id,
        amount=body.amount,
        channel=channel,
        payer_phone=payer_phone,
        idempotency_key=idempotency_key,
    )
    return _payment_response(payment)


@router.get("/wallet", response_model=WalletResponse)
async def get_wallet(principal: CurrentPrincipal, service: WalletServiceDep) -> WalletResponse:
    balance = await service.get_balance(principal.user_id)
    return WalletResponse(balance=balance)


@router.get("/wallet/transactions", response_model=PaginatedResponse[WalletTransactionResponse])
async def list_wallet_transactions(
    principal: CurrentPrincipal,
    service: WalletServiceDep,
    pagination: Pagination,
    reference_type: WalletReferenceType | None = None,
) -> PaginatedResponse[WalletTransactionResponse]:
    """Newest first. ``reference_type`` narrows to one kind of entry --
    ``trip_earning`` lists a driver's earnings."""
    transactions, total = await service.list_transactions(
        principal.user_id,
        reference_type=reference_type,
        limit=pagination.limit,
        offset=pagination.offset,
    )
    items = [
        WalletTransactionResponse(
            id=t.id,
            entry_type=t.entry_type,
            amount=from_minor_units(t.amount_minor_units),
            balance_after=from_minor_units(t.balance_after_minor_units),
            reference_type=t.reference_type,
            reference_id=t.reference_id,
            description=t.description,
            created_at=t.created_at,
        )
        for t in transactions
    ]
    return PaginatedResponse(
        items=items, total=total, limit=pagination.limit, offset=pagination.offset
    )


@router.post(
    "/wallet/payout-number/send-code",
    response_model=PayoutNumberCodeResponse,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("wallet:payout_code"))],
)
async def send_payout_number_code(
    body: PayoutNumberRequest, principal: CurrentPrincipal, numbers: PayoutNumberServiceDep
) -> PayoutNumberCodeResponse:
    """Text a code to a Ghana mobile money number, to prove it is the
    caller's before payouts go to it. Call again to resend: 429 within the
    cooldown, or after 10 codes to one number in a day. 409
    ``PAYMENT_METHODS_LIMIT_REACHED`` when no more numbers can be saved."""
    masked = await numbers.send_code(
        principal.user_id, channel=body.channel, typed=body.phone_number
    )
    return PayoutNumberCodeResponse(
        masked_number=masked, expires_in_seconds=get_settings().OTP_EXPIRATION_SECONDS
    )


@router.post(
    "/wallet/payout-number/confirm",
    response_model=PaymentMethodResponse,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("wallet:payout_confirm"))],
)
async def confirm_payout_number(
    body: ConfirmPayoutNumberRequest, principal: CurrentPrincipal, numbers: PayoutNumberServiceDep
) -> PaymentMethodResponse:
    """Confirm the number with the code. It is saved among the caller's
    payment methods with ``is_confirmed`` true. Wrong, expired or used-up
    codes answer as ``POST /auth/verify-otp`` does."""
    method = await numbers.confirm(
        principal.user_id, channel=body.channel, typed=body.phone_number, code=body.code
    )
    return payment_method_response(method)


@router.post(
    "/wallet/withdrawals",
    response_model=WithdrawalResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("wallet:withdraw"))],
)
async def request_withdrawal(
    body: RequestWithdrawalRequest,
    principal: CurrentPrincipal,
    service: WithdrawalServiceDep,
    idempotency_key: OptionalIdempotencyKey,
) -> WithdrawalResponse:
    """Requests a payout of the caller's own wallet balance to a mobile
    money number. The wallet is not debited yet — only once an admin
    approves the request (``POST /admin/withdrawals/{id}/approve``).

    Send an ``Idempotency-Key``: a resend after a lost answer then returns
    the first request, never a second payout (409 with the same key and
    another amount, network or number). Requests waiting for approval count
    against the balance: 409 ``WITHDRAWAL_EXCEEDS_BALANCE``, with
    ``details.awaiting_approval``, when they'd ask for more than it holds.

    409 ``PAYOUT_NUMBER_NOT_CONFIRMED`` when the number is neither the
    account's own proven one nor confirmed with a code: send one with
    ``POST /wallet/payout-number/send-code``, confirm it, then send this
    request again."""
    withdrawal = await service.request_withdrawal(
        principal.user_id,
        amount=body.amount,
        channel=body.channel,
        destination_phone_number=body.destination_phone_number,
        idempotency_key=idempotency_key,
    )
    return WithdrawalResponse.model_validate(withdrawal)


@router.get("/wallet/held-earnings", response_model=PaginatedResponse[HeldEarningResponse])
async def list_my_held_earnings(
    principal: CurrentPrincipal,
    earnings: HeldEarningsServiceDep,
    pagination: Pagination,
    earning_status: HeldEarningStatus | None = None,
) -> PaginatedResponse[HeldEarningResponse]:
    """The calling driver's pay for passengers whose ticket was not scanned,
    newest first: ``held`` until the team releases it to the wallet or
    refuses it."""
    items, total = await earnings.list_all(
        status=earning_status,
        driver_user_id=principal.user_id,
        limit=pagination.limit,
        offset=pagination.offset,
    )
    return PaginatedResponse(
        items=[HeldEarningResponse.model_validate(item) for item in items],
        total=total,
        limit=pagination.limit,
        offset=pagination.offset,
    )


@router.get("/wallet/withdrawals", response_model=PaginatedResponse[WithdrawalResponse])
async def list_my_withdrawals(
    principal: CurrentPrincipal, service: WithdrawalServiceDep, pagination: Pagination
) -> PaginatedResponse[WithdrawalResponse]:
    withdrawals, total = await service.list_own_withdrawals(
        principal.user_id, limit=pagination.limit, offset=pagination.offset
    )
    return PaginatedResponse(
        items=[WithdrawalResponse.model_validate(w) for w in withdrawals],
        total=total,
        limit=pagination.limit,
        offset=pagination.offset,
    )


@router.get("/wallet/withdrawals/{withdrawal_id}", response_model=WithdrawalResponse)
async def get_my_withdrawal(
    withdrawal_id: uuid.UUID, principal: CurrentPrincipal, service: WithdrawalServiceDep
) -> WithdrawalResponse:
    is_privileged = principal.has_permission(Permission.WITHDRAWALS_REVIEW)
    withdrawal = await service.get_withdrawal(
        withdrawal_id, requesting_user_id=principal.user_id, is_privileged=is_privileged
    )
    return WithdrawalResponse.model_validate(withdrawal)

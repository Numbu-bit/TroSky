"""Money: payments, the in-app wallet, refunds and driver withdrawals."""

from __future__ import annotations

from typing import Annotated

from fastapi import Depends

from app.api.common_dependencies import DbSession, EmailProviderDep, RedisClient, SmsProviderDep
from app.services.cash_service import CashService
from app.services.held_earnings_service import HeldEarningsService
from app.services.otp_service import OtpService
from app.services.payment_method_service import PaymentMethodService
from app.services.payment_service import PaymentService
from app.services.payout_number_service import PayoutNumberService
from app.services.receipt_service import ReceiptService
from app.services.refund_service import RefundService
from app.services.system_settings_service import effective_settings
from app.services.wallet_service import WalletService
from app.services.withdrawal_service import WithdrawalService


async def get_payment_service(db: DbSession) -> PaymentService:
    return PaymentService(db, await effective_settings(db))


def get_payment_method_service(db: DbSession) -> PaymentMethodService:
    return PaymentMethodService(db)


def get_held_earnings_service(db: DbSession) -> HeldEarningsService:
    return HeldEarningsService(db)


def get_payout_number_service(
    db: DbSession, redis: RedisClient, sms: SmsProviderDep, email: EmailProviderDep
) -> PayoutNumberService:
    return PayoutNumberService(db, OtpService(db, redis, sms, email))


def get_wallet_service(db: DbSession) -> WalletService:
    return WalletService(db)


async def get_cash_service(db: DbSession) -> CashService:
    return CashService(db, await effective_settings(db))


async def get_refund_service(db: DbSession) -> RefundService:
    return RefundService(db, await effective_settings(db))


def get_withdrawal_service(db: DbSession) -> WithdrawalService:
    return WithdrawalService(db)


def get_receipt_service(db: DbSession) -> ReceiptService:
    return ReceiptService(db)


PaymentServiceDep = Annotated[PaymentService, Depends(get_payment_service)]
WalletServiceDep = Annotated[WalletService, Depends(get_wallet_service)]
PaymentMethodServiceDep = Annotated[PaymentMethodService, Depends(get_payment_method_service)]
CashServiceDep = Annotated[CashService, Depends(get_cash_service)]
RefundServiceDep = Annotated[RefundService, Depends(get_refund_service)]
WithdrawalServiceDep = Annotated[WithdrawalService, Depends(get_withdrawal_service)]
PayoutNumberServiceDep = Annotated[PayoutNumberService, Depends(get_payout_number_service)]
HeldEarningsServiceDep = Annotated[HeldEarningsService, Depends(get_held_earnings_service)]
ReceiptServiceDep = Annotated[ReceiptService, Depends(get_receipt_service)]

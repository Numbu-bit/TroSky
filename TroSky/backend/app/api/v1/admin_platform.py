"""Platform administration: the audit log, system settings, feature flags,
wallet adjustments and second approvals. Mounted under ``/admin``; the
permissions (``audit_logs:view``, ``system_settings:manage``,
``feature_flags:manage``, ``wallet:adjust``) existed before these endpoints
did.
"""

from __future__ import annotations

import uuid
from datetime import UTC, date, datetime, time, timedelta
from typing import Annotated, Any

from fastapi import APIRouter, Depends, Query, Response, status
from fastapi.responses import JSONResponse
from sqlalchemy import ColumnElement, func, select

from app.api.auth_dependencies import CurrentPrincipal, RecentMfa
from app.api.common_dependencies import DbSession, OptionalIdempotencyKey, Pagination
from app.api.v1.listing import (
    CSV_RESPONSE,
    ExportFormat,
    FormatQuery,
    csv_response,
    export_window,
)
from app.core.config import from_minor_units, get_settings
from app.core.exceptions import ForbiddenError, NotFoundError
from app.core.permissions import (
    Permission,
    Principal,
    SystemRole,
    require_permissions,
    require_roles,
)
from app.models.admin import AuditLog, SecondApproval, SecondApprovalKind, SecondApprovalStatus
from app.models.identity import User, UserProfile
from app.models.payments import WalletReferenceType, WalletTransaction
from app.repositories.wallet_repository import WalletRepository
from app.schemas.admin_platform import (
    AdminWalletResponse,
    AuditLogResponse,
    FeatureFlagResponse,
    FeatureFlagUpdateRequest,
    SecondApprovalDecisionRequest,
    SecondApprovalResponse,
    SettingResponse,
    SettingsUpdateRequest,
    WalletAdjustmentRequest,
    WalletAdjustmentResponse,
    WalletOwner,
)
from app.schemas.common import PaginatedResponse
from app.schemas.payment import WalletTransactionResponse
from app.services.second_approval_service import (
    KIND_PERMISSIONS,
    MONEY_SETTINGS,
    SecondApprovalService,
    adjustment_description,
)
from app.services.system_settings_service import SystemSettingsService
from app.services.wallet_service import WalletService

router = APIRouter()

_WAITS: dict[int | str, dict[str, Any]] = {
    status.HTTP_202_ACCEPTED: {
        "model": SecondApprovalResponse,
        "description": "Waiting for a second admin (`/admin/second-approvals`).",
    }
}


def _waiting(approval: SecondApproval) -> JSONResponse:
    """202: asked for, not done yet."""
    return JSONResponse(
        status_code=status.HTTP_202_ACCEPTED,
        content=SecondApprovalResponse.model_validate(approval).model_dump(mode="json"),
    )


def _transaction(t: WalletTransaction) -> WalletTransactionResponse:
    return WalletTransactionResponse(
        id=t.id,
        entry_type=t.entry_type,
        amount=from_minor_units(t.amount_minor_units),
        balance_after=from_minor_units(t.balance_after_minor_units),
        reference_type=t.reference_type,
        reference_id=t.reference_id,
        description=t.description,
        created_at=t.created_at,
    )


# ---------------------------------------------------------------- audit log
@router.get(
    "/audit-logs",
    response_model=PaginatedResponse[AuditLogResponse],
    responses=CSV_RESPONSE,
    dependencies=[Depends(require_permissions(Permission.AUDIT_LOGS_VIEW))],
)
async def list_audit_logs(
    db: DbSession,
    pagination: Pagination,
    actor_id: uuid.UUID | None = None,
    action: Annotated[str | None, Query(max_length=100)] = None,
    entity_type: Annotated[str | None, Query(max_length=60, examples=["trips"])] = None,
    entity_id: Annotated[str | None, Query(max_length=100)] = None,
    date_from: Annotated[date | None, Query(alias="from")] = None,
    date_to: Annotated[date | None, Query(alias="to")] = None,
    export: ExportFormat = FormatQuery,
) -> PaginatedResponse[AuditLogResponse] | Response:
    """What admins changed, newest first: who, which endpoint, which row,
    the changed columns before and after, why, and from where."""
    conditions: list[ColumnElement[bool]] = []
    if actor_id is not None:
        conditions.append(AuditLog.actor_user_id == actor_id)
    if action:
        conditions.append(AuditLog.action == action)
    if entity_type:
        conditions.append(AuditLog.entity_type == entity_type)
    if entity_id:
        conditions.append(AuditLog.entity_id == entity_id)
    if date_from:
        conditions.append(AuditLog.created_at >= datetime.combine(date_from, time.min, UTC))
    if date_to:
        end = datetime.combine(date_to + timedelta(days=1), time.min, UTC)
        conditions.append(AuditLog.created_at < end)
    limit, offset = export_window(pagination, export)
    total = int(await db.scalar(select(func.count(AuditLog.id)).where(*conditions)) or 0)
    rows = (
        await db.execute(
            select(AuditLog, UserProfile.full_name)
            .outerjoin(UserProfile, UserProfile.user_id == AuditLog.actor_user_id)
            .where(*conditions)
            .order_by(AuditLog.created_at.desc(), AuditLog.id)
            .limit(limit)
            .offset(offset)
        )
    ).all()
    items = [
        AuditLogResponse.model_validate(entry).model_copy(update={"actor_name": name})
        for entry, name in rows
    ]
    if export == "csv":
        return csv_response(items, name="audit-log")
    return PaginatedResponse(
        items=items, total=total, limit=pagination.limit, offset=pagination.offset
    )


@router.get(
    "/audit-logs/{entry_id}",
    response_model=AuditLogResponse,
    dependencies=[Depends(require_permissions(Permission.AUDIT_LOGS_VIEW))],
)
async def get_audit_log(entry_id: uuid.UUID, db: DbSession) -> AuditLogResponse:
    row = (
        await db.execute(
            select(AuditLog, UserProfile.full_name)
            .outerjoin(UserProfile, UserProfile.user_id == AuditLog.actor_user_id)
            .where(AuditLog.id == entry_id)
        )
    ).first()
    if row is None:
        raise NotFoundError("Audit log entry not found.")
    return AuditLogResponse.model_validate(row[0]).model_copy(update={"actor_name": row[1]})


# ----------------------------------------------------------------- settings
_SETTINGS = require_permissions(Permission.SYSTEM_SETTINGS_MANAGE)


@router.get("/settings", response_model=list[SettingResponse], dependencies=[Depends(_SETTINGS)])
async def get_system_settings(db: DbSession) -> list[SettingResponse]:
    """Every adjustable setting: its value now, and whether an admin changed
    it from the default."""
    entries = await SystemSettingsService(db).list_settings()
    return [SettingResponse.model_validate(entry) for entry in entries]


@router.patch(
    "/settings",
    response_model=list[SettingResponse],
    responses=_WAITS,
    dependencies=[Depends(_SETTINGS), RecentMfa],
)
async def update_system_settings(
    body: SettingsUpdateRequest, db: DbSession, principal: CurrentPrincipal
) -> list[SettingResponse] | JSONResponse:
    """Change any settings at once (``null`` restores a default). They are
    checked together; nothing is saved if one is invalid. Fees, the payment
    hold, the driver's share and the live-update interval apply to new
    bookings and trips within 30 seconds.

    A change that includes a fee, the drivers' share or the discount
    (``platform_fee_flat_per_seat``, ``platform_fee_percent``,
    ``driver_earnings_share_percent``, ``digital_discount_percent``) is
    checked, then waits for a second
    admin: **202** with the request, and nothing in it is saved until it is
    approved."""
    changes = body.model_dump(exclude_unset=True, exclude={"reason"})
    if MONEY_SETTINGS & set(changes):
        return _waiting(
            await SecondApprovalService(db).ask_settings_change(
                changes, reason=body.reason, by=principal.user_id
            )
        )
    service = SystemSettingsService(db)
    await service.update_settings(changes, by=principal.user_id)
    return [SettingResponse.model_validate(entry) for entry in await service.list_settings()]


# ------------------------------------------------------------ feature flags
_FLAGS = require_permissions(Permission.FEATURE_FLAGS_MANAGE)


@router.get(
    "/feature-flags", response_model=list[FeatureFlagResponse], dependencies=[Depends(_FLAGS)]
)
async def list_feature_flags(db: DbSession) -> list[FeatureFlagResponse]:
    flags = await SystemSettingsService(db).list_flags()
    return [FeatureFlagResponse.model_validate(flag) for flag in flags]


@router.patch(
    "/feature-flags/{key}", response_model=FeatureFlagResponse, dependencies=[Depends(_FLAGS)]
)
async def update_feature_flag(
    key: str,
    body: FeatureFlagUpdateRequest,
    db: DbSession,
    principal: CurrentPrincipal,
) -> FeatureFlagResponse:
    """Turn a flag on or off, or roll it out to a share of users (the same
    users each time). Flags that switch a platform-wide setting are on or
    off for everyone."""
    flag = await SystemSettingsService(db).update_flag(
        key,
        enabled=body.enabled,
        rollout_percent=body.rollout_percent,
        by=principal.user_id,
    )
    return FeatureFlagResponse.model_validate(flag)


# ------------------------------------------------------------------ wallets
_WALLETS = require_permissions(Permission.WALLET_ADJUST)


async def _owner(db: DbSession, user_id: uuid.UUID) -> WalletOwner:
    row = (
        await db.execute(
            select(User.id, UserProfile.full_name, User.phone_number)
            .outerjoin(UserProfile, UserProfile.user_id == User.id)
            .where(User.id == user_id)
        )
    ).first()
    if row is None:
        raise NotFoundError("User not found.")
    return WalletOwner(id=row[0], full_name=row[1], phone_number=row[2])


@router.get(
    "/wallets/{user_id}", response_model=AdminWalletResponse, dependencies=[Depends(_WALLETS)]
)
async def get_user_wallet(
    user_id: uuid.UUID, db: DbSession, pagination: Pagination
) -> AdminWalletResponse:
    """A user's balance, money held for withdrawals, and transactions,
    newest first."""
    owner = await _owner(db, user_id)
    wallets = WalletService(db)
    transactions, total = await wallets.list_transactions(
        user_id, limit=pagination.limit, offset=pagination.offset
    )
    wallet = await WalletRepository(db).get_by_user_id(user_id)
    return AdminWalletResponse(
        user=owner,
        balance=await wallets.get_balance(user_id),
        currency=get_settings().PAYMENTS_DEFAULT_CURRENCY,
        held_for_withdrawals=await WalletRepository(db).pending_withdrawals_total(user_id),
        frozen_at=wallet.frozen_at if wallet else None,
        frozen_reason=wallet.frozen_reason if wallet else None,
        transactions=[_transaction(t) for t in transactions],
        transactions_total=total,
        limit=pagination.limit,
        offset=pagination.offset,
    )


@router.post(
    "/wallets/{user_id}/adjustments",
    response_model=WalletAdjustmentResponse,
    status_code=201,
    responses=_WAITS,
    dependencies=[Depends(_WALLETS), RecentMfa],
)
async def adjust_user_wallet(
    user_id: uuid.UUID,
    body: WalletAdjustmentRequest,
    db: DbSession,
    principal: CurrentPrincipal,
    idempotency_key: OptionalIdempotencyKey,
) -> WalletAdjustmentResponse | JSONResponse:
    """Credit or debit a wallet by hand, with a reason (shown to the user as
    the transaction's description, and kept in the audit log). A debit may
    not take the balance below zero. Send an ``Idempotency-Key`` so a retry
    does not adjust twice. 403 ``OWN_WALLET`` on the admin's own wallet:
    another admin has to make it.

    From ``SECOND_APPROVAL_FROM_AMOUNT`` (GH₵1,000) the adjustment waits for
    a second admin: **202** with the request; the wallet changes when it is
    approved (``/admin/second-approvals``)."""
    if user_id == principal.user_id:
        raise ForbiddenError(
            "You can't adjust your own wallet. Another admin has to.", code="OWN_WALLET"
        )
    await _owner(db, user_id)
    second = SecondApprovalService(db)
    if second.needs_second(body.amount):
        return _waiting(
            await second.ask_wallet_adjustment(
                user_id,
                direction=body.direction,
                amount=body.amount,
                reason=body.reason,
                reference=body.reference,
                by=principal.user_id,
                idempotency_key=str(idempotency_key) if idempotency_key else None,
            )
        )
    wallets = WalletService(db)
    description = adjustment_description(body.reason, body.reference)
    adjust = wallets.credit if body.direction == "credit" else wallets.debit
    transaction = await adjust(
        user_id,
        amount=body.amount,
        reference_type=WalletReferenceType.ADMIN_ADJUSTMENT,
        reference_id=principal.user_id,
        description=description,
        idempotency_key=f"admin-adjustment-{idempotency_key}" if idempotency_key else None,
    )
    return WalletAdjustmentResponse(
        transaction=_transaction(transaction), balance=await wallets.get_balance(user_id)
    )


# -------------------------------------------------------- second approvals
_MONEY_TEAM = require_roles(SystemRole.SUPER_ADMIN, SystemRole.ADMIN, SystemRole.STAFF)


def _kinds_for(principal: Principal) -> list[SecondApprovalKind]:
    return [kind for kind, needed in KIND_PERMISSIONS.items() if principal.has_permission(needed)]


async def _visible(db: DbSession, principal: Principal, approval_id: uuid.UUID) -> SecondApproval:
    """A request of a kind this admin may decide; any other is not found."""
    approval = await SecondApprovalService(db).get(approval_id)
    if approval.kind not in _kinds_for(principal):
        raise NotFoundError("Request not found.")
    return approval


@router.get(
    "/second-approvals",
    response_model=PaginatedResponse[SecondApprovalResponse],
    dependencies=[Depends(_MONEY_TEAM)],
)
async def list_second_approvals(
    db: DbSession,
    principal: CurrentPrincipal,
    pagination: Pagination,
    status_: Annotated[
        SecondApprovalStatus | None, Query(alias="status", examples=["pending"])
    ] = None,
    kind: SecondApprovalKind | None = None,
) -> PaginatedResponse[SecondApprovalResponse]:
    """Money actions that need a second admin, newest first: wallet
    adjustments and payouts from GH₵1,000, and changes to fees or the
    drivers' share. Only the kinds this admin may decide (``wallet:adjust``,
    ``withdrawals:review``, ``system_settings:manage``)."""
    kinds = [k for k in _kinds_for(principal) if kind is None or k == kind]
    items, total = await SecondApprovalService(db).list(
        kinds=kinds, status=status_, limit=pagination.limit, offset=pagination.offset
    )
    return PaginatedResponse(
        items=[SecondApprovalResponse.model_validate(item) for item in items],
        total=total,
        limit=pagination.limit,
        offset=pagination.offset,
    )


@router.get(
    "/second-approvals/{approval_id}",
    response_model=SecondApprovalResponse,
    dependencies=[Depends(_MONEY_TEAM)],
)
async def get_second_approval(
    approval_id: uuid.UUID, db: DbSession, principal: CurrentPrincipal
) -> SecondApprovalResponse:
    return SecondApprovalResponse.model_validate(await _visible(db, principal, approval_id))


@router.post(
    "/second-approvals/{approval_id}/approve",
    response_model=SecondApprovalResponse,
    dependencies=[Depends(_MONEY_TEAM), RecentMfa],
)
async def approve_second_approval(
    approval_id: uuid.UUID,
    body: SecondApprovalDecisionRequest,
    db: DbSession,
    principal: CurrentPrincipal,
) -> SecondApprovalResponse:
    """Approve and carry it out now: the wallet is adjusted, the payout
    approved (its wallet debited) or the settings saved. Only a different
    admin from the one who asked (403 ``SECOND_ADMIN_REQUIRED``); 409
    ``SECOND_APPROVAL_DECIDED`` once it was decided."""
    await _visible(db, principal, approval_id)
    service = SecondApprovalService(db)
    await service.decide(approval_id, by=principal.user_id, approve=True, note=body.note)
    return SecondApprovalResponse.model_validate(await service.get(approval_id))


@router.post(
    "/second-approvals/{approval_id}/reject",
    response_model=SecondApprovalResponse,
    dependencies=[Depends(_MONEY_TEAM)],
)
async def reject_second_approval(
    approval_id: uuid.UUID,
    body: SecondApprovalDecisionRequest,
    db: DbSession,
    principal: CurrentPrincipal,
) -> SecondApprovalResponse:
    """Stop it: ``cancelled`` when the admin who asked does it, ``rejected``
    when another does. Nothing was done, so nothing is undone. A payout
    stays pending, to be approved again or rejected."""
    await _visible(db, principal, approval_id)
    approval = await SecondApprovalService(db).decide(
        approval_id, by=principal.user_id, approve=False, note=body.note
    )
    return SecondApprovalResponse.model_validate(approval)

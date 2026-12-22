"""Platform administration: the audit trail, runtime settings and feature
flags.

``AuditLog`` -- one row per database row an admin request changed (or one
for the request itself when it changed nothing), written automatically; see
``app.core.audit``.

``SystemSetting`` -- an admin's override of a setting that otherwise comes
from the environment (``app.services.system_settings_service``).

``FeatureFlag`` -- a switch for a feature, optionally rolled out to a share
of users (``app.services.feature_flag_service``).

``SecondApproval`` -- a money action one admin asked for that waits for a
different admin (``app.services.second_approval_service``).
"""

from __future__ import annotations

import uuid
from datetime import datetime
from decimal import Decimal
from enum import StrEnum
from typing import Any

from sqlalchemy import CheckConstraint, ForeignKey, Index, Numeric, SmallInteger, text
from sqlalchemy import Enum as PgEnum
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column
from sqlalchemy.types import TIMESTAMP, Boolean, String

from app.models.base import Base, UUIDAuditBase, UUIDPrimaryKeyMixin, enum_values


class AuditLog(UUIDPrimaryKeyMixin, Base):
    __tablename__ = "audit_logs"

    created_at: Mapped[datetime] = mapped_column(
        TIMESTAMP(timezone=True), nullable=False, server_default="now()"
    )
    actor_user_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    # The endpoint that did it, e.g. "cancel_trip", and the request line.
    action: Mapped[str] = mapped_column(String(100), nullable=False)
    method: Mapped[str] = mapped_column(String(10), nullable=False)
    path: Mapped[str] = mapped_column(String(300), nullable=False)
    # The row changed: its table and primary key ("request" when nothing was).
    entity_type: Mapped[str] = mapped_column(String(60), nullable=False)
    entity_id: Mapped[str | None] = mapped_column(String(100), nullable=True)
    # Changed columns only: their values before and after.
    before: Mapped[dict[str, Any] | None] = mapped_column(JSONB, nullable=True)
    after: Mapped[dict[str, Any] | None] = mapped_column(JSONB, nullable=True)
    reason: Mapped[str | None] = mapped_column(String(1000), nullable=True)
    ip_address: Mapped[str | None] = mapped_column(String(45), nullable=True)
    user_agent: Mapped[str | None] = mapped_column(String(500), nullable=True)
    request_id: Mapped[str | None] = mapped_column(String(64), nullable=True)

    __table_args__ = (
        Index("ix_audit_logs_created_at", "created_at"),
        Index("ix_audit_logs_actor_user_id", "actor_user_id"),
        Index("ix_audit_logs_entity", "entity_type", "entity_id"),
        Index("ix_audit_logs_action", "action"),
    )


class SystemSetting(Base):
    __tablename__ = "system_settings"

    key: Mapped[str] = mapped_column(String(80), primary_key=True)
    value: Mapped[Any] = mapped_column(JSONB, nullable=False)
    updated_by: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    updated_at: Mapped[datetime] = mapped_column(
        TIMESTAMP(timezone=True), nullable=False, server_default="now()"
    )


class FeatureFlag(Base):
    __tablename__ = "feature_flags"

    key: Mapped[str] = mapped_column(String(80), primary_key=True)
    description: Mapped[str] = mapped_column(String(300), nullable=False)
    enabled: Mapped[bool] = mapped_column(Boolean, nullable=False)
    # Share of users (0-100) who get the feature while it is enabled.
    rollout_percent: Mapped[int] = mapped_column(SmallInteger, nullable=False, default=100)
    updated_by: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    updated_at: Mapped[datetime] = mapped_column(
        TIMESTAMP(timezone=True), nullable=False, server_default="now()"
    )

    __table_args__ = (
        CheckConstraint(
            "rollout_percent >= 0 AND rollout_percent <= 100", name="rollout_percent_range"
        ),
    )


class SecondApprovalKind(StrEnum):
    """The money actions one admin can't do alone."""

    WALLET_ADJUSTMENT = "wallet_adjustment"  # from SECOND_APPROVAL_FROM_AMOUNT
    WITHDRAWAL = "withdrawal"  # approving a payout, from the same amount
    MONEY_SETTINGS = "money_settings"  # fees and the drivers' share, any change


class SecondApprovalStatus(StrEnum):
    PENDING = "pending"
    APPROVED = "approved"  # by a second admin, and done
    REJECTED = "rejected"  # by a second admin
    CANCELLED = "cancelled"  # by the admin who asked, or the payout was rejected


class SecondApproval(UUIDAuditBase):
    """A money action one admin asked for, waiting for a different admin.

    ``payload`` holds what will be done: a wallet adjustment's direction,
    amount, reason and reference, or the settings changes. A payout's
    request is ``withdrawal_id``. ``amount`` is the money moved (none for
    settings); ``subject_user_id`` whose wallet it is."""

    __tablename__ = "second_approvals"

    kind: Mapped[SecondApprovalKind] = mapped_column(
        PgEnum(
            SecondApprovalKind,
            name="second_approval_kind",
            native_enum=True,
            values_callable=enum_values,
        ),
        nullable=False,
    )
    status: Mapped[SecondApprovalStatus] = mapped_column(
        PgEnum(
            SecondApprovalStatus,
            name="second_approval_status",
            native_enum=True,
            values_callable=enum_values,
        ),
        nullable=False,
        default=SecondApprovalStatus.PENDING,
    )
    subject_user_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=True
    )
    withdrawal_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("withdrawal_requests.id", ondelete="CASCADE"), nullable=True
    )
    amount: Mapped[Decimal | None] = mapped_column(Numeric(12, 2), nullable=True)
    payload: Mapped[dict[str, Any]] = mapped_column(JSONB, nullable=False, default=dict)
    reason: Mapped[str | None] = mapped_column(String(500), nullable=True)
    requested_by: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    decided_by: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    decided_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)
    decision_note: Mapped[str | None] = mapped_column(String(500), nullable=True)
    # What doing it produced, e.g. the wallet transaction's id.
    result: Mapped[dict[str, Any] | None] = mapped_column(JSONB, nullable=True)
    # A resend of the same request (Idempotency-Key) finds this one.
    idempotency_key: Mapped[str | None] = mapped_column(String(100), nullable=True)

    __table_args__ = (
        Index("ix_second_approvals_status_created_at", "status", "created_at"),
        Index(
            "uq_second_approvals_requester_idempotency_key",
            "requested_by",
            "idempotency_key",
            unique=True,
            postgresql_where=text("idempotency_key IS NOT NULL"),
        ),
        # One waiting per payout, whatever two clicks at once do.
        Index(
            "uq_second_approvals_withdrawal_pending",
            "withdrawal_id",
            unique=True,
            postgresql_where=text("status = 'pending' AND withdrawal_id IS NOT NULL"),
        ),
    )

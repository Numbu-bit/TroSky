"""Driver domain models: driver profiles, verification documents, approval
decisions, status history, and (non-trip) vehicle assignments.

Trip-specific driver assignments (``trip_driver_assignments``) are a
separate concept introduced in Phase 4 alongside trips; ``driver_assignments``
here represents a fleet owner authorizing a driver to operate a specific
vehicle at all (a prerequisite for that driver ever being assigned to a trip
on that vehicle).
"""

from __future__ import annotations

import uuid
from datetime import date, datetime
from enum import StrEnum

from sqlalchemy import CheckConstraint, ForeignKey, Index, UniqueConstraint, false
from sqlalchemy import Enum as PgEnum
from sqlalchemy.orm import Mapped, mapped_column
from sqlalchemy.types import TIMESTAMP, Boolean, Date, Integer, String

from app.models.base import UUIDAuditBase, enum_values


class ApprovalStatus(StrEnum):
    """Shared status vocabulary for driver and vehicle verification."""

    PENDING = "pending"
    UNDER_REVIEW = "under_review"
    APPROVED = "approved"
    REJECTED = "rejected"
    SUSPENDED = "suspended"
    EXPIRED = "expired"


class VerificationStatus(StrEnum):
    """Passenger-facing driver verification. Simple and independent of the
    admin onboarding lifecycle (:class:`ApprovalStatus`) so UIs don't have
    to teach passengers what ``under_review`` / ``suspended`` / ``expired``
    mean. Rendered on Ticket (P-10) and Trip details (P-04)."""

    UNVERIFIED = "unverified"
    PENDING = "pending"
    VERIFIED = "verified"
    REJECTED = "rejected"


# How a driver's onboarding reads to passengers, until something (a Ghana Card
# check, say) sets ``Driver.verification_status`` itself. Approved means
# TroSky's team checked their documents; a suspension (an expired insurance,
# for one) doesn't undo that.
_VERIFICATION_FROM_APPROVAL = {
    ApprovalStatus.APPROVED: VerificationStatus.VERIFIED,
    ApprovalStatus.SUSPENDED: VerificationStatus.VERIFIED,
    ApprovalStatus.PENDING: VerificationStatus.PENDING,
    ApprovalStatus.UNDER_REVIEW: VerificationStatus.PENDING,
    ApprovalStatus.REJECTED: VerificationStatus.REJECTED,
    ApprovalStatus.EXPIRED: VerificationStatus.UNVERIFIED,
}


def passenger_verification(
    status: ApprovalStatus, verification_status: VerificationStatus
) -> VerificationStatus:
    """What passengers see on the driver's pill: an explicit verification
    when one was recorded, else what their approval says."""
    if verification_status != VerificationStatus.UNVERIFIED:
        return verification_status
    return _VERIFICATION_FROM_APPROVAL.get(status, VerificationStatus.UNVERIFIED)


class DocumentType(StrEnum):
    DRIVER_LICENSE = "driver_license"
    PROFILE_PHOTO = "profile_photo"
    GHANA_CARD = "ghana_card"
    POLICE_REPORT = "police_report"
    VEHICLE_INSURANCE = "vehicle_insurance"
    VEHICLE_REGISTRATION = "vehicle_registration"
    ROADWORTHINESS_CERTIFICATE = "roadworthiness_certificate"
    OTHER = "other"


class DocumentStatus(StrEnum):
    PENDING = "pending"
    UNDER_REVIEW = "under_review"
    APPROVED = "approved"
    REJECTED = "rejected"
    EXPIRED = "expired"


class DocumentSide(StrEnum):
    """Which side of a two-sided paper a photo shows."""

    FRONT = "front"
    BACK = "back"


class ApprovalDecision(StrEnum):
    APPROVED = "approved"
    REJECTED = "rejected"


class Driver(UUIDAuditBase):
    """A driver's verification/operational profile. One per user with the
    ``driver`` role."""

    __tablename__ = "drivers"

    user_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    license_number: Mapped[str] = mapped_column(String(50), nullable=False)
    license_expiry: Mapped[date] = mapped_column(Date, nullable=False)
    license_class: Mapped[str | None] = mapped_column(String(20), nullable=True)
    years_of_experience: Mapped[int | None] = mapped_column(Integer, nullable=True)
    status: Mapped[ApprovalStatus] = mapped_column(
        PgEnum(
            ApprovalStatus, name="approval_status", native_enum=True, values_callable=enum_values
        ),
        nullable=False,
        default=ApprovalStatus.PENDING,
    )
    # Passenger-contactable number on a confirmed booking. E.164
    # (``+233XXXXXXXXX``); validated on write by the admin KYC flow.
    # Never written to logs — see ``app/core/logging.py`` scrub list.
    phone_number: Mapped[str | None] = mapped_column(String(32), nullable=True)
    verification_status: Mapped[VerificationStatus] = mapped_column(
        PgEnum(
            VerificationStatus,
            name="verification_status",
            native_enum=True,
            values_callable=enum_values,
        ),
        nullable=False,
        default=VerificationStatus.UNVERIFIED,
        server_default=VerificationStatus.UNVERIFIED.value,
    )
    # The driver's Online/Offline switch (PUT /drivers/me/availability).
    # Starting a trip turns it on; it can't go off while a trip of theirs
    # is under way or anyone is aboard.
    is_online: Mapped[bool] = mapped_column(
        Boolean, nullable=False, default=False, server_default=false()
    )
    online_changed_at: Mapped[datetime | None] = mapped_column(
        TIMESTAMP(timezone=True), nullable=True
    )
    # When the driver's app last called, to the minute: online and silent for
    # DRIVER_SILENT_OFFLINE_MINUTES, they are taken offline.
    last_seen_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)

    __table_args__ = (
        UniqueConstraint("user_id", name="uq_drivers_user_id"),
        UniqueConstraint("license_number", name="uq_drivers_license_number"),
        CheckConstraint(
            "years_of_experience IS NULL OR years_of_experience >= 0",
            name="years_of_experience_non_negative",
        ),
        CheckConstraint(
            r"phone_number IS NULL OR phone_number ~ '^\+[1-9][0-9]{7,14}$'",
            name="phone_number_e164",
        ),
        Index("ix_drivers_status", "status"),
        Index("ix_drivers_verification_status", "verification_status"),
    )


class DriverDocument(UUIDAuditBase):
    __tablename__ = "driver_documents"

    driver_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("drivers.id", ondelete="CASCADE"), nullable=False
    )
    document_type: Mapped[DocumentType] = mapped_column(
        PgEnum(DocumentType, name="document_type", native_enum=True, values_callable=enum_values),
        nullable=False,
    )
    # NULL: the upload didn't say, and is taken as the whole paper.
    side: Mapped[DocumentSide | None] = mapped_column(
        PgEnum(DocumentSide, name="document_side", native_enum=True, values_callable=enum_values),
        nullable=True,
    )
    storage_key: Mapped[str] = mapped_column(String(500), nullable=False)
    original_filename: Mapped[str] = mapped_column(String(255), nullable=False)
    mime_type: Mapped[str] = mapped_column(String(100), nullable=False)
    file_size_bytes: Mapped[int] = mapped_column(Integer, nullable=False)
    status: Mapped[DocumentStatus] = mapped_column(
        PgEnum(
            DocumentStatus, name="document_status", native_enum=True, values_callable=enum_values
        ),
        nullable=False,
        default=DocumentStatus.PENDING,
    )
    expiry_date: Mapped[date | None] = mapped_column(Date, nullable=True)
    reviewed_by: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    reviewed_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)
    rejection_reason: Mapped[str | None] = mapped_column(String(500), nullable=True)
    notes: Mapped[str | None] = mapped_column(String(1000), nullable=True)

    __table_args__ = (
        CheckConstraint("file_size_bytes > 0", name="file_size_bytes_positive"),
        Index("ix_driver_documents_driver_id", "driver_id"),
    )


class DriverApproval(UUIDAuditBase):
    """One row per formal approve/reject decision on a driver."""

    __tablename__ = "driver_approvals"

    driver_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("drivers.id", ondelete="CASCADE"), nullable=False
    )
    reviewer_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    decision: Mapped[ApprovalDecision] = mapped_column(
        PgEnum(
            ApprovalDecision,
            name="approval_decision",
            native_enum=True,
            values_callable=enum_values,
        ),
        nullable=False,
    )
    notes: Mapped[str | None] = mapped_column(String(1000), nullable=True)
    rejection_reason: Mapped[str | None] = mapped_column(String(500), nullable=True)
    decided_at: Mapped[datetime] = mapped_column(
        TIMESTAMP(timezone=True), nullable=False, server_default="now()"
    )

    __table_args__ = (Index("ix_driver_approvals_driver_id", "driver_id"),)


class DriverStatusHistory(UUIDAuditBase):
    """Append-only audit trail of every driver status transition."""

    __tablename__ = "driver_status_history"

    driver_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("drivers.id", ondelete="CASCADE"), nullable=False
    )
    from_status: Mapped[ApprovalStatus | None] = mapped_column(
        PgEnum(
            ApprovalStatus,
            name="approval_status",
            native_enum=True,
            values_callable=enum_values,
            create_type=False,
        ),
        nullable=True,
    )
    to_status: Mapped[ApprovalStatus] = mapped_column(
        PgEnum(
            ApprovalStatus,
            name="approval_status",
            native_enum=True,
            values_callable=enum_values,
            create_type=False,
        ),
        nullable=False,
    )
    changed_by: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    reason: Mapped[str | None] = mapped_column(String(500), nullable=True)
    changed_at: Mapped[datetime] = mapped_column(
        TIMESTAMP(timezone=True), nullable=False, server_default="now()"
    )

    __table_args__ = (Index("ix_driver_status_history_driver_id", "driver_id"),)


class DriverAssignment(UUIDAuditBase):
    """A fleet owner authorizing a driver to operate a specific vehicle.
    Prerequisite for (but distinct from) a trip-specific assignment."""

    __tablename__ = "driver_assignments"

    driver_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("drivers.id", ondelete="CASCADE"), nullable=False
    )
    vehicle_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("vehicles.id", ondelete="CASCADE"), nullable=False
    )
    fleet_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("fleets.id", ondelete="CASCADE"), nullable=False
    )
    assigned_by: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    is_active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    assigned_at: Mapped[datetime] = mapped_column(
        TIMESTAMP(timezone=True), nullable=False, server_default="now()"
    )
    unassigned_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)

    __table_args__ = (
        Index("ix_driver_assignments_driver_id", "driver_id"),
        Index("ix_driver_assignments_vehicle_id", "vehicle_id"),
        Index(
            "ix_driver_assignments_active_vehicle",
            "vehicle_id",
            "is_active",
        ),
    )

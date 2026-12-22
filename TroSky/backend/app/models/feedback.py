"""Feedback domain models: post-trip ratings, and complaints with the
support team's notes and messages."""

from __future__ import annotations

import uuid
from datetime import datetime
from enum import StrEnum

from sqlalchemy import CheckConstraint, ForeignKey, Index, UniqueConstraint
from sqlalchemy import Enum as PgEnum
from sqlalchemy.orm import Mapped, mapped_column
from sqlalchemy.types import TIMESTAMP, Integer, SmallInteger, String

from app.models.base import UUIDAuditBase, enum_values


class ComplaintCategory(StrEnum):
    DRIVER_CONDUCT = "driver_conduct"
    VEHICLE_CONDITION = "vehicle_condition"
    SAFETY = "safety"
    PAYMENT = "payment"
    LOST_ITEM = "lost_item"
    OTHER = "other"


class ComplaintStatus(StrEnum):
    OPEN = "open"
    IN_REVIEW = "in_review"
    RESOLVED = "resolved"
    DISMISSED = "dismissed"


class ComplaintPriority(StrEnum):
    """How soon a complaint must be resolved: each priority has its own
    resolution time (the ``complaint_sla_hours`` setting)."""

    LOW = "low"
    MEDIUM = "medium"
    HIGH = "high"
    URGENT = "urgent"


class ComplaintNoteKind(StrEnum):
    INTERNAL = "internal"  # for the support team only
    MESSAGE = "message"  # to the person who filed the complaint
    REPLY = "reply"  # from the person who filed it, to the team


class Rating(UUIDAuditBase):
    """One rating per booking — a passenger rates the trip they took."""

    __tablename__ = "ratings"

    booking_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("bookings.id", ondelete="RESTRICT"), nullable=False
    )
    trip_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("trips.id", ondelete="RESTRICT"), nullable=False
    )
    passenger_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    driver_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("drivers.id", ondelete="SET NULL"), nullable=True
    )
    score: Mapped[int] = mapped_column(Integer, nullable=False)
    comment: Mapped[str | None] = mapped_column(String(1000), nullable=True)
    # Optional 1-5 scores for particular aspects of the trip; ``score``
    # stays the overall rating.
    safety: Mapped[int | None] = mapped_column(SmallInteger, nullable=True)
    cleanliness: Mapped[int | None] = mapped_column(SmallInteger, nullable=True)
    professionalism: Mapped[int | None] = mapped_column(SmallInteger, nullable=True)
    timeliness: Mapped[int | None] = mapped_column(SmallInteger, nullable=True)

    __table_args__ = (
        UniqueConstraint("booking_id", name="uq_ratings_booking_id"),
        CheckConstraint("score >= 1 AND score <= 5", name="score_between_1_and_5"),
        CheckConstraint("safety >= 1 AND safety <= 5", name="safety_between_1_and_5"),
        CheckConstraint(
            "cleanliness >= 1 AND cleanliness <= 5", name="cleanliness_between_1_and_5"
        ),
        CheckConstraint(
            "professionalism >= 1 AND professionalism <= 5",
            name="professionalism_between_1_and_5",
        ),
        CheckConstraint("timeliness >= 1 AND timeliness <= 5", name="timeliness_between_1_and_5"),
        Index("ix_ratings_driver_id", "driver_id"),
        Index("ix_ratings_trip_id", "trip_id"),
    )


class PassengerRating(UUIDAuditBase):
    """The driver's rating of whoever booked, one per booking. The passenger
    is never told who gave it or what was written."""

    __tablename__ = "passenger_ratings"

    booking_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("bookings.id", ondelete="RESTRICT"), nullable=False
    )
    trip_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("trips.id", ondelete="RESTRICT"), nullable=False
    )
    passenger_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    driver_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("drivers.id", ondelete="SET NULL"), nullable=True
    )
    score: Mapped[int] = mapped_column(SmallInteger, nullable=False)
    comment: Mapped[str | None] = mapped_column(String(500), nullable=True)

    __table_args__ = (
        UniqueConstraint("booking_id", name="uq_passenger_ratings_booking_id"),
        CheckConstraint("score >= 1 AND score <= 5", name="score_between_1_and_5"),
        Index("ix_passenger_ratings_passenger_id", "passenger_id"),
    )


class Complaint(UUIDAuditBase):
    __tablename__ = "complaints"

    filed_by: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    booking_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("bookings.id", ondelete="SET NULL"), nullable=True
    )
    trip_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("trips.id", ondelete="SET NULL"), nullable=True
    )
    category: Mapped[ComplaintCategory] = mapped_column(
        PgEnum(
            ComplaintCategory,
            name="complaint_category",
            native_enum=True,
            values_callable=enum_values,
        ),
        nullable=False,
    )
    subject: Mapped[str] = mapped_column(String(200), nullable=False)
    description: Mapped[str] = mapped_column(String(2000), nullable=False)
    status: Mapped[ComplaintStatus] = mapped_column(
        PgEnum(
            ComplaintStatus, name="complaint_status", native_enum=True, values_callable=enum_values
        ),
        nullable=False,
        default=ComplaintStatus.OPEN,
    )
    priority: Mapped[ComplaintPriority] = mapped_column(
        PgEnum(
            ComplaintPriority,
            name="complaint_priority",
            native_enum=True,
            values_callable=enum_values,
        ),
        nullable=False,
        default=ComplaintPriority.MEDIUM,
        server_default=ComplaintPriority.MEDIUM.value,
    )
    assigned_to: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    assigned_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)
    # The first thing the passenger saw happen: a message, the move to "in
    # review", or the decision.
    first_response_at: Mapped[datetime | None] = mapped_column(
        TIMESTAMP(timezone=True), nullable=True
    )
    resolved_by: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    resolved_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)
    resolution_notes: Mapped[str | None] = mapped_column(String(1000), nullable=True)

    __table_args__ = (
        Index("ix_complaints_filed_by", "filed_by"),
        Index("ix_complaints_status", "status"),
        Index("ix_complaints_assigned_to", "assigned_to"),
        Index("ix_complaints_created_at", "created_at"),
    )


class ComplaintNote(UUIDAuditBase):
    """An internal note on a complaint, a message to the person who filed it,
    or their reply."""

    __tablename__ = "complaint_notes"

    complaint_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("complaints.id", ondelete="CASCADE"), nullable=False
    )
    author_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    kind: Mapped[ComplaintNoteKind] = mapped_column(
        PgEnum(
            ComplaintNoteKind,
            name="complaint_note_kind",
            native_enum=True,
            values_callable=enum_values,
        ),
        nullable=False,
    )
    body: Mapped[str] = mapped_column(String(2000), nullable=False)

    __table_args__ = (Index("ix_complaint_notes_complaint_id", "complaint_id", "created_at"),)

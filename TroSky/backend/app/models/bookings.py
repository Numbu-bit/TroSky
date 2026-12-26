"""Booking domain models: bookings, the passengers within a booking, seat
reservations (the concurrency-critical table), status history, and
cancellation requests.

Concurrency-safety design (see ``app.services.booking_service`` for the
full write-up): ``seat_reservations`` carries a **partial unique index** on
``(trip_id, seat_id)`` for rows whose status is ``held`` or ``confirmed`` —
the database itself rejects a second active reservation for the same seat
on the same trip, so overselling is impossible even under concurrent
requests, regardless of application-level locking. Redis is used only to
accelerate/short-circuit obviously-taken seats before hitting the
database — never as the source of truth.

Acceptance: a new booking waits (``awaiting_acceptance``) for the trip's
driver or an admin to accept it before the passenger pays. Each trip it is
put to is a ``BookingOffer``; one nobody answers in time is moved to another
trip (see ``app.services.booking_acceptance_service``).
"""

from __future__ import annotations

import uuid
from datetime import datetime
from decimal import Decimal
from enum import StrEnum

from sqlalchemy import CheckConstraint, ForeignKey, Index, UniqueConstraint
from sqlalchemy import Enum as PgEnum
from sqlalchemy.orm import Mapped, mapped_column
from sqlalchemy.types import TIMESTAMP, Integer, Numeric, SmallInteger, String

from app.models.base import UUIDAuditBase, enum_values


class BookingStatus(StrEnum):
    # Waiting for the driver (or an admin) to accept it; holds its seats but
    # cannot be paid for yet.
    AWAITING_ACCEPTANCE = "awaiting_acceptance"
    PENDING = "pending"
    PAYMENT_PENDING = "payment_pending"
    CONFIRMED = "confirmed"
    CANCELLED = "cancelled"
    EXPIRED = "expired"
    COMPLETED = "completed"
    REFUND_PENDING = "refund_pending"
    REFUNDED = "refunded"


class ReservationStatus(StrEnum):
    HELD = "held"
    CONFIRMED = "confirmed"
    RELEASED = "released"
    EXPIRED = "expired"
    # The passenger got off: the seat is free for the rest of the route.
    COMPLETED = "completed"


class AlightedHow(StrEnum):
    DRIVER = "driver"  # the driver marked them off
    ADMIN = "admin"
    ARRIVAL = "arrival"  # the vehicle reached their stop


class OfferStatus(StrEnum):
    PENDING = "pending"
    ACCEPTED = "accepted"
    DECLINED = "declined"
    EXPIRED = "expired"  # nobody answered in time
    WITHDRAWN = "withdrawn"  # the booking ended some other way first


class CancellationStatus(StrEnum):
    PENDING = "pending"
    APPROVED = "approved"
    REJECTED = "rejected"


class Booking(UUIDAuditBase):
    __tablename__ = "bookings"

    booking_reference: Mapped[str] = mapped_column(String(20), nullable=False)
    passenger_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    trip_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("trips.id", ondelete="RESTRICT"), nullable=False
    )
    status: Mapped[BookingStatus] = mapped_column(
        PgEnum(BookingStatus, name="booking_status", native_enum=True, values_callable=enum_values),
        nullable=False,
        default=BookingStatus.PENDING,
    )
    # Which part of the route this booking rides. NULL means end to end,
    # which is what every booking was before segment pricing existed.
    origin_stop_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("stops.id", ondelete="RESTRICT"), nullable=True
    )
    destination_stop_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("stops.id", ondelete="RESTRICT"), nullable=True
    )
    passenger_count: Mapped[int] = mapped_column(Integer, nullable=False)
    # fare_amount is split between the driver and TroSky; platform_fee is
    # what TroSky charged on top (nothing since 23 Dec 2026) and
    # platform_fee_in_fare the platform fee within TroSky's share of the
    # fare. total_amount is what the passenger actually pays (fare +
    # platform_fee, less discount_amount, which TroSky bears). Stored columns
    # rather than a split derived at read time, so a later change to the fee
    # schedule never rewrites historical revenue.
    fare_amount: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False, server_default="0")
    platform_fee: Mapped[Decimal] = mapped_column(
        Numeric(12, 2), nullable=False, server_default="0"
    )
    platform_fee_in_fare: Mapped[Decimal] = mapped_column(
        Numeric(12, 2), nullable=False, default=Decimal("0.00"), server_default="0"
    )
    total_amount: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False)
    # What paying by MoMo, card or wallet takes off, fixed at booking time so
    # the price shown is the price charged; and what was taken off (0 for cash).
    digital_discount: Mapped[Decimal] = mapped_column(
        Numeric(12, 2), nullable=False, default=Decimal("0.00"), server_default="0"
    )
    discount_amount: Mapped[Decimal] = mapped_column(
        Numeric(12, 2), nullable=False, default=Decimal("0.00"), server_default="0"
    )
    # What these seats would have cost with nobody to share the trip with,
    # at booking time: what "you saved" is measured against. NULL for
    # bookings made before it was recorded (treated as no saving).
    solo_fare_amount: Mapped[Decimal | None] = mapped_column(Numeric(12, 2), nullable=True)
    idempotency_key: Mapped[uuid.UUID | None] = mapped_column(nullable=True)
    idempotency_request_hash: Mapped[str | None] = mapped_column(String(64), nullable=True)
    expires_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)
    # Every live-trip link shared for this booking before this moment no
    # longer opens (DELETE /bookings/{id}/share).
    share_links_revoked_at: Mapped[datetime | None] = mapped_column(
        TIMESTAMP(timezone=True), nullable=True
    )
    # Times the vehicle came and nobody on the booking was there: it is then
    # moved to the next vehicle, not refunded (see ``NoShowService``).
    no_show_count: Mapped[int] = mapped_column(
        SmallInteger, nullable=False, default=0, server_default="0"
    )
    # Set while such a booking waits for a next vehicle with room; it still
    # points at the trip that was missed.
    next_vehicle_since: Mapped[datetime | None] = mapped_column(
        TIMESTAMP(timezone=True), nullable=True
    )
    # Set, along with ``next_vehicle_since``, once no more moves are left: the
    # passenger can cancel until then, and it is cancelled for them after.
    no_show_cancel_by: Mapped[datetime | None] = mapped_column(
        TIMESTAMP(timezone=True), nullable=True
    )
    version: Mapped[int] = mapped_column(nullable=False, default=1, server_default="1")

    @property
    def cancel_by(self) -> datetime | None:
        """``no_show_cancel_by`` while it counts. A worker from before that
        column can move a booking on and leave the old time behind."""
        return self.no_show_cancel_by if self.next_vehicle_since is not None else None

    __table_args__ = (
        UniqueConstraint("booking_reference", name="uq_bookings_booking_reference"),
        UniqueConstraint(
            "passenger_id", "idempotency_key", name="uq_bookings_passenger_idempotency_key"
        ),
        CheckConstraint("passenger_count > 0", name="passenger_count_positive"),
        CheckConstraint("total_amount >= 0", name="total_amount_non_negative"),
        CheckConstraint("fare_amount >= 0", name="fare_amount_non_negative"),
        CheckConstraint("platform_fee >= 0", name="platform_fee_non_negative"),
        CheckConstraint("platform_fee_in_fare >= 0", name="platform_fee_in_fare_non_negative"),
        CheckConstraint("digital_discount >= 0", name="digital_discount_non_negative"),
        CheckConstraint("discount_amount >= 0", name="discount_amount_non_negative"),
        CheckConstraint("solo_fare_amount >= 0", name="solo_fare_amount_non_negative"),
        Index("ix_bookings_passenger_id", "passenger_id"),
        Index("ix_bookings_trip_id", "trip_id"),
        Index("ix_bookings_trip_segment", "trip_id", "origin_stop_id", "destination_stop_id"),
        Index("ix_bookings_status", "status"),
        Index("ix_bookings_status_expires_at", "status", "expires_at"),
        CheckConstraint("no_show_count >= 0", name="no_show_count_non_negative"),
        Index(
            "ix_bookings_next_vehicle_since",
            "next_vehicle_since",
            postgresql_where=next_vehicle_since.is_not(None),
        ),
    )

    __mapper_args__ = {"version_id_col": version}  # noqa: RUF012 - SQLAlchemy special attribute


class BookingPassenger(UUIDAuditBase):
    """One traveler occupying one seat within a booking."""

    __tablename__ = "booking_passengers"

    booking_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("bookings.id", ondelete="CASCADE"), nullable=False
    )
    seat_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("vehicle_seats.id", ondelete="RESTRICT"), nullable=False
    )
    full_name: Mapped[str] = mapped_column(String(200), nullable=False)
    phone_number: Mapped[str | None] = mapped_column(String(20), nullable=True)
    # Got off: their seat is then free for the rest of the route.
    alighted_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)
    alighted_stop_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("stops.id", ondelete="SET NULL"), nullable=True
    )
    alighted_how: Mapped[AlightedHow | None] = mapped_column(
        PgEnum(AlightedHow, name="alighted_how", native_enum=True, values_callable=enum_values),
        nullable=True,
    )
    alighted_by: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    # The vehicle came and they weren't there: never set with ``alighted_at``.
    # Cleared when the booking is moved to the next vehicle.
    no_show_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)
    no_show_by: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )

    __table_args__ = (
        UniqueConstraint("booking_id", "seat_id", name="uq_booking_passengers_booking_seat"),
        Index("ix_booking_passengers_booking_id", "booking_id"),
    )


class BookingOffer(UUIDAuditBase):
    """A booking put to one trip's driver, and what became of it. A booking
    moved to another trip has one per trip it was put to."""

    __tablename__ = "booking_offers"

    booking_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("bookings.id", ondelete="CASCADE"), nullable=False
    )
    trip_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("trips.id", ondelete="CASCADE"), nullable=False
    )
    # The trip's driver when it was offered (None: no driver assigned yet).
    driver_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("drivers.id", ondelete="SET NULL"), nullable=True
    )
    status: Mapped[OfferStatus] = mapped_column(
        PgEnum(OfferStatus, name="offer_status", native_enum=True, values_callable=enum_values),
        nullable=False,
        default=OfferStatus.PENDING,
    )
    expires_at: Mapped[datetime] = mapped_column(TIMESTAMP(timezone=True), nullable=False)
    decided_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)
    decided_by: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    reason: Mapped[str | None] = mapped_column(String(500), nullable=True)

    __table_args__ = (
        Index("ix_booking_offers_booking_id", "booking_id"),
        Index("ix_booking_offers_trip_id_status", "trip_id", "status"),
        Index("ix_booking_offers_status_expires_at", "status", "expires_at"),
        Index(
            "uq_booking_offers_pending_booking",
            "booking_id",
            unique=True,
            postgresql_where=status == "pending",
        ),
    )


class SeatReservation(UUIDAuditBase):
    """The concurrency-critical row: at most one *active* (held/confirmed)
    reservation may exist per (trip_id, seat_id) — enforced by a partial
    unique index, not application logic alone."""

    __tablename__ = "seat_reservations"

    trip_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("trips.id", ondelete="CASCADE"), nullable=False
    )
    seat_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("vehicle_seats.id", ondelete="RESTRICT"), nullable=False
    )
    booking_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("bookings.id", ondelete="CASCADE"), nullable=False
    )
    status: Mapped[ReservationStatus] = mapped_column(
        PgEnum(
            ReservationStatus,
            name="reservation_status",
            native_enum=True,
            values_callable=enum_values,
        ),
        nullable=False,
        default=ReservationStatus.HELD,
    )
    held_at: Mapped[datetime] = mapped_column(
        TIMESTAMP(timezone=True), nullable=False, server_default="now()"
    )
    expires_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)
    confirmed_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)
    released_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)

    __table_args__ = (
        Index("ix_seat_reservations_trip_id", "trip_id"),
        Index("ix_seat_reservations_booking_id", "booking_id"),
        Index("ix_seat_reservations_status_expires_at", "status", "expires_at"),
        Index(
            "uq_seat_reservations_active_trip_seat",
            "trip_id",
            "seat_id",
            unique=True,
            postgresql_where=status.in_(["held", "confirmed"]),
        ),
    )


class BookingStatusHistory(UUIDAuditBase):
    __tablename__ = "booking_status_history"

    booking_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("bookings.id", ondelete="CASCADE"), nullable=False
    )
    from_status: Mapped[BookingStatus | None] = mapped_column(
        PgEnum(
            BookingStatus,
            name="booking_status",
            native_enum=True,
            values_callable=enum_values,
            create_type=False,
        ),
        nullable=True,
    )
    to_status: Mapped[BookingStatus] = mapped_column(
        PgEnum(
            BookingStatus,
            name="booking_status",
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

    __table_args__ = (Index("ix_booking_status_history_booking_id", "booking_id"),)


class CancellationRequest(UUIDAuditBase):
    __tablename__ = "cancellation_requests"

    booking_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("bookings.id", ondelete="CASCADE"), nullable=False
    )
    requested_by: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    reason: Mapped[str | None] = mapped_column(String(500), nullable=True)
    status: Mapped[CancellationStatus] = mapped_column(
        PgEnum(
            CancellationStatus,
            name="cancellation_status",
            native_enum=True,
            values_callable=enum_values,
        ),
        nullable=False,
        default=CancellationStatus.PENDING,
    )
    refund_eligible: Mapped[bool] = mapped_column(nullable=False, default=False)
    decided_by: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    decided_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)
    decision_notes: Mapped[str | None] = mapped_column(String(1000), nullable=True)

    __table_args__ = (Index("ix_cancellation_requests_booking_id", "booking_id"),)

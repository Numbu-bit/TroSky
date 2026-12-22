"""Calls between a passenger and their driver, through the app.

A row says who called whom about which booking, and how it went. It holds no
phone number and nothing that was said: calls are not recorded.
"""

from __future__ import annotations

import uuid
from datetime import datetime
from enum import StrEnum

from sqlalchemy import Enum as PgEnum
from sqlalchemy import ForeignKey, Index
from sqlalchemy.orm import Mapped, mapped_column
from sqlalchemy.types import TIMESTAMP, String

from app.models.base import UUIDAuditBase, enum_values


class CallStatus(StrEnum):
    RINGING = "ringing"
    ANSWERED = "answered"
    ENDED = "ended"  # they spoke, and one of them hung up
    DECLINED = "declined"
    MISSED = "missed"  # rang out
    CANCELLED = "cancelled"  # the caller gave up while it rang


LIVE_CALL_STATUSES = (CallStatus.RINGING, CallStatus.ANSWERED)


class TripCall(UUIDAuditBase):
    __tablename__ = "trip_calls"

    trip_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("trips.id", ondelete="CASCADE"), nullable=False
    )
    booking_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("bookings.id", ondelete="CASCADE"), nullable=False
    )
    passenger_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    driver_user_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    # One of the two above.
    caller_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    status: Mapped[CallStatus] = mapped_column(
        PgEnum(CallStatus, name="call_status", native_enum=True, values_callable=enum_values),
        nullable=False,
        default=CallStatus.RINGING,
    )
    # Random, so knowing a call's id doesn't name its room.
    room_name: Mapped[str] = mapped_column(String(64), nullable=False, unique=True)
    # When it stops ringing; once answered, when it must end.
    expires_at: Mapped[datetime] = mapped_column(TIMESTAMP(timezone=True), nullable=False)
    answered_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)
    ended_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)

    @property
    def callee_id(self) -> uuid.UUID:
        return self.driver_user_id if self.caller_id == self.passenger_id else self.passenger_id

    __table_args__ = (
        Index("ix_trip_calls_trip_id", "trip_id"),
        Index("ix_trip_calls_booking_id", "booking_id"),
        # Nobody is in two calls at once. Live rows are few, so finding
        # someone's current call reads next to nothing.
        Index(
            "uq_trip_calls_live_passenger",
            "passenger_id",
            unique=True,
            postgresql_where=status.in_(["ringing", "answered"]),
        ),
        Index(
            "uq_trip_calls_live_driver",
            "driver_user_id",
            unique=True,
            postgresql_where=status.in_(["ringing", "answered"]),
        ),
    )

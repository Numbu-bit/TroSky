"""What passengers are waiting for: a seat on a full stretch, or a route
TroSky doesn't run yet."""

from __future__ import annotations

import uuid
from datetime import date, datetime
from enum import StrEnum

from sqlalchemy import CheckConstraint, ForeignKey, Index, text
from sqlalchemy import Enum as PgEnum
from sqlalchemy.orm import Mapped, mapped_column
from sqlalchemy.types import TIMESTAMP, Date, SmallInteger, String

from app.models.base import UUIDAuditBase, enum_values


class WaitingStatus(StrEnum):
    WAITING = "waiting"
    # Told about a seat; ``offer_expires_at`` says until when it is their turn.
    OFFERED = "offered"
    BOOKED = "booked"
    LEFT = "left"
    # The day passed, or they let their turn go by too often.
    EXPIRED = "expired"


ACTIVE_WAITING = (WaitingStatus.WAITING, WaitingStatus.OFFERED)


class RouteRequestStatus(StrEnum):
    OPEN = "open"
    PLANNED = "planned"
    ADDED = "added"
    DECLINED = "declined"


class WaitingListEntry(UUIDAuditBase):
    """Someone waiting for seats between two stops on one day. No seat is
    held for them: when one comes free they are told, in turn."""

    __tablename__ = "waiting_list_entries"

    user_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    origin_stop_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("stops.id", ondelete="CASCADE"), nullable=False
    )
    destination_stop_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("stops.id", ondelete="CASCADE"), nullable=False
    )
    travel_date: Mapped[date] = mapped_column(Date, nullable=False)
    seats: Mapped[int] = mapped_column(SmallInteger, nullable=False)
    # Vehicles reaching the pickup between these two moments of that day.
    wanted_from: Mapped[datetime] = mapped_column(TIMESTAMP(timezone=True), nullable=False)
    wanted_until: Mapped[datetime] = mapped_column(TIMESTAMP(timezone=True), nullable=False)
    status: Mapped[WaitingStatus] = mapped_column(
        PgEnum(WaitingStatus, name="waiting_status", values_callable=enum_values),
        nullable=False,
        default=WaitingStatus.WAITING,
    )
    # Their place in the queue: when they joined, or last let a turn go by.
    queued_at: Mapped[datetime] = mapped_column(TIMESTAMP(timezone=True), nullable=False)
    offered_trip_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("trips.id", ondelete="SET NULL"), nullable=True
    )
    offer_expires_at: Mapped[datetime | None] = mapped_column(
        TIMESTAMP(timezone=True), nullable=True
    )
    offers_missed: Mapped[int] = mapped_column(SmallInteger, nullable=False, default=0)

    __table_args__ = (
        CheckConstraint("seats >= 1", name="seats_positive"),
        CheckConstraint("wanted_from < wanted_until", name="window_in_order"),
        CheckConstraint("origin_stop_id <> destination_stop_id", name="stops_differ"),
        Index(
            "uq_waiting_list_entries_active",
            "user_id",
            "origin_stop_id",
            "destination_stop_id",
            "travel_date",
            unique=True,
            postgresql_where=text("status IN ('waiting', 'offered')"),
        ),
        Index(
            "ix_waiting_list_entries_queue",
            "origin_stop_id",
            "destination_stop_id",
            "travel_date",
            "queued_at",
            postgresql_where=text("status IN ('waiting', 'offered')"),
        ),
        Index(
            "ix_waiting_list_entries_offered_trip_id",
            "offered_trip_id",
            postgresql_where=text("status = 'offered'"),
        ),
    )


class RouteRequest(UUIDAuditBase):
    """A ride someone would take if TroSky ran it, in their own words."""

    __tablename__ = "route_requests"

    user_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    origin_name: Mapped[str] = mapped_column(String(120), nullable=False)
    destination_name: Mapped[str] = mapped_column(String(120), nullable=False)
    # The two names folded, so the same ride asked for twice counts together.
    pair_key: Mapped[str] = mapped_column(String(260), nullable=False)
    note: Mapped[str | None] = mapped_column(String(300), nullable=True)
    status: Mapped[RouteRequestStatus] = mapped_column(
        PgEnum(RouteRequestStatus, name="route_request_status", values_callable=enum_values),
        nullable=False,
        default=RouteRequestStatus.OPEN,
    )

    __table_args__ = (
        Index("uq_route_requests_user_id_pair_key", "user_id", "pair_key", unique=True),
        Index("ix_route_requests_pair_key", "pair_key"),
    )

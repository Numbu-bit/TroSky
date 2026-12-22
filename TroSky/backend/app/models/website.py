"""What the public website (TroSky/website) needs beyond routes and stops.

- ``City``: a place the website lists routes under. Nothing about a city is
  public until staff publish it.
- ``WebsiteEnquiry``: a message sent through one of the website's forms: a
  general question, a vehicle owner who wants to partner with TroSky, or a
  request for TroSky in another city. Drivers sign up in the app, so there is
  no driver kind. Personal data is only what the person typed, plus when they
  agreed to be contacted; no IP address is stored.
"""

from __future__ import annotations

import uuid
from datetime import datetime
from enum import StrEnum

from sqlalchemy import CheckConstraint, ForeignKey, Index, UniqueConstraint
from sqlalchemy.dialects.postgresql import ARRAY
from sqlalchemy.orm import Mapped, mapped_column
from sqlalchemy.types import TIMESTAMP, Boolean, Integer, String, Text

from app.models.base import UUIDAuditBase


class City(UUIDAuditBase):
    __tablename__ = "cities"

    name: Mapped[str] = mapped_column(String(80), nullable=False)
    slug: Mapped[str] = mapped_column(String(80), nullable=False)
    region: Mapped[str] = mapped_column(String(80), nullable=False)
    published: Mapped[bool] = mapped_column(
        Boolean, nullable=False, default=False, server_default="false"
    )

    __table_args__ = (
        UniqueConstraint("name", name="uq_cities_name"),
        UniqueConstraint("slug", name="uq_cities_slug"),
    )


class EnquiryKind(StrEnum):
    GENERAL = "general"
    PARTNER = "partner"
    CITY_REQUEST = "city_request"
    # Someone who wants to drive, while the app is not yet in the stores.
    DRIVER = "driver"
    # Someone who asks, on the website, for their account to be deleted. The
    # team checks it is theirs before doing it.
    ACCOUNT_DELETION = "account_deletion"


class EnquiryAccountType(StrEnum):
    """An account deletion enquiry: which account it is about."""

    PASSENGER = "passenger"
    DRIVER = "driver"
    FLEET_OWNER = "fleet_owner"


class VehicleAccess(StrEnum):
    """A driver enquiry: whether they have a vehicle to drive. Asking promises
    nothing: TroSky has no vehicles of its own; every vehicle is a fleet owner's."""

    OWNS_VEHICLE = "owns_vehicle"
    DRIVES_FOR_OWNER = "drives_for_owner"
    NEEDS_VEHICLE = "needs_vehicle"


class EnquiryStatus(StrEnum):
    NEW = "new"
    IN_PROGRESS = "in_progress"
    CLOSED = "closed"


class WebsiteEnquiry(UUIDAuditBase):
    __tablename__ = "website_enquiries"

    # Quoted by the person when they follow up: "ENQ-" and 8 characters.
    reference: Mapped[str] = mapped_column(String(16), nullable=False)
    kind: Mapped[str] = mapped_column(String(20), nullable=False)
    status: Mapped[str] = mapped_column(
        String(20), nullable=False, default=EnquiryStatus.NEW.value, server_default="new"
    )
    full_name: Mapped[str] = mapped_column(String(150), nullable=False)
    phone_number: Mapped[str | None] = mapped_column(String(20), nullable=True)
    email: Mapped[str | None] = mapped_column(String(254), nullable=True)
    message: Mapped[str | None] = mapped_column(Text, nullable=True)
    # city_request: the city or town asked for.
    city: Mapped[str | None] = mapped_column(String(80), nullable=True)
    # partner: the owner's vehicles and where they run.
    # driver: the vehicle types they drive (may be empty) and where they drive.
    vehicle_count: Mapped[int | None] = mapped_column(Integer, nullable=True)
    vehicle_types: Mapped[list[str]] = mapped_column(
        ARRAY(String(20)), nullable=False, default=list, server_default="{}"
    )
    area: Mapped[str | None] = mapped_column(String(120), nullable=True)
    # driver: whether they have a vehicle to drive (VehicleAccess).
    vehicle_access: Mapped[str | None] = mapped_column(String(20), nullable=True)
    # account_deletion: which account (EnquiryAccountType).
    account_type: Mapped[str | None] = mapped_column(String(20), nullable=True)
    source_page: Mapped[str | None] = mapped_column(String(200), nullable=True)
    consented_at: Mapped[datetime] = mapped_column(TIMESTAMP(timezone=True), nullable=False)
    internal_notes: Mapped[str | None] = mapped_column(Text, nullable=True)
    handled_by: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    handled_at: Mapped[datetime | None] = mapped_column(TIMESTAMP(timezone=True), nullable=True)

    __table_args__ = (
        UniqueConstraint("reference", name="uq_website_enquiries_reference"),
        CheckConstraint(
            "kind IN ('general', 'partner', 'city_request', 'driver', 'account_deletion')",
            name="kind_known",
        ),
        CheckConstraint("status IN ('new', 'in_progress', 'closed')", name="status_known"),
        CheckConstraint("phone_number IS NOT NULL OR email IS NOT NULL", name="has_contact_method"),
        CheckConstraint(
            "vehicle_count IS NULL OR vehicle_count > 0", name="vehicle_count_positive"
        ),
        CheckConstraint(
            "vehicle_access IS NULL OR vehicle_access IN "
            "('owns_vehicle', 'drives_for_owner', 'needs_vehicle')",
            name="vehicle_access_known",
        ),
        CheckConstraint(
            "account_type IS NULL OR account_type IN ('passenger', 'driver', 'fleet_owner')",
            name="account_type_known",
        ),
        Index("ix_website_enquiries_status_created_at", "status", "created_at"),
    )

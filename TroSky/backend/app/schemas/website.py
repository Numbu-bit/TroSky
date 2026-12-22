"""The public website's API (``app.api.v1.website``): the published network,
the website's forms, and the staff screens that run both.

The public shapes match what the website was built against
(``docs/website-api.md``): field names and nesting are a contract, so change
them only together with the website.
"""

from __future__ import annotations

import uuid
from datetime import datetime
from typing import Annotated, Literal

from pydantic import EmailStr, Field, field_validator, model_validator

from app.models.website import EnquiryAccountType, EnquiryKind, EnquiryStatus, VehicleAccess
from app.schemas.common import ApiModel, RequestModel
from app.utilities.phone import normalize_phone_number
from app.utilities.slug import SLUG_PATTERN

# ---------------------------------------------------------------- published network
# Only what the website prints: no fares, no coordinates, no ids.


class CitySummary(ApiModel):
    slug: str
    name: str
    region: str


class CityListItem(CitySummary):
    route_count: int = Field(..., description="Routes the website lists in this city.")


class NetworkStop(ApiModel):
    slug: str
    name: str
    locality: str = Field(
        ..., description="Where the stop is: its address if it has one, else its city."
    )


class NetworkRoute(ApiModel):
    slug: str
    name: str
    city: CitySummary
    origin: NetworkStop
    destination: NetworkStop
    stop_count: int = Field(..., description="Stops the route calls at, both ends included.")


class NetworkRouteDetail(NetworkRoute):
    stops: list[NetworkStop] = Field(..., description="Every stop, in the order the route calls.")


class CityDetail(CitySummary):
    routes: list[NetworkRoute]


class StopRoutes(ApiModel):
    stop: NetworkStop
    routes_from: list[NetworkRoute] = Field(
        ..., description="Listed routes you can board here: the stop is not their last."
    )
    routes_to: list[NetworkRoute] = Field(
        ..., description="Listed routes you can ride to here: the stop is not their first."
    )


# -------------------------------------------------------------------- enquiries
# A site-relative path only, like "/partners". "//host" and "/\host" are
# refused: browsers read them as links to another site.
_SOURCE_PAGE = r"^/([A-Za-z0-9\-._~?=&%#][A-Za-z0-9\-._~/?=&%#]*)?$"

WebsiteVehicleType = Literal["bus", "minibus", "shuttle", "sedan"]


class _Enquiry(RequestModel):
    full_name: str = Field(..., min_length=2, max_length=150)
    phone_number: str | None = Field(
        default=None, max_length=32, description="Any Ghana format; stored as +233..."
    )
    email: EmailStr | None = None
    source_page: str | None = Field(default=None, max_length=200, pattern=_SOURCE_PAGE)
    consent: Literal[True] = Field(..., description="Agreed to be contacted. Must be true.")
    website: str | None = Field(
        default=None,
        max_length=200,
        description="Honeypot: hidden on the website, so only bots fill it. Send it empty.",
    )

    @field_validator("full_name", "source_page", "website", mode="before")
    @classmethod
    def _strip(cls, value: object) -> object:
        return value.strip() if isinstance(value, str) else value

    @field_validator("phone_number", "email", mode="before")
    @classmethod
    def _blank_is_none(cls, value: object) -> object:
        if isinstance(value, str):
            value = value.strip()
            return value or None
        return value

    @field_validator("phone_number")
    @classmethod
    def _phone(cls, value: str | None) -> str | None:
        return normalize_phone_number(value) if value else None

    @field_validator("email")
    @classmethod
    def _email(cls, value: str | None) -> str | None:
        return value.lower() if value else None

    def _needs_a_way_to_reply(self) -> None:
        if not self.phone_number and not self.email:
            raise ValueError("Give a phone number or an email address so we can reply.")


class GeneralEnquiry(_Enquiry):
    kind: Literal["general"]
    message: str = Field(..., min_length=10, max_length=2000)

    @field_validator("message", mode="before")
    @classmethod
    def _strip_message(cls, value: object) -> object:
        return value.strip() if isinstance(value, str) else value

    @model_validator(mode="after")
    def _rules(self) -> GeneralEnquiry:
        self._needs_a_way_to_reply()
        return self


class PartnerEnquiry(_Enquiry):
    kind: Literal["partner"]
    vehicle_count: int = Field(..., ge=1, le=10000, description="How many vehicles they own.")
    vehicle_types: list[WebsiteVehicleType] = Field(..., min_length=1, max_length=4)
    area: str = Field(..., min_length=2, max_length=120, description="Where the vehicles run.")
    message: str | None = Field(default=None, max_length=2000)

    @field_validator("area", "message", mode="before")
    @classmethod
    def _strip_text(cls, value: object) -> object:
        return value.strip() if isinstance(value, str) else value

    @field_validator("vehicle_types")
    @classmethod
    def _each_once(cls, value: list[str]) -> list[str]:
        if len(set(value)) != len(value):
            raise ValueError("List each vehicle type once.")
        return value

    @model_validator(mode="after")
    def _rules(self) -> PartnerEnquiry:
        # The team sets owners up directly, so it needs both.
        if not self.phone_number or not self.email:
            raise ValueError("Give both a phone number and an email address.")
        return self


class CityRequestEnquiry(_Enquiry):
    kind: Literal["city_request"]
    city: str = Field(..., min_length=2, max_length=80, description="The city or town.")

    @field_validator("city", mode="before")
    @classmethod
    def _strip_city(cls, value: object) -> object:
        return value.strip() if isinstance(value, str) else value

    @model_validator(mode="after")
    def _rules(self) -> CityRequestEnquiry:
        self._needs_a_way_to_reply()
        return self


class DriverEnquiry(_Enquiry):
    """Someone who wants to drive. Drivers sign up in the app; until it is in
    the stores, the website collects their details for the team to call."""

    kind: Literal["driver"]
    area: str = Field(..., min_length=2, max_length=120, description="Where they drive.")
    vehicle_access: VehicleAccess = Field(
        ...,
        description="Whether they have a vehicle: their own, a fleet owner's, or none yet.",
    )
    vehicle_types: list[WebsiteVehicleType] = Field(
        default_factory=list, max_length=4, description="What they drive, if they say."
    )
    message: str | None = Field(default=None, max_length=2000)

    @field_validator("area", "message", mode="before")
    @classmethod
    def _strip_text(cls, value: object) -> object:
        return value.strip() if isinstance(value, str) else value

    @field_validator("vehicle_types")
    @classmethod
    def _each_once(cls, value: list[str]) -> list[str]:
        if len(set(value)) != len(value):
            raise ValueError("List each vehicle type once.")
        return value

    @model_validator(mode="after")
    def _rules(self) -> DriverEnquiry:
        # The team calls drivers back to sign them up.
        if not self.phone_number:
            raise ValueError("Give a phone number so the team can call you.")
        return self


class AccountDeletionEnquiry(_Enquiry):
    """Someone asking for their account to be deleted, from the website. It
    deletes nothing: the team checks the account is theirs, then deletes it.
    The app deletes an account at once (``DELETE /users/me``)."""

    kind: Literal["account_deletion"]
    account_type: EnquiryAccountType = Field(
        ..., description="Which account: passenger, driver or fleet_owner."
    )
    message: str | None = Field(default=None, max_length=2000)

    @field_validator("message", mode="before")
    @classmethod
    def _strip_message(cls, value: object) -> object:
        return value.strip() if isinstance(value, str) else value

    @model_validator(mode="after")
    def _rules(self) -> AccountDeletionEnquiry:
        # The account is found by its phone number.
        if not self.phone_number:
            raise ValueError("Give the phone number of the account.")
        return self


EnquiryCreateRequest = Annotated[
    GeneralEnquiry | PartnerEnquiry | CityRequestEnquiry | DriverEnquiry | AccountDeletionEnquiry,
    Field(discriminator="kind"),
]


class EnquiryReceipt(ApiModel):
    received: bool = True
    reference: str = Field(..., description="For the person to quote, e.g. ENQ-7K2M9QXA.")


# ------------------------------------------------------------------ staff screens
class CityCreateRequest(RequestModel):
    name: str = Field(..., min_length=2, max_length=80)
    region: str = Field(..., min_length=2, max_length=80)
    slug: str | None = Field(
        default=None,
        max_length=80,
        pattern=SLUG_PATTERN,
        description="The page address. Made from the name when left out.",
    )
    published: bool = False

    @field_validator("name", "region", mode="before")
    @classmethod
    def _strip(cls, value: object) -> object:
        return value.strip() if isinstance(value, str) else value


class CityUpdateRequest(RequestModel):
    """Fields left out stay as they are. The slug never changes: links to the
    city's page keep working."""

    name: str | None = Field(default=None, min_length=2, max_length=80)
    region: str | None = Field(default=None, min_length=2, max_length=80)
    published: bool | None = None

    @field_validator("name", "region", mode="before")
    @classmethod
    def _strip(cls, value: object) -> object:
        return value.strip() if isinstance(value, str) else value


class CityResponse(ApiModel):
    id: uuid.UUID
    slug: str
    name: str
    region: str
    published: bool
    route_count: int = Field(..., description="Routes listed under this city, published or not.")
    public_route_count: int = Field(..., description="Of those, the ones the website shows now.")
    created_at: datetime


class RouteWebsiteRequest(RequestModel):
    city_id: uuid.UUID | None = Field(
        ..., description="The city to list the route under; null to list it nowhere."
    )
    published: bool = Field(..., description="Show the route on the website. Needs a city.")


class RouteWebsiteResponse(ApiModel):
    route_id: uuid.UUID
    slug: str | None
    city_id: uuid.UUID | None
    published: bool
    is_public: bool = Field(
        ...,
        description="Shown on the website now: published, active, and its city published.",
    )
    url_path: str | None = Field(
        ..., description="The route's page on the website, e.g. /routes/circle-madina."
    )


class WebsiteEnquiryResponse(ApiModel):
    id: uuid.UUID
    reference: str
    kind: EnquiryKind
    status: EnquiryStatus
    full_name: str
    phone_number: str | None
    email: str | None
    message: str | None
    city: str | None
    vehicle_count: int | None
    vehicle_types: list[str]
    area: str | None
    vehicle_access: VehicleAccess | None = Field(
        default=None, description="Driver enquiries: whether they have a vehicle to drive."
    )
    account_type: EnquiryAccountType | None = Field(
        default=None, description="Account deletion enquiries: which account."
    )
    source_page: str | None
    consented_at: datetime
    internal_notes: str | None
    handled_by: uuid.UUID | None
    handled_at: datetime | None
    created_at: datetime


class EnquiryUpdateRequest(RequestModel):
    """Fields left out stay as they are."""

    status: EnquiryStatus | None = None
    internal_notes: str | None = Field(default=None, max_length=4000)

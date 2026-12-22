"""The waiting list and route requests."""

from __future__ import annotations

import uuid
from datetime import date, datetime, time
from typing import Annotated

from pydantic import Field, StringConstraints, model_validator

from app.models.demand import RouteRequestStatus, WaitingStatus
from app.schemas.common import ApiModel, RequestModel

PlaceName = Annotated[str, StringConstraints(strip_whitespace=True, min_length=2, max_length=120)]


class JoinWaitingListRequest(RequestModel):
    origin_stop_id: uuid.UUID
    destination_stop_id: uuid.UUID
    travel_date: date
    departure_after: time | None = Field(
        default=None,
        description="Earliest the vehicle may reach the pickup; the whole day if left out.",
    )
    departure_before: time | None = None
    seats: int = Field(default=1, ge=1, le=10)

    @model_validator(mode="after")
    def _makes_sense(self) -> JoinWaitingListRequest:
        if self.origin_stop_id == self.destination_stop_id:
            raise ValueError("Choose two different stops.")
        for at in (self.departure_after, self.departure_before):
            if at is not None and at.tzinfo is not None:
                raise ValueError("Send times without an offset; they are Ghana time.")
        if (
            self.departure_after is not None
            and self.departure_before is not None
            and self.departure_after >= self.departure_before
        ):
            raise ValueError("departure_after must be before departure_before.")
        return self


class OfferedTripResponse(ApiModel):
    trip_id: uuid.UUID
    route_name: str
    scheduled_departure_at: datetime
    available_seats: int


class WaitingListEntryResponse(ApiModel):
    id: uuid.UUID
    status: WaitingStatus = Field(
        ..., description="offered: a seat is free and it is their turn until offer_expires_at."
    )
    origin_stop_id: uuid.UUID
    origin_stop_name: str
    destination_stop_id: uuid.UUID
    destination_stop_name: str
    travel_date: date
    wanted_from: datetime
    wanted_until: datetime
    seats: int
    people_ahead: int
    offered_trip: OfferedTripResponse | None
    offer_expires_at: datetime | None
    created_at: datetime


class RouteRequestCreateRequest(RequestModel):
    origin_name: PlaceName = Field(..., examples=["Kasoa Toll Booth"])
    destination_name: PlaceName = Field(..., examples=["Tema Community 1"])
    note: Annotated[str, StringConstraints(strip_whitespace=True, max_length=300)] | None = Field(
        default=None, description="When they'd travel, or anything else that helps."
    )


class RouteRequestResponse(ApiModel):
    id: uuid.UUID
    origin_name: str
    destination_name: str
    note: str | None
    status: RouteRequestStatus
    created_at: datetime
    updated_at: datetime


class WaitingGroupResponse(ApiModel):
    origin_stop_id: uuid.UUID
    origin_stop_name: str
    destination_stop_id: uuid.UUID
    destination_stop_name: str
    travel_date: date
    people: int
    seats: int
    waiting_since: datetime


class RouteRequestGroupResponse(ApiModel):
    pair_key: str = Field(..., description="Names the ride in the notes and decision requests.")
    origin_name: str
    destination_name: str
    status: RouteRequestStatus
    people: int
    first_asked_at: datetime
    last_asked_at: datetime


class RouteRequestDecisionRequest(RequestModel):
    pair_key: str = Field(..., min_length=5, max_length=260)
    status: RouteRequestStatus


class RouteRequestDecisionResponse(ApiModel):
    changed: int = Field(..., description="How many people's requests this changed.")

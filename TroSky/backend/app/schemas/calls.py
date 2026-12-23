"""Request/response schemas for calls between a passenger and their driver.

No schema here has a phone number, and none may be added: hiding them is
what these calls are for.
"""

from __future__ import annotations

import uuid
from datetime import datetime
from typing import Literal

from pydantic import Field

from app.models.calls import CallStatus
from app.schemas.common import ApiModel, RequestModel


class StartCallRequest(RequestModel):
    booking_id: uuid.UUID = Field(
        ..., description="Yours, to call its driver; or one on your trip, to call its passenger."
    )


class CallResponse(ApiModel):
    id: uuid.UUID
    trip_id: uuid.UUID
    booking_id: uuid.UUID
    status: CallStatus
    direction: Literal["incoming", "outgoing"]
    other_party: Literal["driver", "passenger"]
    other_party_name: str | None = Field(..., description="Their first name.")
    created_at: datetime
    expires_at: datetime = Field(
        ..., description="When it stops ringing; once answered, when it will be ended."
    )
    answered_at: datetime | None
    ended_at: datetime | None


class CallJoinResponse(CallResponse):
    join_url: str = Field(..., description="The LiveKit server to connect to.")
    join_token: str = Field(..., description="For this person and this call only. Never log it.")


class CurrentCallResponse(ApiModel):
    call: CallResponse | None
    can_be_called: bool = Field(
        ...,
        description=(
            "Whether anyone may ring you now: you have a paid booking, or passengers, on a trip "
            "that is on or about to start. An app holds `/ws/calls` open only while this is true."
        ),
    )

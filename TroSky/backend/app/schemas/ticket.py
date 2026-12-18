"""Request/response schemas for tickets."""

from __future__ import annotations

import uuid
from datetime import datetime

from pydantic import Field, model_validator

from app.models.tickets import TicketStatus
from app.schemas.common import ApiModel, RequestModel


class TicketResponse(ApiModel):
    id: uuid.UUID
    ticket_reference: str
    booking_id: uuid.UUID
    booking_passenger_id: uuid.UUID
    trip_id: uuid.UUID
    status: TicketStatus
    issued_at: datetime
    expires_at: datetime
    validated_at: datetime | None
    qr_token: str


class ValidateTicketRequest(RequestModel):
    """The scanned QR code, or the ticket reference typed in when the code
    can't be scanned (a cracked screen, a failing camera): exactly one."""

    qr_token: str | None = Field(default=None, min_length=1, max_length=512)
    ticket_reference: str | None = Field(
        default=None,
        min_length=4,
        max_length=20,
        description=(
            "As shown under the passenger's QR code, e.g. TKT-7K2M9QXA. Any case, with or "
            "without the TKT- and spaces."
        ),
    )

    @model_validator(mode="after")
    def _exactly_one(self) -> ValidateTicketRequest:
        if (self.qr_token is None) == (self.ticket_reference is None):
            raise ValueError("Send either qr_token or ticket_reference.")
        return self


class BoardWithCodeRequest(RequestModel):
    """The driver's boarding code as scanned, and where the phone is: it
    must be at the vehicle."""

    boarding_code: str = Field(..., min_length=1, max_length=512)
    latitude: float = Field(..., ge=-90, le=90)
    longitude: float = Field(..., ge=-180, le=180)

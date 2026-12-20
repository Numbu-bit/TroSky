"""Ghana Card verification: what the person sees, and the admin's queue."""

from __future__ import annotations

import uuid
from datetime import datetime
from typing import Annotated, Literal

from pydantic import Field, StringConstraints

from app.models.identity import GhanaCardRequestStatus, GhanaCardStatus
from app.schemas.common import ApiModel, RequestModel


class GhanaCardResponse(ApiModel):
    status: GhanaCardStatus
    card_number: str | None = Field(
        description="Masked: GHA-•••••6789-0. Null before a card is sent."
    )
    rejection_reason: str | None
    submitted_at: datetime | None
    verified_at: datetime | None


class GhanaCardRequestResponse(ApiModel):
    """One request in the admin queue."""

    id: uuid.UUID
    user_id: uuid.UUID
    full_name: str | None
    phone_number: str
    card_number: str = Field(description="Masked; the request on its own shows it in full.")
    status: GhanaCardRequestStatus
    submitted_at: datetime
    reviewed_at: datetime | None
    reviewed_by: uuid.UUID | None
    reviewer_name: str | None
    rejection_reason: str | None


class GhanaCardPhotos(ApiModel):
    card_front_url: str | None
    selfie_url: str | None
    expires_at: datetime


class GhanaCardRequestDetailResponse(GhanaCardRequestResponse):
    card_number: str = Field(description="In full, to compare with the card in the photo.")
    account_created_at: datetime
    tries: int = Field(description="How many times this person has sent a card, this one included.")
    verifies_another_account: bool = Field(
        description="The same number already verifies someone else, so approving is refused."
    )
    photos: GhanaCardPhotos | None = Field(description="Null once the photos have been deleted.")


class GhanaCardReviewRequest(RequestModel):
    decision: Literal["approved", "rejected"]
    reason: (
        Annotated[str, StringConstraints(strip_whitespace=True, min_length=3, max_length=500)]
        | None
    ) = Field(default=None, description="Required to reject. The person sees it.")

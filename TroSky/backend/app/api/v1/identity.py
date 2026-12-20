"""The optional Ghana Card check: sending a card and following it
(``/users/me/ghana-card``), and the admin queue that reviews them
(``/admin/ghana-card-verifications``, ``identity:verify``)."""

from __future__ import annotations

import uuid
from typing import Annotated

from fastapi import APIRouter, Depends, File, Form, Query, Request, UploadFile, status

from app.api.auth_dependencies import CurrentPrincipal, get_current_principal
from app.api.common_dependencies import (
    DbSession,
    MalwareScannerDep,
    OptionalIdempotencyKey,
    Pagination,
    StorageProviderDep,
)
from app.api.v1.listing import parse_sort
from app.core.audit import record_view
from app.core.permissions import Permission, require_permissions
from app.core.ratelimit import rate_limit
from app.models.identity import GhanaCardRequestStatus
from app.repositories.ghana_card_repository import GhanaCardRepository, VerificationRow
from app.schemas.common import PaginatedResponse
from app.schemas.identity import (
    GhanaCardPhotos,
    GhanaCardRequestDetailResponse,
    GhanaCardRequestResponse,
    GhanaCardResponse,
    GhanaCardReviewRequest,
)
from app.services.ghana_card_service import GhanaCardService, Photo
from app.utilities.ghana_card import mask_card_number
from app.utilities.query_params import parse_enum_list

router = APIRouter()
admin_router = APIRouter()

_VERIFY = [Depends(require_permissions(Permission.IDENTITY_VERIFY))]


async def _photo(file: UploadFile) -> Photo:
    return Photo(
        data=await file.read(), content_type=file.content_type or "application/octet-stream"
    )


# ------------------------------------------------------------- your own card
@router.get("/me/ghana-card", response_model=GhanaCardResponse)
async def get_my_ghana_card(principal: CurrentPrincipal, db: DbSession) -> GhanaCardResponse:
    """Where your Ghana Card check stands: ``unverified`` (never sent),
    ``pending``, ``verified``, or ``rejected`` with the reason."""
    return GhanaCardResponse.model_validate(await GhanaCardService(db).standing(principal.user_id))


@router.post(
    "/me/ghana-card",
    response_model=GhanaCardResponse,
    status_code=status.HTTP_201_CREATED,
    # Signed in first, so the limit counts the person and not their network:
    # mobile networks put many phones behind one address.
    dependencies=[Depends(get_current_principal), Depends(rate_limit("identity:ghana_card"))],
)
async def send_my_ghana_card(
    principal: CurrentPrincipal,
    db: DbSession,
    storage: StorageProviderDep,
    scanner: MalwareScannerDep,
    idempotency_key: OptionalIdempotencyKey,
    card_number: Annotated[str, Form(description="As printed: GHA-123456789-0.")],
    card_front: Annotated[UploadFile, File(description="A JPEG or PNG, up to 5 MB.")],
    selfie: Annotated[UploadFile, File(description="A JPEG or PNG, up to 5 MB.")],
) -> GhanaCardResponse:
    """Send your card for an admin to check. Optional: nothing requires it.

    409 ``GHANA_CARD_ALREADY_SUBMITTED`` while one waits,
    ``GHANA_CARD_ALREADY_VERIFIED`` once verified and
    ``GHANA_CARD_TOO_MANY_TRIES`` after three in 24 hours; 422 for a bad
    number or photo (``details.param`` says which). Send an
    ``Idempotency-Key`` so a resend after a lost answer isn't a second try."""
    standing = await GhanaCardService(db).submit(
        principal.user_id,
        card_number=card_number,
        card_front=await _photo(card_front),
        selfie=await _photo(selfie),
        idempotency_key=idempotency_key,
        storage=storage,
        scanner=scanner,
    )
    return GhanaCardResponse.model_validate(standing)


# --------------------------------------------------------------- admin queue
def _request(row: VerificationRow) -> GhanaCardRequestResponse:
    request = row.request
    return GhanaCardRequestResponse(
        id=request.id,
        user_id=request.user_id,
        full_name=row.full_name,
        phone_number=row.phone_number,
        card_number=mask_card_number(request.card_number) or "",
        status=request.status,
        submitted_at=request.created_at,
        reviewed_at=request.reviewed_at,
        reviewed_by=request.reviewed_by,
        reviewer_name=row.reviewer_name,
        rejection_reason=request.rejection_reason,
    )


@admin_router.get(
    "/ghana-card-verifications",
    response_model=PaginatedResponse[GhanaCardRequestResponse],
    dependencies=_VERIFY,
)
async def list_ghana_card_verifications(
    db: DbSession,
    pagination: Pagination,
    request_status: Annotated[
        str | None,
        Query(alias="status", description="Comma-separated: pending, approved, rejected."),
    ] = None,
    sort: Annotated[
        str | None, Query(description="submitted_at (oldest first, the default) or -submitted_at.")
    ] = None,
) -> PaginatedResponse[GhanaCardRequestResponse]:
    """Cards sent for checking, the longest waiting first."""
    _, descending = parse_sort(sort, {"submitted_at"}, default="submitted_at")
    rows, total = await GhanaCardRepository(db).list_requests(
        statuses=parse_enum_list(request_status, GhanaCardRequestStatus, param="status"),
        descending=descending,
        limit=pagination.limit,
        offset=pagination.offset,
    )
    return PaginatedResponse(
        items=[_request(row) for row in rows],
        total=total,
        limit=pagination.limit,
        offset=pagination.offset,
    )


@admin_router.get(
    "/ghana-card-verifications/{request_id}",
    response_model=GhanaCardRequestDetailResponse,
    dependencies=_VERIFY,
)
async def get_ghana_card_verification(
    request_id: uuid.UUID, request: Request, db: DbSession, storage: StorageProviderDep
) -> GhanaCardRequestDetailResponse:
    """One request with links to its photos, valid for five minutes. Opening
    it is recorded in the audit log."""
    opened = await GhanaCardService(db).open_request(request_id, storage=storage)
    record_view(
        db.sync_session,
        request,
        action="view_ghana_card_verification",
        entity_type="ghana_card_verifications",
        entity_id=request_id,
    )
    photos = None
    if opened.card_front_url is not None or opened.selfie_url is not None:
        photos = GhanaCardPhotos(
            card_front_url=opened.card_front_url,
            selfie_url=opened.selfie_url,
            expires_at=opened.links_expire_at,
        )
    return GhanaCardRequestDetailResponse(
        **_request(opened.row).model_dump(exclude={"card_number"}),
        card_number=opened.row.request.card_number,
        account_created_at=opened.row.account_created_at,
        tries=opened.tries,
        verifies_another_account=opened.verifies_another_account,
        photos=photos,
    )


@admin_router.post(
    "/ghana-card-verifications/{request_id}/review",
    response_model=GhanaCardRequestResponse,
    dependencies=_VERIFY,
)
async def review_ghana_card_verification(
    request_id: uuid.UUID,
    body: GhanaCardReviewRequest,
    db: DbSession,
    principal: CurrentPrincipal,
    storage: StorageProviderDep,
) -> GhanaCardRequestResponse:
    """Approve the card, which verifies the account, or reject it with a
    reason, which deletes both photos. The person is notified either way.

    403 ``OWN_GHANA_CARD`` for your own; 409 ``GHANA_CARD_ALREADY_REVIEWED``,
    or ``GHANA_CARD_IN_USE`` when the card already verifies someone else."""
    row = await GhanaCardService(db).review(
        request_id,
        reviewer_id=principal.user_id,
        approve=body.decision == "approved",
        reason=body.reason,
        storage=storage,
    )
    return _request(row)

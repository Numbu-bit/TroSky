"""Passenger booking endpoints: create, list, retrieve, cancel.

Every booking is scoped to its owning passenger — ``BookingService``
reports another passenger's booking as ``404`` (never ``403``) so its
existence isn't leaked, unless the caller holds ``bookings:view_any``
(admin review, see ``app.api.v1.admin``).
"""

from __future__ import annotations

import uuid
from datetime import UTC, date, datetime, timedelta
from typing import Annotated

from fastapi import APIRouter, Depends, Query, Request, Response, status

from app.api.dependencies import (
    BookingServiceDep,
    CurrentPrincipal,
    OptionalIdempotencyKey,
    Pagination,
    PaymentServiceDep,
    RatingServiceDep,
    TicketServiceDep,
    get_current_principal,
)
from app.api.payment_dependencies import PaymentMethodServiceDep, ReceiptServiceDep
from app.api.tracking_dependencies import BoardingServiceDep
from app.api.trip_dependencies import TripSearchServiceDep
from app.api.v1.routes import search_result_response
from app.api.v1.shared_trips import TripShareServiceDep, trip_share_url
from app.api.v1.views import booking_responses, payment_source
from app.core.config import get_settings
from app.core.exceptions import NotFoundError
from app.core.permissions import Permission
from app.core.ratelimit import rate_limit
from app.models.bookings import Booking, BookingStatus
from app.schemas.booking import (
    BookingCreateRequest,
    BookingResponse,
    BookingSummaryResponse,
    CancelBookingRequest,
    CashOption,
    PaymentOptionsResponse,
)
from app.schemas.common import PaginatedResponse
from app.schemas.feedback import RateBookingRequest, RatingResponse
from app.schemas.payment import PayBookingRequest, PaymentResponse
from app.schemas.ticket import BoardWithCodeRequest, TicketResponse
from app.schemas.trip import (
    TripSearchResultResponse,
    TripShareLinkRequest,
    TripShareLinkResponse,
)
from app.services.booking_service import BookingService
from app.utilities.query_params import parse_enum_list

router = APIRouter()


async def _booking_response(service: BookingService, booking: Booking) -> BookingResponse:
    [response] = await booking_responses(service, [booking])
    return response


@router.post(
    "",
    response_model=BookingResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("bookings:create"))],
)
async def create_booking(
    body: BookingCreateRequest,
    principal: CurrentPrincipal,
    service: BookingServiceDep,
    idempotency_key: OptionalIdempotencyKey,
) -> BookingResponse:
    """Reserve one or more seats on a trip.

    The booking first waits for the trip's driver (or an admin) to accept it:
    status ``awaiting_acceptance``, with ``expires_at`` the deadline for an
    answer. Unanswered or declined, it is moved to another vehicle from the
    same pickup to the same destination (the passenger is notified) or, with
    none, ends. Once accepted it is ``pending``: pay before the new
    ``expires_at`` (``SEAT_RESERVATION_HOLD_SECONDS``) or the seats are
    released."""
    booking = await service.create_booking(principal.user_id, body, idempotency_key=idempotency_key)
    return await _booking_response(service, booking)


@router.get("", response_model=PaginatedResponse[BookingResponse])
async def list_my_bookings(
    principal: CurrentPrincipal,
    service: BookingServiceDep,
    pagination: Pagination,
    status_filter: Annotated[
        str | None,
        Query(
            alias="status",
            description="Comma-separated booking statuses, e.g. confirmed,completed.",
        ),
    ] = None,
    upcoming: Annotated[
        bool | None,
        Query(
            description=(
                "true: trips still ahead -- departing now or later, or under way "
                "(soonest first). false: trips behind you (most recent first). "
                "Omit for both (newest booking first)."
            )
        ),
    ] = None,
) -> PaginatedResponse[BookingResponse]:
    """Your bookings, each with a short summary of its trip."""
    bookings, total = await service.list_own_bookings(
        principal.user_id,
        statuses=parse_enum_list(status_filter, BookingStatus, param="status"),
        upcoming=upcoming,
        limit=pagination.limit,
        offset=pagination.offset,
    )
    items = await booking_responses(service, bookings)
    return PaginatedResponse(
        items=items, total=total, limit=pagination.limit, offset=pagination.offset
    )


@router.get("/summary", response_model=BookingSummaryResponse)
async def get_booking_summary(
    principal: CurrentPrincipal,
    service: BookingServiceDep,
    month: str | None = Query(
        default=None,
        pattern=r"^\d{4}-(0[1-9]|1[0-2])$",
        description="YYYY-MM. Default: this month.",
        examples=["2026-10"],
    ),
) -> BookingSummaryResponse:
    """The Trip History card: trips taken in a month, what they cost, and
    how much sharing saved."""
    if month is None:
        on = datetime.now(UTC).date()
    else:
        year, number = (int(part) for part in month.split("-"))
        on = date(year, number, 1)
    summary = await service.monthly_summary(principal.user_id, on)
    return BookingSummaryResponse(
        month=f"{summary.month:%Y-%m}",
        currency=summary.currency,
        trips_count=summary.trips_count,
        total_spent=summary.total_spent,
        average_fare=summary.average_fare,
        total_saved=summary.total_saved,
    )


@router.post(
    "/{booking_id}/share",
    response_model=TripShareLinkResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("bookings:share"))],
)
async def share_booking(
    booking_id: uuid.UUID,
    request: Request,
    principal: CurrentPrincipal,
    shares: TripShareServiceDep,
    body: TripShareLinkRequest | None = None,
) -> TripShareLinkResponse:
    """A link anyone can open to follow this trip live, with no TroSky
    account: the vehicle on a map, the stops, and roughly when it reaches
    the passenger's stop. Only the booking's passenger, and only once it is
    paid. It lasts `expires_in_minutes` (default and most: 12 hours) and
    ends sooner when the passenger arrives, the trip ends, the booking is
    cancelled, or the passenger calls `DELETE /bookings/{id}/share`."""
    lasts = None
    if body is not None and body.expires_in_minutes is not None:
        lasts = timedelta(minutes=body.expires_in_minutes)
    token, expires_at = await shares.create_link(principal.user_id, booking_id, lasts=lasts)
    return TripShareLinkResponse(
        url=trip_share_url(request, token), token=token, expires_at=expires_at
    )


@router.delete(
    "/{booking_id}/share",
    status_code=status.HTTP_204_NO_CONTENT,
    response_model=None,
)
async def stop_sharing_booking(
    booking_id: uuid.UUID, principal: CurrentPrincipal, shares: TripShareServiceDep
) -> None:
    """Stop sharing: every link made for this booking so far answers 410
    (`reason: stopped`). A link made afterwards works. The booking's
    passenger only (404 for anyone else)."""
    await shares.stop_links(principal.user_id, booking_id)


@router.get("/{booking_id}/onward-trips", response_model=list[TripSearchResultResponse])
async def list_onward_trips(
    booking_id: uuid.UUID,
    principal: CurrentPrincipal,
    service: BookingServiceDep,
    search: TripSearchServiceDep,
    limit: int = Query(default=10, ge=1, le=50),
) -> list[TripSearchResultResponse]:
    """Vehicles leaving soon from where this booking's ride ended (or will
    end), with a seat free, for carrying on the journey. The passenger is
    sent a notification pointing here when they get off."""
    booking = await service.get_booking(booking_id, requesting_user_id=principal.user_id)
    stop_id = await service.ride_end_stop(booking)
    offers = await search.onward(stop_id, exclude_trip_id=booking.trip_id, limit=limit)
    return [search_result_response(offer) for offer in offers]


@router.get("/{booking_id}", response_model=BookingResponse)
async def get_booking(
    booking_id: uuid.UUID, principal: CurrentPrincipal, service: BookingServiceDep
) -> BookingResponse:
    is_privileged = principal.has_permission(Permission.BOOKINGS_VIEW_ANY)
    booking = await service.get_booking(
        booking_id, requesting_user_id=principal.user_id, is_privileged=is_privileged
    )
    return await _booking_response(service, booking)


@router.get(
    "/{booking_id}/receipt",
    response_class=Response,
    responses={200: {"content": {"application/pdf": {}}, "description": "The receipt, a PDF."}},
    dependencies=[Depends(get_current_principal), Depends(rate_limit("bookings:receipt"))],
)
async def get_booking_receipt(
    booking_id: uuid.UUID, principal: CurrentPrincipal, receipts: ReceiptServiceDep
) -> Response:
    """A numbered PDF receipt for a booking you paid for: the fare, TroSky's
    fee, how it was paid, and what was refunded since. The number stays the
    same however often you ask. 409 ``BOOKING_NOT_PAID`` before payment. Only
    for the passenger who booked (404 for anyone else)."""
    receipt = await receipts.for_booking(booking_id, passenger_id=principal.user_id)
    return Response(
        content=receipt.pdf,
        media_type="application/pdf",
        headers={
            "Content-Disposition": f'attachment; filename="{receipt.filename}"',
            "Cache-Control": "private, no-store",
        },
    )


@router.post("/{booking_id}/cancel", response_model=BookingResponse)
async def cancel_booking(
    booking_id: uuid.UUID,
    body: CancelBookingRequest,
    principal: CurrentPrincipal,
    service: BookingServiceDep,
    payments: PaymentServiceDep,
) -> BookingResponse:
    """Cancels a booking. If the trip hasn't started yet, this is decided
    immediately (refund-eligible if the booking was already paid); once
    boarding/departure has begun it's queued for admin review instead.

    A refund-eligible cancellation only opens a ``RefundRequest`` here —
    actually releasing money still needs a separate admin approval
    (``POST /admin/refund-requests/{id}/approve``), never happens
    automatically as a side effect of the passenger's own cancel call.
    """
    is_privileged = principal.has_permission(Permission.BOOKINGS_VIEW_ANY)
    booking = await service.cancel_booking(
        booking_id,
        requesting_user_id=principal.user_id,
        reason=body.reason,
        is_privileged=is_privileged,
    )
    await payments.create_refund_request_for_cancelled_booking(
        booking, requested_by=principal.user_id
    )
    return await _booking_response(service, booking)


@router.get("/{booking_id}/payment-options", response_model=PaymentOptionsResponse)
async def get_payment_options(
    booking_id: uuid.UUID, principal: CurrentPrincipal, service: PaymentServiceDep
) -> PaymentOptionsResponse:
    """What this booking costs by MoMo, card or wallet (with the discount for
    them) and in cash, and whether cash is on offer for it."""
    options = await service.options(principal.user_id, booking_id)
    refusal = options.cash_refusal
    return PaymentOptionsResponse(
        currency=get_settings().PAYMENTS_DEFAULT_CURRENCY,
        digital_discount=options.digital_discount,
        digital_total=options.total - options.digital_discount,
        cash=CashOption(
            available=refusal is None,
            code=refusal.code if refusal is not None else None,
            reason=refusal.message if refusal is not None else None,
            total=options.total,
        ),
    )


@router.post(
    "/{booking_id}/pay",
    response_model=PaymentResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("payments:initiate"))],
)
async def pay_for_booking(
    booking_id: uuid.UUID,
    body: PayBookingRequest,
    principal: CurrentPrincipal,
    service: PaymentServiceDep,
    methods: PaymentMethodServiceDep,
    idempotency_key: OptionalIdempotencyKey,
) -> PaymentResponse:
    """Initiates payment for a held booking. Wallet payments are debited
    and confirmed synchronously; every other channel returns a
    ``processing`` payment that is later confirmed by that channel's
    webhook (``POST /payments/webhooks/{channel}``) — never by this
    response.

    ``cash`` confirms the booking at once, its payment ``pending`` until the
    driver has the money. 409 with the code in ``GET
    /bookings/{id}/payment-options`` when cash isn't on offer. Every other
    channel is charged ``digital_discount`` less."""
    channel, payer_phone = await payment_source(body, principal.user_id, methods)
    payment = await service.pay_for_booking(
        principal.user_id,
        booking_id,
        channel=channel,
        payer_phone=payer_phone,
        idempotency_key=idempotency_key,
    )
    return PaymentResponse.model_validate(payment)


@router.post(
    "/{booking_id}/board",
    response_model=list[TicketResponse],
    # Principal first, so the limit counts per passenger, not per IP: a
    # crowd at the vehicle often shares one carrier address.
    dependencies=[Depends(get_current_principal), Depends(rate_limit("tickets:board"))],
)
async def board_with_driver_code(
    booking_id: uuid.UUID,
    body: BoardWithCodeRequest,
    principal: CurrentPrincipal,
    boarding: BoardingServiceDep,
    tickets: TicketServiceDep,
) -> list[TicketResponse]:
    """Board by scanning the code on the driver's phone. Every unused ticket
    on this paid booking boards at once. Refused (400
    ``BOARDING_CODE_INVALID``, ``WRONG_VEHICLE``) for a forged, expired or
    other vehicle's code, 422 ``TOO_FAR_FROM_VEHICLE`` away from the
    vehicle, 409 when the booking isn't paid or already boarded, 404 for
    someone else's booking."""
    boarded = await boarding.board(
        booking_id,
        principal.user_id,
        code=body.boarding_code,
        latitude=body.latitude,
        longitude=body.longitude,
    )
    return [
        TicketResponse(
            id=t.id,
            ticket_reference=t.ticket_reference,
            booking_id=t.booking_id,
            booking_passenger_id=t.booking_passenger_id,
            trip_id=t.trip_id,
            status=t.status,
            issued_at=t.issued_at,
            expires_at=t.expires_at,
            validated_at=t.validated_at,
            qr_token=tickets.get_qr_token(t),
        )
        for t in boarded
    ]


@router.get("/{booking_id}/tickets", response_model=list[TicketResponse])
async def list_booking_tickets(
    booking_id: uuid.UUID, principal: CurrentPrincipal, service: TicketServiceDep
) -> list[TicketResponse]:
    """One ticket per booked seat, issued automatically once the booking is
    confirmed (see ``BookingService.confirm_booking``) — empty until then."""
    is_privileged = principal.has_permission(Permission.BOOKINGS_VIEW_ANY)
    tickets = await service.list_tickets_for_booking(
        booking_id, requesting_user_id=principal.user_id, is_privileged=is_privileged
    )
    return [
        TicketResponse(
            id=t.id,
            ticket_reference=t.ticket_reference,
            booking_id=t.booking_id,
            booking_passenger_id=t.booking_passenger_id,
            trip_id=t.trip_id,
            status=t.status,
            issued_at=t.issued_at,
            expires_at=t.expires_at,
            validated_at=t.validated_at,
            qr_token=service.get_qr_token(t),
        )
        for t in tickets
    ]


@router.post(
    "/{booking_id}/rating", response_model=RatingResponse, status_code=status.HTTP_201_CREATED
)
async def rate_booking(
    booking_id: uuid.UUID,
    body: RateBookingRequest,
    principal: CurrentPrincipal,
    service: RatingServiceDep,
) -> RatingResponse:
    """Rates the trip once the booking has completed — see
    ``TripService.end_trip``, the only thing that ever moves a booking to
    ``COMPLETED``. ``score`` is the overall rating; ``safety``,
    ``cleanliness``, ``professionalism`` and ``timeliness`` are optional."""
    rating = await service.rate_booking(
        booking_id,
        passenger_id=principal.user_id,
        score=body.score,
        comment=body.comment,
        categories=body.categories(),
    )
    return RatingResponse.model_validate(rating)


@router.get("/{booking_id}/rating", response_model=RatingResponse)
async def get_booking_rating(
    booking_id: uuid.UUID,
    principal: CurrentPrincipal,
    service: BookingServiceDep,
    ratings: RatingServiceDep,
) -> RatingResponse:
    booking = await service.get_booking(booking_id, requesting_user_id=principal.user_id)
    rating = await ratings.get_rating_for_booking(booking.id)
    if rating is None:
        raise NotFoundError("This booking has not been rated yet.")
    return RatingResponse.model_validate(rating)

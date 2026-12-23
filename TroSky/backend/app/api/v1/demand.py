"""Rides people want and can't have yet: the waiting list for full vehicles,
and requests for routes TroSky doesn't run. The team sees both as totals,
without who asked."""

from __future__ import annotations

import uuid
from typing import Annotated

from fastapi import APIRouter, Depends, Query, status

from app.api.auth_dependencies import get_current_principal
from app.api.common_dependencies import DbSession
from app.api.dependencies import CurrentPrincipal, Pagination
from app.api.trip_dependencies import RouteRequestServiceDep, WaitingListServiceDep
from app.core.permissions import Permission, require_permissions
from app.core.ratelimit import rate_limit
from app.models.demand import RouteRequestStatus
from app.repositories.demand_repository import RouteRequestRepository, WaitingListRepository
from app.schemas.common import PaginatedResponse
from app.schemas.demand import (
    JoinWaitingListRequest,
    OfferedTripResponse,
    RouteRequestCreateRequest,
    RouteRequestDecisionRequest,
    RouteRequestDecisionResponse,
    RouteRequestGroupResponse,
    RouteRequestResponse,
    WaitingGroupResponse,
    WaitingListEntryResponse,
)
from app.services.waiting_list_service import WaitingView

router = APIRouter()
admin_router = APIRouter()

_PLAN = Depends(require_permissions(Permission.ROUTES_MANAGE))
_NOTES_SHOWN = 50


def _entry(view: WaitingView) -> WaitingListEntryResponse:
    entry, trip = view.entry, view.offered_trip
    return WaitingListEntryResponse(
        id=entry.id,
        status=entry.status,
        origin_stop_id=entry.origin_stop_id,
        origin_stop_name=view.origin_stop_name,
        destination_stop_id=entry.destination_stop_id,
        destination_stop_name=view.destination_stop_name,
        travel_date=entry.travel_date,
        wanted_from=entry.wanted_from,
        wanted_until=entry.wanted_until,
        seats=entry.seats,
        people_ahead=view.people_ahead,
        offered_trip=OfferedTripResponse.model_validate(trip) if trip is not None else None,
        offer_expires_at=entry.offer_expires_at,
        created_at=entry.created_at,
    )


@router.post(
    "/waiting-list",
    response_model=WaitingListEntryResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("waiting_list:join"))],
)
async def join_waiting_list(
    body: JoinWaitingListRequest, principal: CurrentPrincipal, waiting: WaitingListServiceDep
) -> WaitingListEntryResponse:
    """Wait for seats on a stretch whose vehicles are full that day. When
    enough come free the person is told, in turn; the seats aren't held.
    409 `SEATS_AVAILABLE` (`details.trip_id`) when a vehicle has room now,
    `ALREADY_WAITING`, `WAITING_LIST_LIMIT`, or `NO_ROUTE` when no route
    joins the stops (offer `POST /route-requests`). 422 `TIME_IS_PAST`,
    `TOO_FAR_AHEAD`."""
    return _entry(await waiting.join(principal.user_id, **body.model_dump()))


@router.get("/waiting-list", response_model=list[WaitingListEntryResponse])
async def list_waiting(
    principal: CurrentPrincipal, waiting: WaitingListServiceDep
) -> list[WaitingListEntryResponse]:
    """The rides the caller is waiting for."""
    return [_entry(view) for view in await waiting.list_own(principal.user_id)]


@router.delete("/waiting-list/{entry_id}", status_code=status.HTTP_204_NO_CONTENT)
async def leave_waiting_list(
    entry_id: uuid.UUID, principal: CurrentPrincipal, waiting: WaitingListServiceDep
) -> None:
    """Stop waiting. Safe to repeat."""
    await waiting.leave(principal.user_id, entry_id)


@router.post(
    "/route-requests",
    response_model=RouteRequestResponse,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("route_requests:ask"))],
)
async def request_route(
    body: RouteRequestCreateRequest, principal: CurrentPrincipal, requests: RouteRequestServiceDep
) -> RouteRequestResponse:
    """Ask for a ride TroSky doesn't run. Asking for the same one again
    updates the note. They are told if it is added."""
    request = await requests.ask(
        principal.user_id,
        origin_name=body.origin_name,
        destination_name=body.destination_name,
        note=body.note or None,
    )
    return RouteRequestResponse.model_validate(request)


@router.get("/route-requests/mine", response_model=list[RouteRequestResponse])
async def list_my_route_requests(
    principal: CurrentPrincipal, requests: RouteRequestServiceDep
) -> list[RouteRequestResponse]:
    return [
        RouteRequestResponse.model_validate(r) for r in await requests.list_own(principal.user_id)
    ]


@admin_router.get(
    "/waiting-list", response_model=PaginatedResponse[WaitingGroupResponse], dependencies=[_PLAN]
)
async def waiting_totals(
    db: DbSession, pagination: Pagination
) -> PaginatedResponse[WaitingGroupResponse]:
    """How many people wait for each stretch and day, most seats first:
    where another vehicle would fill."""
    groups, total = await WaitingListRepository(db).groups(
        limit=pagination.limit, offset=pagination.offset
    )
    return PaginatedResponse(
        items=[WaitingGroupResponse.model_validate(g) for g in groups],
        total=total,
        limit=pagination.limit,
        offset=pagination.offset,
    )


@admin_router.get(
    "/route-requests",
    response_model=PaginatedResponse[RouteRequestGroupResponse],
    dependencies=[_PLAN],
)
async def route_request_totals(
    db: DbSession,
    pagination: Pagination,
    status_filter: Annotated[RouteRequestStatus | None, Query(alias="status")] = None,
) -> PaginatedResponse[RouteRequestGroupResponse]:
    """The rides passengers asked for, by how many people want each."""
    groups, total = await RouteRequestRepository(db).groups(
        status=status_filter, limit=pagination.limit, offset=pagination.offset
    )
    return PaginatedResponse(
        items=[RouteRequestGroupResponse.model_validate(g) for g in groups],
        total=total,
        limit=pagination.limit,
        offset=pagination.offset,
    )


@admin_router.get("/route-requests/notes", response_model=list[str], dependencies=[_PLAN])
async def route_request_notes(
    db: DbSession, pair_key: Annotated[str, Query(min_length=5, max_length=260)]
) -> list[str]:
    """What people wrote when asking for one ride, newest first, unnamed."""
    return await RouteRequestRepository(db).notes(pair_key, limit=_NOTES_SHOWN)


@admin_router.post(
    "/route-requests/decision", response_model=RouteRequestDecisionResponse, dependencies=[_PLAN]
)
async def decide_route_request(
    body: RouteRequestDecisionRequest, requests: RouteRequestServiceDep
) -> RouteRequestDecisionResponse:
    """Set a requested ride's status for everyone who asked. `added` tells
    them it runs now. 404 when nobody asked for it."""
    return RouteRequestDecisionResponse(changed=await requests.decide(body.pair_key, body.status))

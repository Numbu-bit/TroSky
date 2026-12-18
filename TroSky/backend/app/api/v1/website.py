"""The public website's API (TroSky/website): see ``docs/website-api.md``.

``public_router`` needs no account: the published network the website shows,
and its forms. Network answers carry ``Cache-Control: public`` for five
minutes, matching how often the website rebuilds those pages.

``admin_router`` (under ``/admin``) is for staff: cities and publishing need
``routes:manage``; reading and handling form messages needs
``complaints:manage``, like the rest of support's queue.
"""

from __future__ import annotations

import uuid
from typing import Annotated, Any

from fastapi import APIRouter, Depends, Query, Response, status

from app.api.auth_dependencies import CurrentPrincipal
from app.api.common_dependencies import DbSession, Pagination
from app.core.permissions import Permission, require_permissions
from app.core.ratelimit import rate_limit
from app.models.website import EnquiryKind, EnquiryStatus
from app.schemas.common import PaginatedResponse
from app.schemas.website import (
    CityCreateRequest,
    CityDetail,
    CityListItem,
    CityResponse,
    CityUpdateRequest,
    EnquiryCreateRequest,
    EnquiryReceipt,
    EnquiryUpdateRequest,
    NetworkRouteDetail,
    RouteWebsiteRequest,
    RouteWebsiteResponse,
    StopRoutes,
    WebsiteEnquiryResponse,
)
from app.services.website_service import WebsiteService

PUBLIC_CACHE = "public, max-age=300, stale-while-revalidate=600"


def get_website_service(db: DbSession) -> WebsiteService:
    return WebsiteService(db)


WebsiteServiceDep = Annotated[WebsiteService, Depends(get_website_service)]

public_router = APIRouter(tags=["website"])
admin_router = APIRouter(tags=["admin"])

_NETWORK = [Depends(rate_limit("website:network"))]
_NOT_FOUND: dict[int | str, dict[str, Any]] = {
    404: {"description": "Not published, or no such page."}
}
_ROUTES_MANAGE = [Depends(require_permissions(Permission.ROUTES_MANAGE))]
_ENQUIRIES = [Depends(require_permissions(Permission.COMPLAINTS_MANAGE))]


# ---------------------------------------------------------------------------
# Public: the published network
# ---------------------------------------------------------------------------
@public_router.get(
    "/network/cities",
    response_model=list[CityListItem],
    dependencies=_NETWORK,
    summary="Published cities, each with how many routes it lists",
)
async def list_cities(response: Response, service: WebsiteServiceDep) -> list[CityListItem]:
    response.headers["Cache-Control"] = PUBLIC_CACHE
    return await service.list_cities()


@public_router.get(
    "/network/cities/{slug}",
    response_model=CityDetail,
    dependencies=_NETWORK,
    responses=_NOT_FOUND,
    summary="A published city and the routes the website lists in it",
)
async def get_city(slug: str, response: Response, service: WebsiteServiceDep) -> CityDetail:
    city = await service.get_city(slug)
    response.headers["Cache-Control"] = PUBLIC_CACHE
    return city


@public_router.get(
    "/network/routes/{slug}",
    response_model=NetworkRouteDetail,
    dependencies=_NETWORK,
    responses=_NOT_FOUND,
    summary="A published route and its stops, in order",
)
async def get_route(
    slug: str, response: Response, service: WebsiteServiceDep
) -> NetworkRouteDetail:
    route = await service.get_route(slug)
    response.headers["Cache-Control"] = PUBLIC_CACHE
    return route


@public_router.get(
    "/network/stops/{slug}",
    response_model=StopRoutes,
    dependencies=_NETWORK,
    responses=_NOT_FOUND,
    summary="The published routes you can board at, or ride to, a stop",
)
async def get_stop(slug: str, response: Response, service: WebsiteServiceDep) -> StopRoutes:
    stop = await service.get_stop_routes(slug)
    response.headers["Cache-Control"] = PUBLIC_CACHE
    return stop


# ---------------------------------------------------------------------------
# Public: the website's forms
# ---------------------------------------------------------------------------
@public_router.post(
    "/enquiries",
    response_model=EnquiryReceipt,
    status_code=status.HTTP_202_ACCEPTED,
    dependencies=[Depends(rate_limit("website:enquiry"))],
    responses={429: {"description": "Too many messages from this connection."}},
    summary="Send a question, a vehicle owner's enquiry or a city request",
)
async def submit_enquiry(body: EnquiryCreateRequest, service: WebsiteServiceDep) -> EnquiryReceipt:
    """No account needed. ``kind`` picks the fields: ``general`` (a message,
    and a phone number or email), ``partner`` (vehicles, types and area, and
    both a phone number and email) or ``city_request`` (the city, and a phone
    number or email). ``consent`` must be true. ``website`` is a honeypot the
    page keeps hidden and empty."""
    return EnquiryReceipt(reference=await service.submit_enquiry(body))


# ---------------------------------------------------------------------------
# Staff: cities and publishing
# ---------------------------------------------------------------------------
@admin_router.get("/website/cities", response_model=list[CityResponse], dependencies=_ROUTES_MANAGE)
async def admin_list_cities(service: WebsiteServiceDep) -> list[CityResponse]:
    """Every city, published or not, by name."""
    return await service.list_cities_for_staff()


@admin_router.post(
    "/website/cities",
    response_model=CityResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=_ROUTES_MANAGE,
)
async def admin_create_city(body: CityCreateRequest, service: WebsiteServiceDep) -> CityResponse:
    """409 CITY_NAME_TAKEN or CITY_SLUG_TAKEN on a duplicate."""
    return await service.create_city(body)


@admin_router.patch(
    "/website/cities/{city_id}", response_model=CityResponse, dependencies=_ROUTES_MANAGE
)
async def admin_update_city(
    city_id: uuid.UUID, body: CityUpdateRequest, service: WebsiteServiceDep
) -> CityResponse:
    """Rename, change the region, or publish/unpublish. The page address
    stays the same."""
    return await service.update_city(city_id, body)


@admin_router.get(
    "/routes/{route_id}/website", response_model=RouteWebsiteResponse, dependencies=_ROUTES_MANAGE
)
async def admin_get_route_website(
    route_id: uuid.UUID, service: WebsiteServiceDep
) -> RouteWebsiteResponse:
    return await service.route_website(route_id)


@admin_router.put(
    "/routes/{route_id}/website", response_model=RouteWebsiteResponse, dependencies=_ROUTES_MANAGE
)
async def admin_set_route_website(
    route_id: uuid.UUID, body: RouteWebsiteRequest, service: WebsiteServiceDep
) -> RouteWebsiteResponse:
    """List the route under a city and publish or unpublish it. 422
    ROUTE_NEEDS_CITY when publishing without a city; 409 ROUTE_INACTIVE for
    a retired route. ``is_public`` says whether the website shows it now
    (its city must be published too)."""
    return await service.set_route_website(route_id, city_id=body.city_id, published=body.published)


# ---------------------------------------------------------------------------
# Staff: messages from the website's forms
# ---------------------------------------------------------------------------
@admin_router.get(
    "/website/enquiries",
    response_model=PaginatedResponse[WebsiteEnquiryResponse],
    dependencies=_ENQUIRIES,
)
async def admin_list_enquiries(
    service: WebsiteServiceDep,
    pagination: Pagination,
    kind: EnquiryKind | None = None,
    enquiry_status: Annotated[EnquiryStatus | None, Query(alias="status")] = None,
) -> PaginatedResponse[WebsiteEnquiryResponse]:
    """Newest first."""
    rows, total = await service.list_enquiries(
        kind=kind,
        status=enquiry_status.value if enquiry_status else None,
        limit=pagination.limit,
        offset=pagination.offset,
    )
    return PaginatedResponse[WebsiteEnquiryResponse](
        items=[WebsiteEnquiryResponse.model_validate(row) for row in rows],
        total=total,
        limit=pagination.limit,
        offset=pagination.offset,
    )


@admin_router.get(
    "/website/enquiries/{enquiry_id}",
    response_model=WebsiteEnquiryResponse,
    dependencies=_ENQUIRIES,
)
async def admin_get_enquiry(
    enquiry_id: uuid.UUID, service: WebsiteServiceDep
) -> WebsiteEnquiryResponse:
    return WebsiteEnquiryResponse.model_validate(await service.get_enquiry(enquiry_id))


@admin_router.patch(
    "/website/enquiries/{enquiry_id}",
    response_model=WebsiteEnquiryResponse,
    dependencies=_ENQUIRIES,
)
async def admin_update_enquiry(
    enquiry_id: uuid.UUID,
    body: EnquiryUpdateRequest,
    principal: CurrentPrincipal,
    service: WebsiteServiceDep,
) -> WebsiteEnquiryResponse:
    """Change the status (new, in_progress, closed) or the team's notes.
    Records who handled it and when."""
    enquiry = await service.update_enquiry(enquiry_id, body, actor=principal.user_id)
    return WebsiteEnquiryResponse.model_validate(enquiry)

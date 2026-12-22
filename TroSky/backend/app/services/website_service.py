"""The public website (TroSky/website): what it may show of the network, the
messages people send through its forms, and the staff controls for both.

What is public: a route shows on the website while staff have published it,
it is active, and the city it is listed under is published. A stop shows
while a route that shows calls at it. A city shows once published, even
before it has routes ("coming soon" is the website's call). Nothing here
returns a fare, a coordinate or an id: only what the pages print.
"""

from __future__ import annotations

import secrets
import uuid
from datetime import UTC, datetime

from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.admin_events import announce
from app.core.exceptions import ConflictError, NotFoundError, ValidationAppError
from app.core.logging import get_logger
from app.models.routes import Route, Stop
from app.models.website import City, EnquiryKind, WebsiteEnquiry
from app.repositories.website_repository import WebsiteRepository
from app.schemas.website import (
    AccountDeletionEnquiry,
    CityCreateRequest,
    CityDetail,
    CityListItem,
    CityRequestEnquiry,
    CityResponse,
    CitySummary,
    CityUpdateRequest,
    DriverEnquiry,
    EnquiryCreateRequest,
    EnquiryUpdateRequest,
    GeneralEnquiry,
    NetworkRoute,
    NetworkRouteDetail,
    NetworkStop,
    PartnerEnquiry,
    RouteWebsiteResponse,
    StopRoutes,
)
from app.utilities.slug import unique_slug

logger = get_logger(__name__)

# No 0/O or 1/I/L, so a reference reads clearly over the phone.
_REFERENCE_ALPHABET = "23456789ABCDEFGHJKMNPQRSTVWXYZ"


def new_reference() -> str:
    return "ENQ-" + "".join(secrets.choice(_REFERENCE_ALPHABET) for _ in range(8))


def network_stop(stop: Stop) -> NetworkStop:
    return NetworkStop(
        # Every stop on a published route has a slug (``ensure_slugs``); the
        # id only stands in should one ever be missing, so the page still works.
        slug=stop.slug or str(stop.id),
        name=stop.name,
        locality=stop.address or stop.city or stop.region or "",
    )


def city_summary(city: City) -> CitySummary:
    return CitySummary(slug=city.slug, name=city.name, region=city.region)


def network_route(route: Route, city: City, stops: list[Stop]) -> NetworkRoute:
    origin = stops[0] if stops else None
    destination = stops[-1] if stops else None
    if origin is None or destination is None:  # pragma: no cover - a route has two ends
        raise NotFoundError("Route not found.")
    return NetworkRoute(
        slug=route.slug or str(route.id),
        name=route.name,
        city=city_summary(city),
        origin=network_stop(origin),
        destination=network_stop(destination),
        stop_count=len(stops),
    )


class WebsiteService:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session
        self._repo = WebsiteRepository(session)

    # ======================================================== public: network
    async def list_cities(self) -> list[CityListItem]:
        return [
            CityListItem(**city_summary(city).model_dump(), route_count=count)
            for city, count in await self._repo.published_cities_with_counts()
        ]

    async def get_city(self, slug: str) -> CityDetail:
        city = await self._repo.get_published_city(slug)
        if city is None:
            raise NotFoundError("City not found.")
        routes = [route for route, _ in await self._repo.public_routes(city_id=city.id)]
        stops = await self._repo.stops_in_order(routes)
        return CityDetail(
            **city_summary(city).model_dump(),
            routes=[network_route(route, city, stops.get(route.id, [])) for route in routes],
        )

    async def get_route(self, slug: str) -> NetworkRouteDetail:
        found = await self._repo.public_routes(slug=slug)
        if not found:
            raise NotFoundError("Route not found.")
        route, city = found[0]
        stops = (await self._repo.stops_in_order([route])).get(route.id, [])
        return NetworkRouteDetail(
            **network_route(route, city, stops).model_dump(),
            stops=[network_stop(stop) for stop in stops],
        )

    async def get_stop_routes(self, slug: str) -> StopRoutes:
        """Routes from and to a stop. A stop no listed route calls at answers
        404, like a stop that does not exist: unpublished places stay private."""
        stop = await self._repo.stop_by_slug(slug)
        if stop is None:
            raise NotFoundError("Stop not found.")
        found = await self._repo.public_routes(calling_at=stop.id)
        if not found:
            raise NotFoundError("Stop not found.")
        stops = await self._repo.stops_in_order([route for route, _ in found])
        routes_from: list[NetworkRoute] = []
        routes_to: list[NetworkRoute] = []
        for route, city in found:
            ordered = stops.get(route.id, [])
            if not ordered:
                continue
            shown = network_route(route, city, ordered)
            if ordered[-1].id != stop.id:
                routes_from.append(shown)
            if ordered[0].id != stop.id:
                routes_to.append(shown)
        return StopRoutes(stop=network_stop(stop), routes_from=routes_from, routes_to=routes_to)

    # ====================================================== public: enquiries
    async def submit_enquiry(self, body: EnquiryCreateRequest) -> str:
        """Store the message and return its reference. A filled-in honeypot
        gets a reference too, so a bot learns nothing, but nothing is kept."""
        if body.website:
            logger.warning("website_enquiry_honeypot", kind=body.kind)
            return new_reference()

        enquiry = WebsiteEnquiry(
            kind=body.kind,
            full_name=body.full_name,
            phone_number=body.phone_number,
            email=body.email,
            source_page=body.source_page,
            consented_at=datetime.now(UTC),
            vehicle_types=[],
        )
        if isinstance(body, GeneralEnquiry):
            enquiry.message = body.message
        elif isinstance(body, PartnerEnquiry):
            enquiry.vehicle_count = body.vehicle_count
            enquiry.vehicle_types = list(body.vehicle_types)
            enquiry.area = body.area
            enquiry.message = body.message
        elif isinstance(body, CityRequestEnquiry):
            enquiry.city = body.city
        elif isinstance(body, DriverEnquiry):
            enquiry.vehicle_types = list(body.vehicle_types)
            enquiry.area = body.area
            enquiry.vehicle_access = body.vehicle_access.value
            enquiry.message = body.message
        elif isinstance(body, AccountDeletionEnquiry):
            enquiry.account_type = body.account_type.value
            enquiry.message = body.message

        for _ in range(5):
            enquiry.reference = new_reference()
            if not await self._repo.reference_taken(enquiry.reference):
                break
        await self._repo.add_enquiry(enquiry)

        logger.info("website_enquiry_received", reference=enquiry.reference, kind=enquiry.kind)
        # No name or contact details in the event: the stream is a log, and
        # the dashboard fetches the enquiry itself.
        announce(
            self._session,
            "enquiry.received",
            enquiry_id=enquiry.id,
            reference=enquiry.reference,
            kind=enquiry.kind,
        )
        return enquiry.reference

    # ============================================================ staff: cities
    async def list_cities_for_staff(self) -> list[CityResponse]:
        return [
            self._city_response(city, listed, shown)
            for city, listed, shown in await self._repo.all_cities_with_counts()
        ]

    async def create_city(self, body: CityCreateRequest) -> CityResponse:
        if await self._repo.city_name_taken(body.name):
            raise ConflictError("There is already a city with this name.", code="CITY_NAME_TAKEN")
        if body.slug is not None:
            if await self._repo.city_slug_taken(body.slug):
                raise ConflictError(
                    "Another city already uses this page address.", code="CITY_SLUG_TAKEN"
                )
            slug = body.slug
        else:
            slug = await unique_slug(
                [body.name, f"{body.name} {body.region}"], self._repo.city_slug_taken, max_length=80
            )
        city = City(name=body.name, slug=slug, region=body.region, published=body.published)
        self._session.add(city)
        await self._flush_or_conflict("There is already a city with this name.", "CITY_NAME_TAKEN")
        logger.info("website_city_created", city_id=str(city.id), published=city.published)
        return self._city_response(city, 0, 0)

    async def update_city(self, city_id: uuid.UUID, body: CityUpdateRequest) -> CityResponse:
        city = await self._repo.get_city(city_id)
        if city is None:
            raise NotFoundError("City not found.")
        if body.name is not None:
            if await self._repo.city_name_taken(body.name, other_than=city.id):
                raise ConflictError(
                    "There is already a city with this name.", code="CITY_NAME_TAKEN"
                )
            city.name = body.name
        if body.region is not None:
            city.region = body.region
        if body.published is not None:
            city.published = body.published
        await self._flush_or_conflict("There is already a city with this name.", "CITY_NAME_TAKEN")
        logger.info("website_city_updated", city_id=str(city.id), published=city.published)
        for listed_city, listed, shown in await self._repo.all_cities_with_counts():
            if listed_city.id == city.id:
                return self._city_response(city, listed, shown)
        return self._city_response(city, 0, 0)  # pragma: no cover - the city exists

    @staticmethod
    def _city_response(city: City, listed: int, shown: int) -> CityResponse:
        return CityResponse(
            id=city.id,
            slug=city.slug,
            name=city.name,
            region=city.region,
            published=city.published,
            route_count=listed,
            public_route_count=shown,
            created_at=city.created_at,
        )

    # ============================================================ staff: routes
    async def route_website(self, route_id: uuid.UUID) -> RouteWebsiteResponse:
        route = await self._repo.get_route(route_id)
        if route is None:
            raise NotFoundError("Route not found.")
        city = await self._repo.get_city(route.website_city_id) if route.website_city_id else None
        return self._route_response(route, city)

    async def set_route_website(
        self, route_id: uuid.UUID, *, city_id: uuid.UUID | None, published: bool
    ) -> RouteWebsiteResponse:
        """List a route under a city and publish or unpublish it. Publishing
        gives the route and its stops their page addresses if they lack one."""
        route = await self._repo.get_route(route_id)
        if route is None:
            raise NotFoundError("Route not found.")
        city: City | None = None
        if city_id is not None:
            city = await self._repo.get_city(city_id)
            if city is None:
                raise NotFoundError("City not found.")
        if published and city is None:
            raise ValidationAppError(
                "Choose the city to list this route under before publishing it.",
                code="ROUTE_NEEDS_CITY",
            )
        if published and not route.is_active:
            raise ConflictError(
                "This route has been retired, so it cannot go on the website.",
                code="ROUTE_INACTIVE",
            )
        if published:
            await self.ensure_slugs(route)
        route.website_city_id = city.id if city is not None else None
        route.website_published = published
        await self._session.flush()
        logger.info(
            "website_route_set",
            route_id=str(route.id),
            city_id=str(route.website_city_id) if route.website_city_id else None,
            published=published,
        )
        return self._route_response(route, city)

    async def ensure_slugs(self, route: Route) -> None:
        """Give the route, and every stop it calls at, a page address if it
        has none (rows made outside ``RouteService`` start without)."""
        if route.slug is None:
            route.slug = await allocate_route_slug(self._repo, route.name)
            await self._session.flush()
        stops = (await self._repo.stops_in_order([route])).get(route.id, [])
        for stop in stops:
            if stop.slug is None:
                stop.slug = await allocate_stop_slug(self._repo, stop.name, stop.city)
                await self._session.flush()

    @staticmethod
    def _route_response(route: Route, city: City | None) -> RouteWebsiteResponse:
        is_public = bool(
            route.website_published and route.is_active and city is not None and city.published
        )
        return RouteWebsiteResponse(
            route_id=route.id,
            slug=route.slug,
            city_id=route.website_city_id,
            published=route.website_published,
            is_public=is_public,
            url_path=f"/routes/{route.slug}" if route.slug else None,
        )

    # ========================================================= staff: enquiries
    async def list_enquiries(
        self,
        *,
        kind: EnquiryKind | None,
        status: str | None,
        limit: int,
        offset: int,
    ) -> tuple[list[WebsiteEnquiry], int]:
        return await self._repo.list_enquiries(
            kind=kind.value if kind else None, status=status, limit=limit, offset=offset
        )

    async def get_enquiry(self, enquiry_id: uuid.UUID) -> WebsiteEnquiry:
        enquiry = await self._repo.get_enquiry(enquiry_id)
        if enquiry is None:
            raise NotFoundError("Enquiry not found.")
        return enquiry

    async def update_enquiry(
        self, enquiry_id: uuid.UUID, body: EnquiryUpdateRequest, *, actor: uuid.UUID
    ) -> WebsiteEnquiry:
        enquiry = await self.get_enquiry(enquiry_id)
        if body.status is not None:
            enquiry.status = body.status.value
        if body.internal_notes is not None:
            enquiry.internal_notes = body.internal_notes
        enquiry.handled_by = actor
        enquiry.handled_at = datetime.now(UTC)
        await self._session.flush()
        logger.info("website_enquiry_updated", reference=enquiry.reference, status=enquiry.status)
        return enquiry

    async def _flush_or_conflict(self, message: str, code: str) -> None:
        try:
            async with self._session.begin_nested():
                await self._session.flush()
        except IntegrityError as exc:
            raise ConflictError(message, code=code) from exc


async def allocate_stop_slug(repo: WebsiteRepository, name: str, city: str | None) -> str:
    """A free page address for a stop: its name, then name and city (two
    "Main Station"s in two cities), then numbered."""
    return await unique_slug([name, f"{name} {city}" if city else ""], repo.stop_slug_taken)


async def allocate_route_slug(repo: WebsiteRepository, name: str) -> str:
    return await unique_slug([name], repo.route_slug_taken)

"""Database access for the public website: cities, what is published, and
website enquiries."""

from __future__ import annotations

import uuid
from collections.abc import Collection
from datetime import datetime

from sqlalchemy import ColumnElement, and_, delete, func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.routes import Route, RouteStop, Stop
from app.models.website import City, EnquiryStatus, WebsiteEnquiry


def public_route() -> ColumnElement[bool]:
    """A route the website shows: published by staff, still active, and
    listed under a published city. Use with a join to ``City`` on
    ``Route.website_city_id``."""
    return and_(
        Route.website_published.is_(True),
        Route.is_active.is_(True),
        City.published.is_(True),
    )


class WebsiteRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    # ------------------------------------------------------------- cities
    async def published_cities_with_counts(self) -> list[tuple[City, int]]:
        """Published cities, by name, each with how many routes it shows."""
        counts = (
            select(Route.website_city_id.label("city_id"), func.count(Route.id).label("n"))
            .join(City, City.id == Route.website_city_id)
            .where(public_route())
            .group_by(Route.website_city_id)
            .subquery()
        )
        result = await self._session.execute(
            select(City, func.coalesce(counts.c.n, 0))
            .outerjoin(counts, counts.c.city_id == City.id)
            .where(City.published.is_(True))
            .order_by(City.name)
        )
        return [(city, int(n)) for city, n in result.all()]

    async def all_cities_with_counts(self) -> list[tuple[City, int, int]]:
        """Every city, by name, with its listed routes and how many of those
        the website shows now."""
        result = await self._session.execute(
            select(
                City,
                func.count(Route.id),
                func.count(Route.id).filter(
                    Route.website_published.is_(True), Route.is_active.is_(True)
                ),
            )
            .outerjoin(Route, Route.website_city_id == City.id)
            .group_by(City.id)
            .order_by(City.name)
        )
        return [
            (city, int(listed), int(shown) if city.published else 0)
            for city, listed, shown in result.all()
        ]

    async def get_city(self, city_id: uuid.UUID) -> City | None:
        return await self._session.get(City, city_id)

    async def get_published_city(self, slug: str) -> City | None:
        result = await self._session.execute(
            select(City).where(City.slug == slug, City.published.is_(True))
        )
        return result.scalar_one_or_none()

    async def city_slug_taken(self, slug: str) -> bool:
        result = await self._session.execute(select(City.id).where(City.slug == slug))
        return result.first() is not None

    async def city_name_taken(self, name: str, *, other_than: uuid.UUID | None = None) -> bool:
        stmt = select(City.id).where(func.lower(City.name) == name.lower())
        if other_than is not None:
            stmt = stmt.where(City.id != other_than)
        return (await self._session.execute(stmt)).first() is not None

    # ------------------------------------------------------------- routes
    async def public_routes(
        self,
        *,
        city_id: uuid.UUID | None = None,
        slug: str | None = None,
        calling_at: uuid.UUID | None = None,
    ) -> list[tuple[Route, City]]:
        """Routes the website shows, by name, each with its city."""
        stmt = (
            select(Route, City)
            .join(City, City.id == Route.website_city_id)
            .where(public_route())
            .order_by(Route.name)
        )
        if city_id is not None:
            stmt = stmt.where(Route.website_city_id == city_id)
        if slug is not None:
            stmt = stmt.where(Route.slug == slug)
        if calling_at is not None:
            stmt = stmt.where(
                or_(
                    Route.origin_stop_id == calling_at,
                    Route.destination_stop_id == calling_at,
                    Route.id.in_(select(RouteStop.route_id).where(RouteStop.stop_id == calling_at)),
                )
            )
        result = await self._session.execute(stmt)
        return list(result.tuples().all())

    async def stops_in_order(self, routes: Collection[Route]) -> dict[uuid.UUID, list[Stop]]:
        """Each route's stops in the order it calls at them, in two queries
        for any number of routes. A route with no ``route_stops`` rows still
        runs from its origin to its destination (as search and booking treat
        it), so it gets those two."""
        if not routes:
            return {}
        route_ids = [route.id for route in routes]
        rows = await self._session.execute(
            select(RouteStop.route_id, Stop)
            .join(Stop, Stop.id == RouteStop.stop_id)
            .where(RouteStop.route_id.in_(route_ids))
            .order_by(RouteStop.route_id, RouteStop.sequence_number)
        )
        ordered: dict[uuid.UUID, list[Stop]] = {}
        for route_id, stop in rows.all():
            ordered.setdefault(route_id, []).append(stop)

        bare = [route for route in routes if route.id not in ordered]
        if bare:
            end_ids = {
                stop_id for r in bare for stop_id in (r.origin_stop_id, r.destination_stop_id)
            }
            ends = await self._session.execute(select(Stop).where(Stop.id.in_(end_ids)))
            by_id = {stop.id: stop for stop in ends.scalars().all()}
            for route in bare:
                ordered[route.id] = [
                    by_id[stop_id]
                    for stop_id in (route.origin_stop_id, route.destination_stop_id)
                    if stop_id in by_id
                ]
        return ordered

    async def get_route(self, route_id: uuid.UUID) -> Route | None:
        """Any route, active or not (staff may unpublish a retired one)."""
        return await self._session.get(Route, route_id)

    async def route_slug_taken(self, slug: str) -> bool:
        result = await self._session.execute(select(Route.id).where(Route.slug == slug))
        return result.first() is not None

    # -------------------------------------------------------------- stops
    async def stop_by_slug(self, slug: str) -> Stop | None:
        result = await self._session.execute(select(Stop).where(Stop.slug == slug))
        return result.scalar_one_or_none()

    async def stop_slug_taken(self, slug: str) -> bool:
        result = await self._session.execute(select(Stop.id).where(Stop.slug == slug))
        return result.first() is not None

    # ---------------------------------------------------------- enquiries
    async def add_enquiry(self, enquiry: WebsiteEnquiry) -> None:
        self._session.add(enquiry)
        await self._session.flush()

    async def reference_taken(self, reference: str) -> bool:
        result = await self._session.execute(
            select(WebsiteEnquiry.id).where(WebsiteEnquiry.reference == reference)
        )
        return result.first() is not None

    async def list_enquiries(
        self, *, kind: str | None, status: str | None, limit: int, offset: int
    ) -> tuple[list[WebsiteEnquiry], int]:
        """Newest first."""
        conditions = []
        if kind is not None:
            conditions.append(WebsiteEnquiry.kind == kind)
        if status is not None:
            conditions.append(WebsiteEnquiry.status == status)
        total = (
            await self._session.execute(
                select(func.count()).select_from(WebsiteEnquiry).where(*conditions)
            )
        ).scalar_one()
        rows = await self._session.execute(
            select(WebsiteEnquiry)
            .where(*conditions)
            .order_by(WebsiteEnquiry.created_at.desc(), WebsiteEnquiry.id)
            .limit(limit)
            .offset(offset)
        )
        return list(rows.scalars().all()), int(total)

    async def get_enquiry(self, enquiry_id: uuid.UUID) -> WebsiteEnquiry | None:
        return await self._session.get(WebsiteEnquiry, enquiry_id)

    async def delete_closed_enquiries(self, *, handled_before: datetime, limit: int) -> int:
        """Delete up to ``limit`` closed enquiries last handled before
        ``handled_before``; the number deleted."""
        last_handled = func.coalesce(WebsiteEnquiry.handled_at, WebsiteEnquiry.created_at)
        batch = (
            select(WebsiteEnquiry.id)
            .where(
                WebsiteEnquiry.status == EnquiryStatus.CLOSED.value,
                last_handled < handled_before,
            )
            .limit(limit)
            .scalar_subquery()
        )
        result = await self._session.execute(
            delete(WebsiteEnquiry).where(WebsiteEnquiry.id.in_(batch))
        )
        return int(getattr(result, "rowcount", 0) or 0)

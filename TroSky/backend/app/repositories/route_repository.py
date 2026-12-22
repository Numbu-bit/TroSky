"""Database access for stops, routes, route stops, and route schedules."""

from __future__ import annotations

import uuid
from collections.abc import Collection, Sequence
from datetime import time
from decimal import Decimal

from sqlalchemy import ColumnElement, exists, func, literal, or_, select, union_all, update
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.sql.selectable import Subquery

from app.models.routes import DayOfWeek, Route, RouteSchedule, RouteStop, Stop
from app.utilities.geo import latlng_to_wkt

# Sits after any real sequence number, so a route's destination always
# orders last even when it is missing from route_stops.
_LAST_POSITION = 2_147_483_647


def route_stop_positions() -> Subquery:
    """Every stop a route serves, with its order along the route.

    Routes created through the admin API list origin, intermediates and
    destination in ``route_stops``; routes inserted directly may carry only
    their endpoints on ``routes``. Taking the union of both makes the order
    well defined either way. A stop appearing twice (origin at -1 and again
    at sequence 0) is harmless, because callers only ask whether *some*
    valid ordering exists.
    """
    first = select(
        Route.id.label("route_id"),
        Route.origin_stop_id.label("stop_id"),
        literal(-1).label("position"),
    )
    middle = select(
        RouteStop.route_id.label("route_id"),
        RouteStop.stop_id.label("stop_id"),
        RouteStop.sequence_number.label("position"),
    )
    last = select(
        Route.id.label("route_id"),
        Route.destination_stop_id.label("stop_id"),
        literal(_LAST_POSITION).label("position"),
    )
    return union_all(first, middle, last).subquery("route_stop_positions")


def _escape_like(text: str) -> str:
    """``text`` matched literally inside a LIKE pattern (escape ``\\``)."""
    return text.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")


def _visible(served_only: bool) -> list[ColumnElement[bool]]:
    """Active stops; with ``served_only``, only those an active route stops
    at. A stop no route uses has no trips: passengers would only find an
    empty result there."""
    conditions: list[ColumnElement[bool]] = [Stop.is_active.is_(True)]
    if served_only:
        conditions.append(
            or_(
                exists(
                    select(RouteStop.id)
                    .join(Route, Route.id == RouteStop.route_id)
                    .where(RouteStop.stop_id == Stop.id, Route.is_active.is_(True))
                ),
                exists(
                    select(Route.id).where(
                        Route.is_active.is_(True),
                        or_(Route.origin_stop_id == Stop.id, Route.destination_stop_id == Stop.id),
                    )
                ),
            )
        )
    return conditions


class StopRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def get_by_id(self, stop_id: uuid.UUID) -> Stop | None:
        result = await self._session.execute(
            select(Stop).where(Stop.id == stop_id, Stop.is_active.is_(True))
        )
        return result.scalar_one_or_none()

    async def list_all(
        self, *, limit: int, offset: int, served_only: bool = False
    ) -> tuple[list[Stop], int]:
        """Active stops by name. ``served_only``: only stops an active route
        uses, as passengers see them."""
        conditions = _visible(served_only)
        total = (
            await self._session.execute(select(func.count(Stop.id)).where(*conditions))
        ).scalar_one()
        result = await self._session.execute(
            select(Stop).where(*conditions).order_by(Stop.name).limit(limit).offset(offset)
        )
        return list(result.scalars().all()), int(total)

    async def list_by_ids(self, stop_ids: Collection[uuid.UUID]) -> dict[uuid.UUID, Stop]:
        """Stops by id, active or not."""
        if not stop_ids:
            return {}
        result = await self._session.execute(select(Stop).where(Stop.id.in_(list(stop_ids))))
        return {stop.id: stop for stop in result.scalars().all()}

    async def names_by_ids(self, stop_ids: Collection[uuid.UUID]) -> dict[uuid.UUID, str]:
        """Stop names, including deactivated stops (history still names them)."""
        if not stop_ids:
            return {}
        result = await self._session.execute(
            select(Stop.id, Stop.name).where(Stop.id.in_(list(stop_ids)))
        )
        return {row.id: row.name for row in result.all()}

    async def on_one_route(self, origin_id: uuid.UUID, destination_id: uuid.UUID) -> bool:
        """Whether an active route passes the first stop and then the second."""
        positions = route_stop_positions()
        board, alight = positions.alias("board"), positions.alias("alight")
        found = await self._session.scalar(
            select(Route.id)
            .join(board, board.c.route_id == Route.id)
            .join(alight, alight.c.route_id == Route.id)
            .where(
                Route.is_active.is_(True),
                board.c.stop_id == origin_id,
                alight.c.stop_id == destination_id,
                board.c.position < alight.c.position,
            )
            .limit(1)
        )
        return found is not None

    async def search_by_name(
        self, query: str, *, limit: int = 20, served_only: bool = False
    ) -> list[Stop]:
        """Stops whose name or another name of theirs contains ``query``,
        names that start with it first."""
        pattern = f"%{_escape_like(query)}%"
        other_names = func.array_to_string(Stop.other_names, " | ")
        starts = Stop.name.ilike(f"{_escape_like(query)}%", escape="\\")
        result = await self._session.execute(
            select(Stop)
            .where(
                *_visible(served_only),
                or_(
                    Stop.name.ilike(pattern, escape="\\"),
                    other_names.ilike(pattern, escape="\\"),
                ),
            )
            .order_by(starts.desc(), Stop.name)
            .limit(limit)
        )
        return list(result.scalars().all())

    async def find_nearby(
        self,
        *,
        latitude: float,
        longitude: float,
        radius_m: int,
        limit: int,
        stop_ids: Collection[uuid.UUID] | None = None,
        served_only: bool = False,
    ) -> list[tuple[Stop, float]]:
        """Active stops within ``radius_m`` metres, nearest first.

        ``ST_DWithin`` on the geography column uses the ``ix_stops_location``
        GIST index, so this stays cheap however many stops exist. Distances
        are true metres along the earth's surface, not planar degrees.
        ``stop_ids`` restricts the candidates, e.g. to one route's stops;
        ``served_only`` to stops an active route uses.
        """
        point = func.ST_GeogFromText(latlng_to_wkt(latitude, longitude))
        distance = func.ST_Distance(Stop.location, point).label("distance_m")
        stmt = (
            select(Stop, distance)
            .where(*_visible(served_only), func.ST_DWithin(Stop.location, point, radius_m))
            .order_by(distance)
            .limit(limit)
        )
        if stop_ids is not None:
            stmt = stmt.where(Stop.id.in_(list(stop_ids)))
        rows = (await self._session.execute(stmt)).all()
        return [(row[0], float(row[1])) for row in rows]

    async def create(
        self,
        *,
        name: str,
        code: str | None,
        latitude: float,
        longitude: float,
        address: str | None,
        city: str | None,
        region: str | None,
        slug: str | None = None,
        other_names: Sequence[str] = (),
    ) -> Stop:
        stop = Stop(
            name=name,
            code=code,
            location=latlng_to_wkt(latitude, longitude),
            address=address,
            city=city,
            region=region,
            slug=slug,
            other_names=list(other_names),
        )
        self._session.add(stop)
        await self._session.flush()
        return stop


class RouteRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def get_by_id(self, route_id: uuid.UUID) -> Route | None:
        result = await self._session.execute(
            select(Route).where(Route.id == route_id, Route.is_active.is_(True))
        )
        return result.scalar_one_or_none()

    async def list_all(self, *, limit: int, offset: int) -> tuple[list[Route], int]:
        count_result = await self._session.execute(
            select(Route.id).where(Route.is_active.is_(True))
        )
        total = len(count_result.scalars().all())
        result = await self._session.execute(
            select(Route)
            .where(Route.is_active.is_(True))
            .order_by(Route.name)
            .limit(limit)
            .offset(offset)
        )
        return list(result.scalars().all()), total

    async def search_by_stops(
        self, *, origin_stop_id: uuid.UUID, destination_stop_id: uuid.UUID
    ) -> list[Route]:
        result = await self._session.execute(
            select(Route).where(
                Route.origin_stop_id == origin_stop_id,
                Route.destination_stop_id == destination_stop_id,
                Route.is_active.is_(True),
            )
        )
        return list(result.scalars().all())

    async def create(
        self,
        *,
        name: str,
        origin_stop_id: uuid.UUID,
        destination_stop_id: uuid.UUID,
        distance_km: Decimal | None,
        estimated_duration_minutes: int | None,
        created_by: uuid.UUID | None,
        slug: str | None = None,
    ) -> Route:
        route = Route(
            name=name,
            origin_stop_id=origin_stop_id,
            destination_stop_id=destination_stop_id,
            distance_km=distance_km,
            estimated_duration_minutes=estimated_duration_minutes,
            created_by=created_by,
            slug=slug,
        )
        self._session.add(route)
        await self._session.flush()
        return route

    async def add_route_stop(
        self,
        *,
        route_id: uuid.UUID,
        stop_id: uuid.UUID,
        sequence_number: int,
        distance_from_origin_km: Decimal | None,
        estimated_offset_minutes: int | None,
    ) -> RouteStop:
        route_stop = RouteStop(
            route_id=route_id,
            stop_id=stop_id,
            sequence_number=sequence_number,
            distance_from_origin_km=distance_from_origin_km,
            estimated_offset_minutes=estimated_offset_minutes,
        )
        self._session.add(route_stop)
        await self._session.flush()
        return route_stop

    async def stop_order(self, route: Route) -> dict[uuid.UUID, int]:
        """Each stop the route serves, mapped to its position along it.

        The origin sorts first and the destination last even for a route
        whose ``route_stops`` were never filled in, so every route has at
        least a two-stop order to validate against.
        """
        order: dict[uuid.UUID, int] = {route.origin_stop_id: -1}
        for route_stop in await self.list_route_stops(route.id):
            order[route_stop.stop_id] = route_stop.sequence_number
        order.setdefault(route.destination_stop_id, max(order.values()) + 1)
        return order

    async def list_active_routes_with_stop(self, stop_id: uuid.UUID) -> list[Route]:
        """Active routes that start, end or stop at ``stop_id``."""
        served = select(RouteStop.route_id).where(RouteStop.stop_id == stop_id)
        result = await self._session.execute(
            select(Route)
            .where(
                Route.is_active.is_(True),
                or_(
                    Route.origin_stop_id == stop_id,
                    Route.destination_stop_id == stop_id,
                    Route.id.in_(served),
                ),
            )
            .order_by(Route.name)
        )
        return list(result.scalars().all())

    async def deactivate_schedules(self, route_id: uuid.UUID) -> None:
        """Stop a route's timetable from producing new trips."""
        await self._session.execute(
            update(RouteSchedule).where(RouteSchedule.route_id == route_id).values(is_active=False)
        )

    async def list_route_stops(self, route_id: uuid.UUID) -> list[RouteStop]:
        result = await self._session.execute(
            select(RouteStop)
            .where(RouteStop.route_id == route_id)
            .order_by(RouteStop.sequence_number)
        )
        return list(result.scalars().all())

    async def list_route_stops_with_stop(self, route_id: uuid.UUID) -> list[tuple[RouteStop, Stop]]:
        """``RouteStop`` + its ``Stop`` for ``TripDetailResponse.stops``.
        One query, ordered by ``sequence_number``."""
        result = await self._session.execute(
            select(RouteStop, Stop)
            .join(Stop, RouteStop.stop_id == Stop.id)
            .where(RouteStop.route_id == route_id)
            .order_by(RouteStop.sequence_number)
        )
        return [(row[0], row[1]) for row in result.all()]

    async def create_schedule(
        self,
        *,
        route_id: uuid.UUID,
        departure_time: time,
        days_of_week: list[DayOfWeek],
        fare_amount: Decimal,
    ) -> RouteSchedule:
        schedule = RouteSchedule(
            route_id=route_id,
            departure_time=departure_time,
            days_of_week=days_of_week,
            fare_amount=fare_amount,
        )
        self._session.add(schedule)
        await self._session.flush()
        return schedule

    async def get_schedule(self, schedule_id: uuid.UUID) -> RouteSchedule | None:
        result = await self._session.execute(
            select(RouteSchedule).where(RouteSchedule.id == schedule_id)
        )
        return result.scalar_one_or_none()

    async def list_schedules_for_route(self, route_id: uuid.UUID) -> list[RouteSchedule]:
        """The route's active timetable entries, earliest departure first."""
        result = await self._session.execute(
            select(RouteSchedule)
            .where(RouteSchedule.route_id == route_id, RouteSchedule.is_active.is_(True))
            .order_by(RouteSchedule.departure_time, RouteSchedule.id)
        )
        return list(result.scalars().all())

"""HTTP tests for GPS-default pickup: nearby stops, name search, and the
pickup parameters on trip search.

``tests/integration/test_gps_pickup.py`` covers the resolution logic; these
cover the wiring a mobile client depends on -- query validation, response
shape, and the error codes it must branch on.

Stops here are committed so the app's own sessions can see them, which
means they outlive the test. Each is placed at a random point in sparsely
served northern Ghana and deleted afterwards, so neither a leftover from an
earlier run nor another test can turn up as "nearby". Passengers only see
stops an active route uses, so each stop comes with a route through it
unless the test is about a stop without one.
"""

from __future__ import annotations

import random
import uuid
from collections.abc import AsyncIterator, Sequence
from contextlib import asynccontextmanager
from datetime import date, timedelta

import pytest
import pytest_asyncio
from httpx import AsyncClient
from sqlalchemy import delete, update

from app.core.database import get_session_factory
from app.core.permissions import SystemRole
from app.models.routes import Route, RouteStop, Stop
from app.utilities.geo import latlng_to_wkt
from tests.api.test_admin_dashboard_api import _committed_user, _login

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]

TOMORROW = (date.today() + timedelta(days=1)).isoformat()
# Null Island, in the Gulf of Guinea: no stop will ever be within a walk.
OPEN_SEA = (0.0, 0.0)


@asynccontextmanager
async def _committed_stop(*, on_a_route: bool, other_names: Sequence[str] = ()):
    """A committed stop at a random, otherwise empty spot; with
    ``on_a_route``, an active route stops there on its way north."""
    latitude = round(random.uniform(9.0, 10.5), 6)
    longitude = round(random.uniform(-2.5, -1.0), 6)
    name = f"Tamale Junction {uuid.uuid4().hex[:8]}"
    session_factory = get_session_factory()
    async with session_factory() as session, session.begin():
        stop = Stop(
            name=name, location=latlng_to_wkt(latitude, longitude), other_names=list(other_names)
        )
        session.add(stop)
        await session.flush()
        stop_ids, route_id = [stop.id], None
        if on_a_route:
            # Both ends further north, so neither turns up as "nearby".
            ends = [
                Stop(
                    name=f"Bolgatanga {uuid.uuid4().hex[:8]}",
                    location=latlng_to_wkt(round(random.uniform(10.8, 11.0), 6), longitude),
                )
                for _ in range(2)
            ]
            session.add_all(ends)
            await session.flush()
            route = Route(
                name=f"Route-{uuid.uuid4().hex[:8]}",
                origin_stop_id=ends[0].id,
                destination_stop_id=ends[1].id,
                estimated_duration_minutes=120,
            )
            session.add(route)
            await session.flush()
            for sequence, served in enumerate([ends[0], stop, ends[1]]):
                session.add(
                    RouteStop(route_id=route.id, stop_id=served.id, sequence_number=sequence)
                )
            stop_ids += [end.id for end in ends]
            route_id = route.id
    try:
        yield {
            "id": str(stop_ids[0]),
            "name": name,
            "latitude": latitude,
            "longitude": longitude,
            "route_id": route_id,
        }
    finally:
        async with session_factory() as session, session.begin():
            if route_id is not None:
                await session.execute(delete(Route).where(Route.id == route_id))
            await session.execute(delete(Stop).where(Stop.id.in_(stop_ids)))


@pytest_asyncio.fixture
async def lone_stop(require_postgres: None) -> AsyncIterator[dict]:
    """One committed stop at a random, otherwise empty spot, on a route."""
    async with _committed_stop(on_a_route=True) as stop:
        yield stop


@pytest_asyncio.fixture
async def unrouted_stop(require_postgres: None) -> AsyncIterator[dict]:
    """Like ``lone_stop``, but no route stops there yet."""
    async with _committed_stop(on_a_route=False) as stop:
        yield stop


@pytest_asyncio.fixture
async def admin(client: AsyncClient, seed_identity_data: None, require_redis: None):
    return await _login(client, await _committed_user(SystemRole.ADMIN))


def _near(stop: dict) -> dict[str, float]:
    return {"latitude": stop["latitude"], "longitude": stop["longitude"]}


def _suffix(stop: dict) -> str:
    return str(stop["name"].split()[-1])


class TestNearbyStops:
    async def test_returns_the_stop_the_passenger_is_standing_at(
        self, client: AsyncClient, lone_stop: dict
    ) -> None:
        response = await client.get(
            "/api/v1/stops/nearby",
            params={"latitude": lone_stop["latitude"], "longitude": lone_stop["longitude"]},
        )
        assert response.status_code == 200, response.text
        body = response.json()
        assert body[0]["id"] == lone_stop["id"]
        assert body[0]["distance_m"] < 1.0
        assert {"latitude", "longitude", "name", "distance_m"} <= set(body[0])

    async def test_nobody_nearby_is_an_empty_list_not_an_error(self, client: AsyncClient) -> None:
        """The app shows a default pickup from this call; being far from a
        stop is ordinary, and the app falls back to name search."""
        response = await client.get(
            "/api/v1/stops/nearby", params={"latitude": OPEN_SEA[0], "longitude": OPEN_SEA[1]}
        )
        assert response.status_code == 200
        assert response.json() == []

    @pytest.mark.parametrize(("latitude", "longitude"), [(91, 0), (-91, 0), (0, 181), (0, -181)])
    async def test_impossible_coordinates_are_rejected(
        self, client: AsyncClient, latitude: float, longitude: float
    ) -> None:
        response = await client.get(
            "/api/v1/stops/nearby", params={"latitude": latitude, "longitude": longitude}
        )
        assert response.status_code == 422


class TestStopNameSearch:
    async def test_finds_a_stop_by_part_of_its_name(
        self, client: AsyncClient, lone_stop: dict
    ) -> None:
        fragment = lone_stop["name"].split()[-1]  # the unique suffix
        response = await client.get("/api/v1/stops", params={"q": fragment})
        assert response.status_code == 200
        assert [s["id"] for s in response.json()["items"]] == [lone_stop["id"]]

    async def test_a_single_character_query_is_rejected(self, client: AsyncClient) -> None:
        response = await client.get("/api/v1/stops", params={"q": "a"})
        assert response.status_code == 422

    async def test_finds_a_stop_by_another_spelling(
        self, client: AsyncClient, require_postgres: None
    ) -> None:
        spelling = f"Kasua {uuid.uuid4().hex[:8]}"
        async with _committed_stop(
            on_a_route=True, other_names=["Kasoa Station", spelling]
        ) as stop:
            response = await client.get("/api/v1/stops", params={"q": spelling.lower()})

        assert response.status_code == 200
        [found] = response.json()["items"]
        assert found["id"] == stop["id"]
        assert found["other_names"] == ["Kasoa Station", spelling]

    async def test_like_wildcards_in_the_query_are_plain_characters(
        self, client: AsyncClient, lone_stop: dict
    ) -> None:
        response = await client.get("/api/v1/stops", params={"q": "%_%"})

        assert response.status_code == 200
        assert lone_stop["id"] not in [s["id"] for s in response.json()["items"]]


class TestOnlyStopsWithARoute:
    """A stop no active route uses has no trips: passengers would only get
    an empty result there. Admins still see it, to build a route through it."""

    async def test_passengers_do_not_find_a_stop_without_a_route(
        self, client: AsyncClient, unrouted_stop: dict
    ) -> None:
        nearby = await client.get("/api/v1/stops/nearby", params=_near(unrouted_stop))
        named = await client.get("/api/v1/stops", params={"q": _suffix(unrouted_stop)})
        listed = await client.get("/api/v1/stops", params={"limit": 100})

        assert nearby.status_code == named.status_code == listed.status_code == 200
        assert unrouted_stop["id"] not in [s["id"] for s in nearby.json()]
        assert named.json()["items"] == []
        assert unrouted_stop["id"] not in [s["id"] for s in listed.json()["items"]]

    async def test_admins_still_find_it(
        self, client: AsyncClient, unrouted_stop: dict, admin: dict[str, str]
    ) -> None:
        nearby = await client.get(
            "/api/v1/stops/nearby", params=_near(unrouted_stop), headers=admin
        )
        named = await client.get(
            "/api/v1/stops", params={"q": _suffix(unrouted_stop)}, headers=admin
        )

        assert [s["id"] for s in nearby.json()][:1] == [unrouted_stop["id"]]
        assert [s["id"] for s in named.json()["items"]] == [unrouted_stop["id"]]

    async def test_a_stop_only_a_switched_off_route_uses_is_hidden(
        self, client: AsyncClient, lone_stop: dict
    ) -> None:
        async with get_session_factory()() as session, session.begin():
            await session.execute(
                update(Route).where(Route.id == lone_stop["route_id"]).values(is_active=False)
            )

        response = await client.get("/api/v1/stops/nearby", params=_near(lone_stop))

        assert lone_stop["id"] not in [s["id"] for s in response.json()]

    async def test_a_stale_token_still_gets_the_stops(
        self, client: AsyncClient, lone_stop: dict
    ) -> None:
        """An expired token is not a reason to fail stop search: the app
        asks before the person has signed in again."""
        response = await client.get(
            "/api/v1/stops/nearby",
            params=_near(lone_stop),
            headers={"Authorization": "Bearer not-a-real-token"},
        )

        assert response.status_code == 200
        assert response.json()[0]["id"] == lone_stop["id"]


class TestOtherNamesFromTheDashboard:
    async def test_admins_set_and_change_other_names(
        self, client: AsyncClient, admin: dict[str, str]
    ) -> None:
        body = {
            "name": f"Weija Junction {uuid.uuid4().hex[:8]}",
            "latitude": round(random.uniform(9.0, 10.5), 6),
            "longitude": round(random.uniform(-2.5, -1.0), 6),
            "other_names": [" Weija ", "Weija Jn"],
        }
        created = await client.post("/api/v1/admin/stops", json=body, headers=admin)
        assert created.status_code == 201, created.text
        stop_id = created.json()["id"]
        try:
            assert created.json()["other_names"] == ["Weija", "Weija Jn"]
            assert created.json()["slug"]

            changed = await client.patch(
                f"/api/v1/admin/stops/{stop_id}", json={"other_names": []}, headers=admin
            )
            assert changed.status_code == 200, changed.text
            assert changed.json()["other_names"] == []
        finally:
            async with get_session_factory()() as session, session.begin():
                await session.execute(delete(Stop).where(Stop.id == stop_id))

    @pytest.mark.parametrize("other_names", [["W"], ["x" * 101], [f"Name {n}" for n in range(11)]])
    async def test_refuses_names_too_short_too_long_or_too_many(
        self, client: AsyncClient, admin: dict[str, str], other_names: list[str]
    ) -> None:
        body = {"name": "Weija", "latitude": 9.5, "longitude": -1.5, "other_names": other_names}

        response = await client.post("/api/v1/admin/stops", json=body, headers=admin)

        assert response.status_code == 422


class TestTripSearchPickup:
    async def test_half_a_coordinate_is_rejected(self, client: AsyncClient) -> None:
        response = await client.get(
            "/api/v1/trips/search",
            params={"travel_date": TOMORROW, "pickup_latitude": 5.6},
        )
        assert response.status_code == 422
        assert response.json()["error"]["code"] == "VALIDATION_ERROR"

    async def test_far_from_any_stop_says_so_rather_than_finding_nothing(
        self, client: AsyncClient
    ) -> None:
        """An empty list would read as "no trips today"; the passenger needs
        to hear "you are not near a stop" instead."""
        response = await client.get(
            "/api/v1/trips/search",
            params={
                "travel_date": TOMORROW,
                "pickup_latitude": OPEN_SEA[0],
                "pickup_longitude": OPEN_SEA[1],
            },
        )
        assert response.status_code == 422
        error = response.json()["error"]
        assert error["code"] == "NO_PICKUP_NEARBY"
        assert error["details"]["max_walk_meters"] > 0

    async def test_a_manual_stop_wins_even_when_coordinates_are_far_away(
        self, client: AsyncClient, lone_stop: dict
    ) -> None:
        """Coordinates in the open sea would be refused on their own. With a
        stop chosen by hand they are ignored for pickup, so the search runs."""
        response = await client.get(
            "/api/v1/trips/search",
            params={
                "travel_date": TOMORROW,
                "origin_stop_id": lone_stop["id"],
                "pickup_latitude": OPEN_SEA[0],
                "pickup_longitude": OPEN_SEA[1],
            },
        )
        assert response.status_code == 200, response.text

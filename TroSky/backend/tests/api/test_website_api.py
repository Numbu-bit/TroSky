"""The public website's API against a real Postgres: what it may show of the
network, staff publishing, and the website's forms.

The test database is shared, so other tests' published cities may be listed
too: every check looks for this test's own rows rather than exact lists."""

from __future__ import annotations

import uuid
from dataclasses import dataclass
from decimal import Decimal
from typing import Any

import pytest
from httpx import AsyncClient

from app.api.v1.website import PUBLIC_CACHE
from app.core.database import get_session_factory
from app.core.permissions import SystemRole
from app.schemas.website import CityCreateRequest
from app.services.route_service import RouteService
from app.services.website_service import WebsiteService
from tests.api.test_admin_dashboard_api import _committed_user, _login

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


@dataclass(frozen=True)
class Network:
    route_id: uuid.UUID
    route_slug: str
    route_name: str
    stop_slugs: list[str]
    stop_names: list[str]
    city_id: uuid.UUID
    city_slug: str


async def _network(*, city_published: bool = True, route_published: bool = True) -> Network:
    """Circle -> Kaneshie -> Madina in a new city, committed."""
    suffix = uuid.uuid4().hex[:6]
    async with get_session_factory()() as session:
        routes = RouteService(session)
        stops = [
            await routes.create_stop(
                name=f"{name} {suffix}",
                code=None,
                latitude=5.55 + index / 100,
                longitude=-0.2,
                address=address,
                city="Accra",
                region="Greater Accra",
            )
            for index, (name, address) in enumerate(
                [
                    ("Circle", "Kwame Nkrumah Interchange"),
                    ("Kaneshie", None),
                    ("Madina", "Zongo Junction"),
                ]
            )
        ]
        route = await routes.create_route(
            name=f"Circle - Madina {suffix}",
            origin_stop_id=stops[0].id,
            destination_stop_id=stops[2].id,
            distance_km=Decimal("14"),
            estimated_duration_minutes=50,
            intermediate_stop_ids=[stops[1].id],
            created_by=None,
        )
        website = WebsiteService(session)
        city = await website.create_city(
            CityCreateRequest(
                name=f"Accra {suffix}", region="Greater Accra", published=city_published
            )
        )
        await website.set_route_website(route.id, city_id=city.id, published=route_published)
        network = Network(
            route_id=route.id,
            route_slug=str(route.slug),
            route_name=route.name,
            stop_slugs=[str(stop.slug) for stop in stops],
            stop_names=[stop.name for stop in stops],
            city_id=city.id,
            city_slug=city.slug,
        )
        await session.commit()
        return network


def _keys(value: Any) -> set[str]:
    """Every key anywhere in a JSON value."""
    if isinstance(value, dict):
        return set(value) | {k for v in value.values() for k in _keys(v)}
    if isinstance(value, list):
        return {k for v in value for k in _keys(v)}
    return set()


@pytest.fixture
async def admin(client: AsyncClient, seed_identity_data: None, require_redis: None):
    return await _login(client, await _committed_user(SystemRole.ADMIN))


@pytest.fixture
async def passenger(client: AsyncClient, seed_identity_data: None, require_redis: None):
    return await _login(client, await _committed_user(SystemRole.PASSENGER))


class TestPublishedNetwork:
    async def test_a_published_city_lists_its_routes(
        self, client: AsyncClient, require_redis: None
    ) -> None:
        network = await _network()

        cities = await client.get("/api/v1/network/cities")
        city = await client.get(f"/api/v1/network/cities/{network.city_slug}")

        assert cities.status_code == 200, cities.text
        assert cities.headers["cache-control"] == PUBLIC_CACHE
        listed = {item["slug"]: item for item in cities.json()}
        assert listed[network.city_slug]["route_count"] == 1
        assert listed[network.city_slug]["region"] == "Greater Accra"
        assert city.status_code == 200, city.text
        (route,) = city.json()["routes"]
        assert route["slug"] == network.route_slug
        assert route["name"] == network.route_name
        assert route["city"]["slug"] == network.city_slug
        assert route["origin"]["name"] == network.stop_names[0]
        assert route["destination"]["name"] == network.stop_names[2]
        assert route["stop_count"] == 3

    async def test_a_route_page_lists_its_stops_in_order(
        self, client: AsyncClient, require_redis: None
    ) -> None:
        network = await _network()

        response = await client.get(f"/api/v1/network/routes/{network.route_slug}")

        assert response.status_code == 200, response.text
        assert response.headers["cache-control"] == PUBLIC_CACHE
        body = response.json()
        assert [stop["slug"] for stop in body["stops"]] == network.stop_slugs
        assert [stop["name"] for stop in body["stops"]] == network.stop_names
        # The address where there is one, else the city.
        assert [stop["locality"] for stop in body["stops"]] == [
            "Kwame Nkrumah Interchange",
            "Accra",
            "Zongo Junction",
        ]

    async def test_no_fares_coordinates_or_ids_are_shown(
        self, client: AsyncClient, require_redis: None
    ) -> None:
        network = await _network()

        pages = [
            await client.get("/api/v1/network/cities"),
            await client.get(f"/api/v1/network/cities/{network.city_slug}"),
            await client.get(f"/api/v1/network/routes/{network.route_slug}"),
            await client.get(f"/api/v1/network/stops/{network.stop_slugs[1]}"),
        ]

        for page in pages:
            assert page.status_code == 200, page.text
            leaked = _keys(page.json()) & {
                "id",
                "fare",
                "fare_amount",
                "latitude",
                "longitude",
                "location",
                "distance_km",
                "published",
            }
            assert leaked == set(), page.request.url

    async def test_a_stop_page_lists_routes_from_and_to_it(
        self, client: AsyncClient, require_redis: None
    ) -> None:
        network = await _network()

        first, middle, last = [
            (await client.get(f"/api/v1/network/stops/{slug}")).json()
            for slug in network.stop_slugs
        ]

        def slugs(routes: list[dict[str, Any]]) -> list[str]:
            return [route["slug"] for route in routes]

        assert first["stop"]["name"] == network.stop_names[0]
        assert (slugs(first["routes_from"]), slugs(first["routes_to"])) == (
            [network.route_slug],
            [],
        )
        assert (slugs(middle["routes_from"]), slugs(middle["routes_to"])) == (
            [network.route_slug],
            [network.route_slug],
        )
        assert (slugs(last["routes_from"]), slugs(last["routes_to"])) == (
            [],
            [network.route_slug],
        )

    async def test_a_route_in_an_unpublished_city_stays_private(
        self, client: AsyncClient, require_redis: None
    ) -> None:
        network = await _network(city_published=False)

        cities = await client.get("/api/v1/network/cities")

        assert network.city_slug not in {item["slug"] for item in cities.json()}
        for path in (
            f"/api/v1/network/cities/{network.city_slug}",
            f"/api/v1/network/routes/{network.route_slug}",
            f"/api/v1/network/stops/{network.stop_slugs[0]}",
        ):
            assert (await client.get(path)).status_code == 404, path

    async def test_an_unpublished_route_stays_private(
        self, client: AsyncClient, require_redis: None
    ) -> None:
        network = await _network(route_published=False)

        city = await client.get(f"/api/v1/network/cities/{network.city_slug}")
        cities = await client.get("/api/v1/network/cities")

        assert city.status_code == 200
        assert city.json()["routes"] == []
        assert {item["slug"]: item["route_count"] for item in cities.json()}[network.city_slug] == 0
        assert (await client.get(f"/api/v1/network/routes/{network.route_slug}")).status_code == 404
        stop = await client.get(f"/api/v1/network/stops/{network.stop_slugs[1]}")
        assert stop.status_code == 404

    async def test_a_retired_route_leaves_the_website(
        self, client: AsyncClient, require_redis: None
    ) -> None:
        network = await _network()
        async with get_session_factory()() as session:
            await RouteService(session).deactivate_route(network.route_id)
            await session.commit()

        response = await client.get(f"/api/v1/network/routes/{network.route_slug}")

        assert response.status_code == 404

    async def test_unknown_pages_are_not_found(
        self, client: AsyncClient, require_redis: None
    ) -> None:
        for path in ("cities", "routes", "stops"):
            response = await client.get(f"/api/v1/network/{path}/no-such-{uuid.uuid4().hex[:6]}")
            assert response.status_code == 404, path


class TestPublishing:
    async def test_staff_list_a_route_and_publish_its_city(
        self, client: AsyncClient, admin: dict[str, str]
    ) -> None:
        network = await _network(route_published=False)
        suffix = uuid.uuid4().hex[:6]

        created = await client.post(
            "/api/v1/admin/website/cities",
            headers=admin,
            json={"name": f"Kumasi {suffix}", "region": "Ashanti"},
        )
        assert created.status_code == 201, created.text
        city = created.json()
        assert city["slug"] == f"kumasi-{suffix}"
        assert city["published"] is False

        listed = await client.put(
            f"/api/v1/admin/routes/{network.route_id}/website",
            headers=admin,
            json={"city_id": city["id"], "published": True},
        )
        assert listed.status_code == 200, listed.text
        # Published, but its city is not yet.
        assert listed.json()["published"] is True
        assert listed.json()["is_public"] is False
        assert listed.json()["url_path"] == f"/routes/{network.route_slug}"

        opened = await client.patch(
            f"/api/v1/admin/website/cities/{city['id']}", headers=admin, json={"published": True}
        )
        assert opened.status_code == 200, opened.text
        assert (opened.json()["route_count"], opened.json()["public_route_count"]) == (1, 1)

        state = await client.get(f"/api/v1/admin/routes/{network.route_id}/website", headers=admin)
        assert state.json()["is_public"] is True
        page = await client.get(f"/api/v1/network/routes/{network.route_slug}")
        assert page.status_code == 200, page.text
        assert page.json()["city"]["slug"] == city["slug"]

    async def test_publishing_needs_a_city(
        self, client: AsyncClient, admin: dict[str, str]
    ) -> None:
        network = await _network(route_published=False)

        response = await client.put(
            f"/api/v1/admin/routes/{network.route_id}/website",
            headers=admin,
            json={"city_id": None, "published": True},
        )

        assert response.status_code == 422
        assert response.json()["error"]["code"] == "ROUTE_NEEDS_CITY"

    async def test_unpublishing_takes_a_route_off_the_website(
        self, client: AsyncClient, admin: dict[str, str]
    ) -> None:
        network = await _network()

        response = await client.put(
            f"/api/v1/admin/routes/{network.route_id}/website",
            headers=admin,
            json={"city_id": str(network.city_id), "published": False},
        )

        assert response.status_code == 200, response.text
        assert response.json()["is_public"] is False
        assert (await client.get(f"/api/v1/network/routes/{network.route_slug}")).status_code == 404

    async def test_two_cities_cannot_share_a_name(
        self, client: AsyncClient, admin: dict[str, str]
    ) -> None:
        name = f"Tamale {uuid.uuid4().hex[:6]}"
        first = await client.post(
            "/api/v1/admin/website/cities", headers=admin, json={"name": name, "region": "Northern"}
        )
        second = await client.post(
            "/api/v1/admin/website/cities", headers=admin, json={"name": name, "region": "Northern"}
        )

        assert first.status_code == 201, first.text
        assert second.status_code == 409
        assert second.json()["error"]["code"] == "CITY_NAME_TAKEN"

    async def test_staff_see_every_city_with_its_counts(
        self, client: AsyncClient, admin: dict[str, str]
    ) -> None:
        network = await _network(city_published=False)

        response = await client.get("/api/v1/admin/website/cities", headers=admin)

        assert response.status_code == 200, response.text
        row = {city["id"]: city for city in response.json()}[str(network.city_id)]
        assert (row["published"], row["route_count"], row["public_route_count"]) == (False, 1, 0)

    async def test_passengers_cannot_publish(
        self, client: AsyncClient, passenger: dict[str, str]
    ) -> None:
        network = await _network(route_published=False)

        city = await client.post(
            "/api/v1/admin/website/cities",
            headers=passenger,
            json={"name": f"Ho {uuid.uuid4().hex[:6]}", "region": "Volta"},
        )
        route = await client.put(
            f"/api/v1/admin/routes/{network.route_id}/website",
            headers=passenger,
            json={"city_id": str(network.city_id), "published": True},
        )

        assert (city.status_code, route.status_code) == (403, 403)


class TestSlugs:
    async def test_new_stops_and_routes_get_page_addresses(self, db_session) -> None:
        suffix = uuid.uuid4().hex[:6]
        routes = RouteService(db_session)
        accra, kumasi = [
            await routes.create_stop(
                name=f"Main Station {suffix}",
                code=None,
                latitude=5.6 + index,
                longitude=-0.2,
                address=None,
                city=city,
                region=None,
            )
            for index, city in enumerate(("Accra", "Kumasi"))
        ]
        route = await routes.create_route(
            name=f"Main to Main {suffix}",
            origin_stop_id=accra.id,
            destination_stop_id=kumasi.id,
            distance_km=Decimal("250"),
            estimated_duration_minutes=300,
            intermediate_stop_ids=[],
            created_by=None,
        )

        assert accra.slug == f"main-station-{suffix}"
        # The same name in another city: the city tells them apart.
        assert kumasi.slug == f"main-station-{suffix}-kumasi"
        assert route.slug == f"main-to-main-{suffix}"

    async def test_a_rename_keeps_the_page_address(self, db_session) -> None:
        routes = RouteService(db_session)
        stop = await routes.create_stop(
            name=f"Lapaz {uuid.uuid4().hex[:6]}",
            code=None,
            latitude=5.6,
            longitude=-0.25,
            address=None,
            city="Accra",
            region=None,
        )
        slug = stop.slug

        renamed = await routes.update_stop(stop.id, name="Abeka Lapaz")

        assert renamed.slug == slug


def _general(**changes: Any) -> dict[str, Any]:
    body: dict[str, Any] = {
        "kind": "general",
        "full_name": f"Kwame Asante {uuid.uuid4().hex[:6]}",
        "phone_number": "024 123 4567",
        "email": None,
        "message": "When will TroSky run to Kasoa?",
        "consent": True,
        "source_page": "/contact",
        "website": "",
    }
    body.update(changes)
    return body


async def _find_enquiry(
    client: AsyncClient, admin: dict[str, str], full_name: str
) -> dict[str, Any] | None:
    response = await client.get("/api/v1/admin/website/enquiries?limit=100", headers=admin)
    assert response.status_code == 200, response.text
    return next((item for item in response.json()["items"] if item["full_name"] == full_name), None)


class TestEnquiries:
    async def test_a_question_is_stored_for_the_team(
        self, client: AsyncClient, admin: dict[str, str]
    ) -> None:
        body = _general()

        response = await client.post("/api/v1/enquiries", json=body)

        assert response.status_code == 202, response.text
        receipt = response.json()
        assert receipt["received"] is True
        assert receipt["reference"].startswith("ENQ-")
        stored = await _find_enquiry(client, admin, body["full_name"])
        assert stored is not None
        assert stored["reference"] == receipt["reference"]
        assert (stored["kind"], stored["status"]) == ("general", "new")
        assert stored["phone_number"] == "+233241234567"
        assert stored["message"] == body["message"]
        assert stored["source_page"] == "/contact"
        assert stored["consented_at"]

    async def test_a_vehicle_owner_enquiry_keeps_the_fleet_details(
        self, client: AsyncClient, admin: dict[str, str]
    ) -> None:
        name = f"Ama Mensah {uuid.uuid4().hex[:6]}"
        response = await client.post(
            "/api/v1/enquiries",
            json={
                "kind": "partner",
                "full_name": name,
                "phone_number": "0241234567",
                "email": "Ama@Example.com",
                "vehicle_count": 3,
                "vehicle_types": ["bus", "minibus"],
                "area": "Kasoa",
                "consent": True,
                "source_page": "/partners",
                "website": "",
            },
        )

        assert response.status_code == 202, response.text
        stored = await _find_enquiry(client, admin, name)
        assert stored is not None
        assert (stored["vehicle_count"], stored["vehicle_types"], stored["area"]) == (
            3,
            ["bus", "minibus"],
            "Kasoa",
        )
        assert stored["email"] == "ama@example.com"

    async def test_a_driver_enquiry_keeps_where_they_drive(
        self, client: AsyncClient, admin: dict[str, str]
    ) -> None:
        name = f"Yaw Boateng {uuid.uuid4().hex[:6]}"
        response = await client.post(
            "/api/v1/enquiries",
            json={
                "kind": "driver",
                "full_name": name,
                "phone_number": "024 123 4567",
                "email": "",
                "area": "Madina",
                "vehicle_access": "needs_vehicle",
                "vehicle_types": ["minibus"],
                "consent": True,
                "source_page": "/drive",
                "website": "",
            },
        )

        assert response.status_code == 202, response.text
        stored = await _find_enquiry(client, admin, name)
        assert stored is not None
        assert (
            stored["kind"],
            stored["area"],
            stored["vehicle_access"],
            stored["vehicle_types"],
        ) == ("driver", "Madina", "needs_vehicle", ["minibus"])
        assert (stored["phone_number"], stored["email"]) == ("+233241234567", None)

        drivers = await client.get(
            "/api/v1/admin/website/enquiries?kind=driver&limit=100", headers=admin
        )
        assert drivers.status_code == 200, drivers.text
        assert name in {e["full_name"] for e in drivers.json()["items"]}

    async def test_a_city_request_needs_only_one_way_to_reply(
        self, client: AsyncClient, require_redis: None
    ) -> None:
        response = await client.post(
            "/api/v1/enquiries",
            json={
                "kind": "city_request",
                "full_name": "Efua Owusu",
                "phone_number": None,
                "email": "efua@example.com",
                "city": "Cape Coast",
                "consent": True,
                "source_page": "/where-we-run",
                "website": "",
            },
        )

        assert response.status_code == 202, response.text

    async def test_a_bot_filling_the_honeypot_is_answered_but_not_kept(
        self, client: AsyncClient, admin: dict[str, str]
    ) -> None:
        body = _general(website="http://spam.example")

        response = await client.post("/api/v1/enquiries", json=body)

        assert response.status_code == 202, response.text
        assert response.json()["reference"].startswith("ENQ-")
        assert await _find_enquiry(client, admin, body["full_name"]) is None

    async def test_a_bad_phone_number_is_pinned_to_its_field(
        self, client: AsyncClient, require_redis: None
    ) -> None:
        response = await client.post("/api/v1/enquiries", json=_general(phone_number="12"))

        assert response.status_code == 422
        # The website's form reads this to mark the phone field.
        errors = response.json()["error"]["details"]["errors"]
        assert any("phone_number" in error["loc"] for error in errors)

    async def test_without_consent_nothing_is_sent(
        self, client: AsyncClient, require_redis: None
    ) -> None:
        response = await client.post("/api/v1/enquiries", json=_general(consent=False))

        assert response.status_code == 422

    async def test_an_account_deletion_request_says_which_account(
        self, client: AsyncClient, admin: dict[str, str]
    ) -> None:
        name = f"Abena Darko {uuid.uuid4().hex[:6]}"
        response = await client.post(
            "/api/v1/enquiries",
            json={
                "kind": "account_deletion",
                "full_name": name,
                "phone_number": "024 123 4567",
                "email": None,
                "account_type": "driver",
                "message": "I no longer drive.",
                "consent": True,
                "source_page": "/account/delete",
                "website": "",
            },
        )

        assert response.status_code == 202, response.text
        stored = await _find_enquiry(client, admin, name)
        assert stored is not None
        assert (stored["kind"], stored["account_type"]) == ("account_deletion", "driver")
        assert stored["phone_number"] == "+233241234567"
        assert stored["message"] == "I no longer drive."
        others = await client.get(
            "/api/v1/admin/website/enquiries?kind=account_deletion&limit=100", headers=admin
        )
        assert stored["id"] in {item["id"] for item in others.json()["items"]}

    async def test_the_team_marks_an_enquiry_handled(
        self, client: AsyncClient, admin: dict[str, str]
    ) -> None:
        body = _general()
        await client.post("/api/v1/enquiries", json=body)
        stored = await _find_enquiry(client, admin, body["full_name"])
        assert stored is not None

        response = await client.patch(
            f"/api/v1/admin/website/enquiries/{stored['id']}",
            headers=admin,
            json={"status": "in_progress", "internal_notes": "Called back, sending timetable."},
        )

        assert response.status_code == 200, response.text
        assert response.json()["status"] == "in_progress"
        assert response.json()["internal_notes"] == "Called back, sending timetable."
        assert response.json()["handled_by"] is not None
        assert response.json()["handled_at"] is not None
        filtered = await client.get(
            "/api/v1/admin/website/enquiries?status=in_progress&kind=general&limit=100",
            headers=admin,
        )
        assert stored["id"] in {item["id"] for item in filtered.json()["items"]}

    async def test_passengers_cannot_read_enquiries(
        self, client: AsyncClient, passenger: dict[str, str]
    ) -> None:
        response = await client.get("/api/v1/admin/website/enquiries", headers=passenger)

        assert response.status_code == 403

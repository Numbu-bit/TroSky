"""The driver screens' backend gaps (Figma D2, D4, D6, D8): the parts that
need no database."""

from __future__ import annotations

import uuid
from decimal import Decimal
from typing import Any

import pytest
from pydantic import ValidationError

from app.core.config import get_settings
from app.main import create_app
from app.repositories.route_geometry import RouteGeometry, RoutePoint
from app.schemas.ticket import ValidateTicketRequest
from app.services.driver_share import driver_share
from app.services.notification_links import deep_link_for
from app.services.ticket_service import normalise_ticket_reference


class TestTypedTicketReference:
    @pytest.mark.parametrize(
        "typed", ["TKT-7K2M9QXA", "tkt-7k2m9qxa", "7K2M9QXA", " 7k2m 9qxa ", "TKT7K2M9QXA"]
    )
    def test_however_it_was_typed(self, typed: str) -> None:
        assert normalise_ticket_reference(typed) == "TKT-7K2M9QXA"

    def test_eight_characters_that_happen_to_start_with_tkt(self) -> None:
        assert normalise_ticket_reference("TKTA1B2C") == "TKT-TKTA1B2C"

    def test_a_code_or_a_reference_but_not_both(self) -> None:
        assert ValidateTicketRequest(qr_token="signed").ticket_reference is None
        assert ValidateTicketRequest(ticket_reference="TKT-7K2M9QXA").qr_token is None
        with pytest.raises(ValidationError):
            ValidateTicketRequest()
        with pytest.raises(ValidationError):
            ValidateTicketRequest(qr_token="signed", ticket_reference="TKT-7K2M9QXA")


class TestDriverShare:
    def test_the_share_of_the_fare_to_the_pesewa(self) -> None:
        settings = get_settings().model_copy(
            update={"DRIVER_EARNINGS_SHARE_PERCENT": Decimal("80")}
        )
        assert driver_share(Decimal("12.50"), settings) == Decimal("10.00")
        assert driver_share(Decimal("6.33"), settings) == Decimal("5.06")

    def test_half_a_pesewa_goes_to_the_driver(self) -> None:
        settings = get_settings().model_copy(
            update={"DRIVER_EARNINGS_SHARE_PERCENT": Decimal("75")}
        )
        assert driver_share(Decimal("6.30"), settings) == Decimal("4.73")


def _geometry(*offsets_km: Decimal | None, route_km: Decimal | None = Decimal("20")):
    stops = [uuid.uuid4() for _ in offsets_km]
    points = tuple(
        RoutePoint(
            stop_id=stop,
            name=f"Stop {index}",
            offset_km=km,
            offset_minutes=None if km is None else int(km * 2),
            latitude=None,
            longitude=None,
        )
        for index, (stop, km) in enumerate(zip(stops, offsets_km, strict=True))
    )
    geometry = RouteGeometry(
        route_id=uuid.uuid4(),
        route_name="Madina-Circle",
        origin_stop_id=stops[0],
        destination_stop_id=stops[-1],
        route_km=route_km,
        duration_minutes=40,
        points=points,
        fare_distances={},
    )
    return geometry, stops


class TestRideLength:
    def test_between_measured_stops(self) -> None:
        geometry, (madina, legon, circle) = _geometry(
            Decimal("0"), Decimal("11.1"), Decimal("22.2")
        )
        assert geometry.ride_km(legon, circle) == Decimal("11.1")
        assert geometry.ride_minutes(legon, circle) == 22
        assert geometry.ride_km(madina, circle) == Decimal("22.2")

    def test_an_unmeasured_stop_has_no_length(self) -> None:
        geometry, (madina, legon, _) = _geometry(Decimal("0"), None, Decimal("22.2"))
        assert geometry.ride_km(madina, legon) is None

    def test_the_whole_route_when_its_ends_were_never_measured(self) -> None:
        geometry, (madina, circle) = _geometry(None, None)
        assert geometry.ride_km(madina, circle) == Decimal("20")


def test_the_incident_notice_opens_the_booking() -> None:
    booking = str(uuid.uuid4())
    data = {"type": "trip_incident", "booking_id": booking, "incident_type": "breakdown"}
    assert deep_link_for(data) == f"/bookings/{booking}"


@pytest.fixture(scope="module")
def spec() -> dict[str, Any]:
    return create_app().openapi()


def test_the_app_can_find_all_of_it_in_the_openapi(spec: dict[str, Any]) -> None:
    trips = spec["paths"]["/api/v1/drivers/me/earnings/trips"]["get"]
    assert {"from", "to"} <= {parameter["name"] for parameter in trips["parameters"]}
    schemas = spec["components"]["schemas"]
    assert {"driver_earning", "distance_km", "duration_minutes"} <= set(
        schemas["BookingRequestResponse"]["properties"]
    )
    assert {"qr_token", "ticket_reference"} <= set(schemas["ValidateTicketRequest"]["properties"])
    assert {"route_name", "departure_at", "passengers", "amount"} <= set(
        schemas["EarningsTripResponse"]["properties"]
    )

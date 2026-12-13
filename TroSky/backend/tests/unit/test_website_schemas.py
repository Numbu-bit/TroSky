"""The website's form rules (``app.schemas.website``), which the website
mirrors in the browser and relies on for its error messages."""

from __future__ import annotations

from typing import Any

import pytest
from pydantic import TypeAdapter, ValidationError

from app.schemas.website import (
    CityRequestEnquiry,
    DriverEnquiry,
    EnquiryCreateRequest,
    GeneralEnquiry,
    PartnerEnquiry,
    RouteWebsiteRequest,
)

_ADAPTER: TypeAdapter[Any] = TypeAdapter(EnquiryCreateRequest)


def _parse(**fields: Any) -> Any:
    return _ADAPTER.validate_python(fields)


def _general(**changes: Any) -> dict[str, Any]:
    body: dict[str, Any] = {
        "kind": "general",
        "full_name": "Kwame Asante",
        "phone_number": "0241234567",
        "email": None,
        "message": "Does TroSky run on Sundays?",
        "consent": True,
        "source_page": "/contact",
        "website": "",
    }
    body.update(changes)
    return body


def _partner(**changes: Any) -> dict[str, Any]:
    body: dict[str, Any] = {
        "kind": "partner",
        "full_name": "Ama Mensah",
        "phone_number": "0241234567",
        "email": "ama@example.com",
        "vehicle_count": 3,
        "vehicle_types": ["bus", "minibus"],
        "area": "Kasoa",
        "consent": True,
    }
    body.update(changes)
    return body


def _driver(**changes: Any) -> dict[str, Any]:
    body: dict[str, Any] = {
        "kind": "driver",
        "full_name": "Yaw Boateng",
        "phone_number": "0241234567",
        "area": "Madina",
        "vehicle_access": "drives_for_owner",
        "consent": True,
        "source_page": "/drive",
    }
    body.update(changes)
    return body


def _locations(error: ValidationError) -> list[tuple[Any, ...]]:
    return [tuple(e["loc"]) for e in error.errors()]


class TestKinds:
    def test_kind_picks_the_shape(self) -> None:
        assert isinstance(_parse(**_general()), GeneralEnquiry)
        assert isinstance(_parse(**_partner()), PartnerEnquiry)
        city = _parse(
            kind="city_request", full_name="Efua", email="efua@example.com", city="Ho", consent=True
        )
        assert isinstance(city, CityRequestEnquiry)
        assert isinstance(_parse(**_driver()), DriverEnquiry)

    def test_an_unknown_kind_is_refused(self) -> None:
        with pytest.raises(ValidationError):
            _parse(**_general(kind="complaint"))

    def test_unknown_fields_are_refused(self) -> None:
        with pytest.raises(ValidationError):
            _parse(**_general(is_admin=True))


class TestContactDetails:
    def test_ghana_numbers_are_stored_in_one_format(self) -> None:
        for raw in ("0241234567", "024 123 4567", "+233 24 123 4567", "233241234567"):
            assert _parse(**_general(phone_number=raw)).phone_number == "+233241234567"

    def test_a_bad_number_is_pinned_to_its_field(self) -> None:
        with pytest.raises(ValidationError) as caught:
            _parse(**_general(phone_number="12"))

        assert any("phone_number" in loc for loc in _locations(caught.value))

    def test_email_is_lower_cased(self) -> None:
        enquiry = _parse(**_general(phone_number=None, email="Kwame@Example.COM"))

        assert enquiry.email == "kwame@example.com"

    def test_blank_contact_fields_count_as_missing(self) -> None:
        with pytest.raises(ValidationError, match="phone number or an email"):
            _parse(**_general(phone_number="  ", email=""))

    def test_a_question_needs_a_way_to_reply(self) -> None:
        with pytest.raises(ValidationError, match="phone number or an email"):
            _parse(**_general(phone_number=None, email=None))

    def test_an_owner_needs_both(self) -> None:
        with pytest.raises(ValidationError, match="both a phone number and an email"):
            _parse(**_partner(email=None))

    def test_a_driver_needs_a_phone_number(self) -> None:
        with pytest.raises(ValidationError, match="phone number so the team can call"):
            _parse(**_driver(phone_number=None, email="yaw@example.com"))

    def test_a_driver_may_leave_out_email_and_vehicle(self) -> None:
        driver = _parse(**_driver())

        assert (driver.email, driver.vehicle_types, driver.message) == (None, [], None)


class TestRules:
    def test_consent_must_be_given(self) -> None:
        with pytest.raises(ValidationError):
            _parse(**_general(consent=False))

    def test_a_message_has_a_minimum_length(self) -> None:
        with pytest.raises(ValidationError):
            _parse(**_general(message="Hi"))

    @pytest.mark.parametrize("types", [["bus", "bus"], ["other"], [], ["car"]])
    def test_vehicle_types_are_the_four_listed_once_each(self, types: list[str]) -> None:
        with pytest.raises(ValidationError):
            _parse(**_partner(vehicle_types=types))

    @pytest.mark.parametrize("types", [["bus", "bus"], ["car"]])
    def test_a_driver_lists_known_vehicle_types_once_each(self, types: list[str]) -> None:
        with pytest.raises(ValidationError):
            _parse(**_driver(vehicle_types=types))

    def test_a_driver_says_where_they_drive(self) -> None:
        with pytest.raises(ValidationError):
            _parse(**_driver(area=" "))

    @pytest.mark.parametrize("access", ["owns_vehicle", "drives_for_owner", "needs_vehicle"])
    def test_a_driver_says_whether_they_have_a_vehicle(self, access: str) -> None:
        assert _parse(**_driver(vehicle_access=access)).vehicle_access == access

    @pytest.mark.parametrize("access", [None, "", "trosky_car", "work_and_pay"])
    def test_a_driver_picks_one_of_the_three_vehicle_answers(self, access: str | None) -> None:
        with pytest.raises(ValidationError):
            _parse(**_driver(vehicle_access=access))

    @pytest.mark.parametrize("page", ["//evil.example", "https://evil.example", "/\\evil"])
    def test_the_source_page_is_a_path_on_this_site(self, page: str) -> None:
        with pytest.raises(ValidationError):
            _parse(**_general(source_page=page))

    def test_the_honeypot_is_accepted_so_the_service_can_ignore_it(self) -> None:
        assert _parse(**_general(website="http://spam.example")).website == "http://spam.example"


def test_publishing_a_route_states_both_fields() -> None:
    with pytest.raises(ValidationError):
        RouteWebsiteRequest.model_validate({"published": True})

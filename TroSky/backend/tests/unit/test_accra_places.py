"""scripts/data/accra_places.csv, and the demo seed's stops measured
against it."""

from __future__ import annotations

import pytest
from scripts.import_stops import load_places, main
from scripts.seed_demo_data import (
    EVERY_MINUTES,
    KASOA_ROAD,
    OLD_POSITIONS,
    ROUTES,
    STOPS,
    VEHICLES_PER_ROUTE,
)

from app.repositories.route_repository import _escape_like
from app.schemas.route import StopCreateRequest
from app.utilities.geo import haversine_distance_km

PLACES = load_places()
BY_CODE = {place.code: place for place in PLACES}
BY_SERVER_NAME = {place.already_on_server: place for place in PLACES if place.already_on_server}


def _km(a: tuple[float, float], b: tuple[float, float]) -> float:
    return haversine_distance_km(a[0], a[1], b[0], b[1])


class TestThePlaces:
    def test_181_new_and_9_already_on_the_server(self) -> None:
        assert len(PLACES) == 190
        assert len(BY_CODE) == 190  # codes are unique
        assert len(BY_SERVER_NAME) == 9

    def test_every_place_is_a_stop_the_api_would_accept(self) -> None:
        for place in PLACES:
            StopCreateRequest(
                name=place.name,
                code=place.code,
                latitude=place.latitude,
                longitude=place.longitude,
                city=place.city,
                region=place.region,
                other_names=list(place.other_names),
            )

    def test_all_between_kasoa_and_tema(self) -> None:
        assert all(5.4 < place.latitude < 6.0 for place in PLACES)
        assert all(-0.6 < place.longitude < 0.4 for place in PLACES)

    def test_other_spellings_are_split_on_semicolons(self) -> None:
        assert BY_CODE["GA-CIRCLE"].other_names == (
            "Kwame Nkrumah Circle",
            "Nkrumah Circle",
            "Kwame Nkrumah Interchange",
        )
        assert BY_CODE["GA-ABEKA"].other_names == ()

    def test_the_places_on_the_server_are_the_demo_seeds_stops(self) -> None:
        assert set(BY_SERVER_NAME) <= {name for _, name, *_ in STOPS}


class TestTheDemoSeedsStops:
    def test_the_road_to_kasoa_comes_from_the_list(self) -> None:
        assert all(code in BY_CODE for code in KASOA_ROAD)
        assert not any(BY_CODE[code].already_on_server for code in KASOA_ROAD)

    def test_kaneshie_kasoa_runs_both_ways(self) -> None:
        routes = {route.name: route for route in ROUTES}

        out, back = routes["Kaneshie → Kasoa"], routes["Kasoa → Kaneshie"]

        assert out.stops == ("ACC-KAN", *KASOA_ROAD)
        assert back.stops == tuple(reversed(out.stops))
        assert out.fare == back.fare

    def test_every_vehicle_is_back_for_its_next_departure(self) -> None:
        assert all(route.minutes <= EVERY_MINUTES * VEHICLES_PER_ROUTE for route in ROUTES)

    def test_each_stop_is_within_half_a_kilometre_of_the_list(self) -> None:
        """Pickup by GPS goes by these positions. Tema Station is the main
        station at Community 1."""
        for code, name, latitude, longitude in STOPS:
            place = BY_CODE["GA-TEMACOMMUNITY1"] if code == "TEM-STN" else BY_SERVER_NAME[name]
            assert _km((latitude, longitude), (place.latitude, place.longitude)) < 0.5, code

    def test_the_stops_it_moves_were_about_a_kilometre_or_more_off(self) -> None:
        positions = {code: (latitude, longitude) for code, _, latitude, longitude in STOPS}
        for code, old in OLD_POSITIONS.items():
            assert _km(old, positions[code]) > 0.9, code


class TestStopSearch:
    def test_like_wildcards_are_matched_literally(self) -> None:
        assert _escape_like("50%_off\\") == "50\\%\\_off\\\\"
        assert _escape_like("Kasoa") == "Kasoa"


class TestImportCommand:
    @pytest.mark.parametrize("args", [[], ["--all", "--codes", "CR-KASOA"]])
    def test_asks_for_either_codes_or_all(self, args: list[str]) -> None:
        with pytest.raises(SystemExit):
            main(args)

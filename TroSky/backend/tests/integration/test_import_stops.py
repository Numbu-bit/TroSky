"""Adding stops from scripts/data/accra_places.csv (scripts.import_stops),
and the demo seed's stops."""

from __future__ import annotations

import random
import uuid

import pytest
from scripts.import_stops import Place, import_places
from scripts.seed_demo_data import KASOA_ROAD, ROUTES, ensure_stops
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.routes import Stop
from app.services.route_service import RouteService
from app.utilities.geo import haversine_distance_km, wkb_to_latlng

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


def _place(
    *,
    other_names: tuple[str, ...] = (),
    already_on_server: str | None = None,
    at: tuple[float, float] | None = None,
) -> Place:
    """A place at a random spot in the far north, far from any real stop."""
    code = f"T-{uuid.uuid4().hex[:8].upper()}"
    latitude, longitude = at or (
        round(random.uniform(9.0, 10.5), 6),
        round(random.uniform(-2.5, -1.0), 6),
    )
    return Place(
        name=f"Place {code}",
        code=code,
        latitude=latitude,
        longitude=longitude,
        city="Tamale",
        region="Northern",
        other_names=other_names,
        already_on_server=already_on_server,
    )


async def _stop(session: AsyncSession, code: str) -> Stop:
    stop = await session.scalar(select(Stop).where(Stop.code == code))
    assert stop is not None
    await session.refresh(stop)
    return stop


async def _count(session: AsyncSession) -> int:
    return int(await session.scalar(select(func.count(Stop.id))) or 0)


class TestImportPlaces:
    async def test_creates_stops_with_a_web_address_and_other_spellings(
        self, db_session: AsyncSession
    ) -> None:
        place = _place(other_names=("Tamale Lorry Park", "Tamale Station"))

        outcome = await import_places(db_session, [place])

        assert outcome.created == [place.code]
        stop = await _stop(db_session, place.code)
        assert stop.slug
        assert stop.other_names == ["Tamale Lorry Park", "Tamale Station"]
        assert wkb_to_latlng(stop.location) == pytest.approx((place.latitude, place.longitude))

    async def test_running_it_again_adds_nothing(self, db_session: AsyncSession) -> None:
        places = [_place(), _place()]
        await import_places(db_session, places)
        before = await _count(db_session)

        again = await import_places(db_session, places)

        assert again.created == []
        assert again.skipped == [place.code for place in places]
        assert await _count(db_session) == before

    async def test_only_the_codes_asked_for(self, db_session: AsyncSession) -> None:
        wanted, other = _place(), _place()

        outcome = await import_places(db_session, [wanted, other], codes=[wanted.code])

        assert outcome.created == [wanted.code]
        assert await db_session.scalar(select(Stop.id).where(Stop.code == other.code)) is None

    async def test_a_code_not_in_the_list_is_refused_before_anything_changes(
        self, db_session: AsyncSession
    ) -> None:
        place = _place()

        with pytest.raises(ValueError, match="NOT-A-PLACE"):
            await import_places(db_session, [place], codes=[place.code, "NOT-A-PLACE"])

        assert await db_session.scalar(select(Stop.id).where(Stop.code == place.code)) is None

    async def test_a_place_with_a_stop_on_the_spot_is_skipped(
        self, db_session: AsyncSession
    ) -> None:
        existing = _place()
        await import_places(db_session, [existing])
        same_spot = _place(at=(existing.latitude + 0.0001, existing.longitude))  # about 11 m

        outcome = await import_places(db_session, [same_spot])

        assert outcome.created == []
        assert outcome.skipped == [f"{same_spot.code} (at {existing.code})"]

    async def test_a_place_already_on_the_server_gets_its_spellings_not_a_twin(
        self, db_session: AsyncSession
    ) -> None:
        name = f"Accra Circle {uuid.uuid4().hex[:6]}"
        stop = await RouteService(db_session).create_stop(
            name=name,
            code=None,
            latitude=9.5,
            longitude=-1.5,
            address=None,
            city="Accra",
            region=None,
        )
        place = _place(other_names=("Kwame Nkrumah Circle",), already_on_server=name)
        before = await _count(db_session)

        outcome = await import_places(db_session, [place])
        again = await import_places(db_session, [place])

        assert outcome.named == [name]
        assert again.named == []
        assert stop.other_names == ["Kwame Nkrumah Circle"]
        assert await _count(db_session) == before


class TestDemoStops:
    async def test_the_seed_adds_the_road_to_kasoa(self, db_session: AsyncSession) -> None:
        ids = await ensure_stops(db_session)

        assert {code for route in ROUTES for code in route.stops} <= set(ids)
        kasoa = await _stop(db_session, "CR-KASOA")
        assert kasoa.slug
        assert kasoa.other_names == ["Kasoa Station", "Kasua"]
        circle = await _stop(db_session, "ACC-CIR")
        assert "Kwame Nkrumah Circle" in circle.other_names
        assert await ensure_stops(db_session) == ids
        assert len({ids[code] for code in KASOA_ROAD}) == len(KASOA_ROAD)

    async def test_moves_a_stop_left_where_it_was_misplaced_but_not_one_an_admin_moved(
        self, db_session: AsyncSession
    ) -> None:
        service = RouteService(db_session)
        for code, name, latitude, longitude in [
            ("ACC-AIR", "Accra Airport Junction", 5.6052, -0.1718),  # the old seed's spot
            ("ACC-MAD", "Accra Madina", 5.6750, -0.1700),  # an admin's
        ]:
            await service.create_stop(
                name=name,
                code=code,
                latitude=latitude,
                longitude=longitude,
                address=None,
                city="Accra",
                region="Greater Accra",
            )

        await ensure_stops(db_session)

        airport = wkb_to_latlng((await _stop(db_session, "ACC-AIR")).location)
        madina = wkb_to_latlng((await _stop(db_session, "ACC-MAD")).location)
        assert airport is not None
        assert madina is not None
        assert haversine_distance_km(*airport, 5.62237, -0.17949) < 0.01
        assert madina == pytest.approx((5.6750, -0.1700))

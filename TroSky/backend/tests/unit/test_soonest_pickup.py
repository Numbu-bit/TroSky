"""When a vehicle should be at the pickup, and ranking a search by it (G42)."""

from __future__ import annotations

import uuid
from datetime import UTC, datetime, timedelta
from decimal import Decimal
from types import SimpleNamespace

import pytest

from app.models.trips import TripStatus
from app.repositories.route_geometry import RouteGeometry, RoutePoint
from app.services.trip_search_service import _reaches_at, _sort_key

NOW = datetime(2026, 12, 20, 8, 0, tzinfo=UTC)
MADINA, LEGON, CIRCLE = uuid.uuid4(), uuid.uuid4(), uuid.uuid4()
LATE_AFTER = 15  # TRIP_NOT_STARTED_ALERT_MINUTES


def _at(minutes: int) -> datetime:
    return NOW + timedelta(minutes=minutes)


def _reaches(
    departs: int,
    *,
    status: TripStatus = TripStatus.SCHEDULED,
    to_pickup: int | None = 20,
    eta: int | None = None,
) -> datetime | None:
    summary = SimpleNamespace(scheduled_departure_at=_at(departs), status=status)
    late_after = timedelta(minutes=LATE_AFTER)
    return _reaches_at(summary, to_pickup, eta, NOW, late_after=late_after)  # type: ignore[arg-type]


class TestReachesPickupAt:
    def test_not_set_off_yet(self) -> None:
        assert _reaches(15) == _at(35)

    def test_at_the_first_stop_it_is_the_departure(self) -> None:
        assert _reaches(15, to_pickup=0) == _at(15)

    @pytest.mark.parametrize("status", [TripStatus.SCHEDULED, TripStatus.BOARDING])
    @pytest.mark.parametrize("late", [1, LATE_AFTER])
    def test_a_little_late_leaving_goes_from_now(self, status: TripStatus, late: int) -> None:
        assert _reaches(-late, status=status) == _at(20)

    @pytest.mark.parametrize("status", [TripStatus.SCHEDULED, TripStatus.BOARDING])
    @pytest.mark.parametrize("late", [LATE_AFTER + 1, 98])
    def test_long_late_leaving_cannot_be_told(self, status: TripStatus, late: int) -> None:
        """Not "now": it may not come at all (staging's demo trips, 20 Dec)."""
        assert _reaches(-late, status=status) is None

    def test_long_late_but_seen_at_the_stop(self) -> None:
        # Boarding with its phone sending: the live ETA, which waits for
        # nothing once the departure time is past.
        assert _reaches(-98, status=TripStatus.BOARDING, eta=12) == _at(12)

    def test_on_the_road_the_live_eta_wins(self) -> None:
        assert _reaches(-30, status=TripStatus.IN_PROGRESS, eta=4) == _at(4)
        assert _reaches(-30, status=TripStatus.IN_PROGRESS, eta=0) == NOW

    def test_on_the_road_without_a_position_goes_by_the_timetable(self) -> None:
        assert _reaches(-5, status=TripStatus.IN_PROGRESS) == _at(15)

    def test_but_not_once_the_timetable_is_behind_us(self) -> None:
        assert _reaches(-30, status=TripStatus.IN_PROGRESS) is None

    def test_a_stop_never_timed(self) -> None:
        assert _reaches(15, to_pickup=None) is None
        assert _reaches(-5, to_pickup=None, status=TripStatus.IN_PROGRESS, eta=3) == _at(3)


def _geometry(legon_minutes: int | None, *, first_stop_listed: bool = True) -> RouteGeometry:
    def point(stop_id: uuid.UUID, minutes: int | None) -> RoutePoint:
        return RoutePoint(stop_id, "Stop", None, minutes, None, None)

    return RouteGeometry(
        route_id=uuid.uuid4(),
        route_name="Madina - Circle",
        origin_stop_id=MADINA,
        destination_stop_id=CIRCLE,
        route_km=Decimal("20"),
        duration_minutes=40,
        points=(
            point(MADINA, 0 if first_stop_listed else None),
            point(LEGON, legon_minutes),
            point(CIRCLE, 40),
        ),
        fare_distances={},
    )


class TestMinutesFromStart:
    def test_each_stop(self) -> None:
        geometry = _geometry(18)
        assert [geometry.minutes_from_start(stop) for stop in (MADINA, LEGON, CIRCLE)] == [
            0,
            18,
            40,
        ]

    def test_the_first_stop_is_zero_even_untimed(self) -> None:
        assert _geometry(18, first_stop_listed=False).minutes_from_start(MADINA) == 0

    def test_unknown(self) -> None:
        assert _geometry(None).minutes_from_start(LEGON) is None
        assert _geometry(18).minutes_from_start(uuid.uuid4()) is None


def _offer(name: str, *, departs: int, reaches: int | None, passed: bool = False):
    return SimpleNamespace(
        name=name,
        summary=SimpleNamespace(scheduled_departure_at=_at(departs)),
        reaches_pickup_at=None if reaches is None else _at(reaches),
        has_passed_pickup=passed,
    )


class TestSoonestSort:
    OFFERS = (
        _offer("gone past", departs=-60, reaches=None, passed=True),
        _offer("no telling, leaves later", departs=50, reaches=None),
        _offer("no telling", departs=-40, reaches=None),
        _offer("due out first, far away", departs=5, reaches=45),
        _offer("already near", departs=-20, reaches=3),
        _offer("starts at the pickup", departs=10, reaches=10),
        _offer("reaches it with the one before, leaves later", departs=12, reaches=45),
    )

    def _names(self, sort: str) -> list[str]:
        ranked = sorted(self.OFFERS, key=lambda offer: _sort_key(offer, sort))  # type: ignore[arg-type]
        return [offer.name for offer in ranked]

    def test_first_to_the_pickup_comes_first(self) -> None:
        assert self._names("soonest") == [
            "already near",
            "starts at the pickup",
            "due out first, far away",
            "reaches it with the one before, leaves later",
            "no telling",
            "no telling, leaves later",
            "gone past",
        ]

    def test_the_departure_sort_is_as_it_was(self) -> None:
        assert self._names("departure")[:3] == [
            "no telling",
            "already near",
            "due out first, far away",
        ]
        assert self._names("departure")[-1] == "gone past"

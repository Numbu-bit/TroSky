"""Fleet owners' fixes: replacing a seat map once bookings used it, switching
a vehicle or fleet off, a new seat count sending a vehicle back for review,
and emptying make, model and year."""

from __future__ import annotations

from datetime import UTC, datetime, timedelta

import pytest
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import ConflictError
from app.models.bookings import BookingPassenger
from app.models.drivers import ApprovalStatus
from app.models.trips import TripStatus
from app.models.vehicles import SeatType, Vehicle, VehicleSeat, VehicleSeatLayout
from app.repositories.trip_repository import TripRepository
from app.repositories.vehicle_repository import VehicleRepository
from app.schemas.fleet import (
    FleetUpdateRequest,
    SeatInput,
    SeatLayoutRequest,
    VehicleUpdateRequest,
)
from app.services.trip_service import TripService
from tests.integration.scenarios import TripScenario, book, build_trip_scenario, fleet_service

pytestmark = [pytest.mark.integration, pytest.mark.asyncio]


async def _scenario(session: AsyncSession, make_user) -> TripScenario:
    return await build_trip_scenario(
        session, make_user, departure=datetime.now(UTC) + timedelta(hours=1), seats=4
    )


def _layout(seats: int) -> SeatLayoutRequest:
    return SeatLayoutRequest(
        name="New seats",
        rows=seats,
        columns=1,
        seats=[
            SeatInput(
                seat_number=f"B{n}", row_number=n, column_number=1, seat_type=SeatType.STANDARD
            )
            for n in range(1, seats + 1)
        ],
    )


async def _searched(session: AsyncSession, scenario: TripScenario) -> bool:
    """Whether a passenger searching along the route finds the trip."""
    found, _ = await TripRepository(session).search(
        origin_stop_ids=[scenario.stop_ids[0]],
        destination_stop_id=scenario.stop_ids[2],
        departure_after=datetime.now(UTC),
        departure_before=datetime.now(UTC) + timedelta(hours=3),
        statuses=[TripStatus.SCHEDULED],
        limit=50,
        offset=0,
    )
    return scenario.trip_id in [trip.id for trip in found]


async def _finish(session: AsyncSession, scenario: TripScenario) -> None:
    trip = await TripRepository(session).get_by_id(scenario.trip_id)
    assert trip is not None
    trip.status = TripStatus.COMPLETED
    await session.flush()


class TestSeatMapOnceUsed:
    async def test_refused_while_a_trip_not_over_holds_a_seat(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario = await _scenario(db_session, make_user)
        await book(db_session, (await make_user()).id, scenario, seat=0)

        with pytest.raises(ConflictError) as refused:
            await fleet_service(db_session).set_seat_layout(
                scenario.owner_user_id, scenario.vehicle_id, _layout(4)
            )

        assert refused.value.code == "SEAT_LAYOUT_IN_USE"
        assert refused.value.details == {"trip_ids": [str(scenario.trip_id)]}

    async def test_after_the_trip_the_old_map_is_kept_for_its_bookings(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario = await _scenario(db_session, make_user)
        booking = await book(db_session, (await make_user()).id, scenario, seat=0)
        await _finish(db_session, scenario)

        layout, seats = await fleet_service(db_session).set_seat_layout(
            scenario.owner_user_id, scenario.vehicle_id, _layout(3)
        )

        layouts = list(
            await db_session.scalars(
                select(VehicleSeatLayout).where(VehicleSeatLayout.vehicle_id == scenario.vehicle_id)
            )
        )
        current = await VehicleRepository(db_session).get_seat_layout(scenario.vehicle_id)
        seat_number = await db_session.scalar(
            select(VehicleSeat.seat_number)
            .join(BookingPassenger, BookingPassenger.seat_id == VehicleSeat.id)
            .where(BookingPassenger.booking_id == booking.id)
        )
        assert len(layouts) == 2
        assert current is not None
        assert current.id == layout.id
        assert [s.seat_number for s in seats] == ["B1", "B2", "B3"]
        assert [x.retired_at is not None for x in layouts if x.id != layout.id] == [True]
        assert seat_number == "A1"  # the past booking still has its seat

    async def test_a_map_nobody_booked_is_simply_replaced(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario = await _scenario(db_session, make_user)
        await fleet_service(db_session).set_seat_layout(
            scenario.owner_user_id, scenario.vehicle_id, _layout(4)
        )
        count = len(
            list(
                await db_session.scalars(
                    select(VehicleSeatLayout.id).where(
                        VehicleSeatLayout.vehicle_id == scenario.vehicle_id
                    )
                )
            )
        )
        assert count == 1


class TestSwitchedOff:
    @pytest.mark.parametrize("what", ["vehicle", "fleet"])
    async def test_no_new_bookings_or_trips_and_hidden_from_search(
        self, db_session: AsyncSession, make_user, what: str
    ) -> None:
        scenario = await _scenario(db_session, make_user)
        service = fleet_service(db_session)
        found_before = await _searched(db_session, scenario)
        if what == "vehicle":
            await service.update_vehicle(
                scenario.owner_user_id, scenario.vehicle_id, VehicleUpdateRequest(is_active=False)
            )
        else:
            await service.update_fleet(
                scenario.owner_user_id, scenario.fleet_id, FleetUpdateRequest(is_active=False)
            )

        with pytest.raises(ConflictError) as booking:
            await book(db_session, (await make_user()).id, scenario, seat=0)
        with pytest.raises(ConflictError) as assigning:
            await TripService(db_session).assign_vehicle(
                scenario.trip_id, scenario.vehicle_id, assigned_by=None
            )

        assert booking.value.code == assigning.value.code == "VEHICLE_OUT_OF_SERVICE"
        assert found_before
        assert not await _searched(db_session, scenario)

    async def test_switched_back_on_it_books_again(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario = await _scenario(db_session, make_user)
        service = fleet_service(db_session)
        for active in (False, True):
            await service.update_vehicle(
                scenario.owner_user_id, scenario.vehicle_id, VehicleUpdateRequest(is_active=active)
            )
        booking = await book(db_session, (await make_user()).id, scenario, seat=0)
        assert booking.trip_id == scenario.trip_id


class TestVehicleDetails:
    async def test_make_model_and_year_can_be_emptied(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario = await _scenario(db_session, make_user)
        service = fleet_service(db_session)
        await service.update_vehicle(
            scenario.owner_user_id,
            scenario.vehicle_id,
            VehicleUpdateRequest(make="Toyota", model="Hiace", year=2019),
        )

        vehicle = await service.update_vehicle(
            scenario.owner_user_id,
            scenario.vehicle_id,
            VehicleUpdateRequest.model_validate({"make": None, "model": "  ", "year": None}),
        )

        assert (vehicle.make, vehicle.model, vehicle.year) == (None, None, None)

    async def test_fields_not_sent_are_kept(self, db_session: AsyncSession, make_user) -> None:
        scenario = await _scenario(db_session, make_user)
        service = fleet_service(db_session)
        await service.update_vehicle(
            scenario.owner_user_id, scenario.vehicle_id, VehicleUpdateRequest(make="Toyota")
        )
        vehicle = await service.update_vehicle(
            scenario.owner_user_id, scenario.vehicle_id, VehicleUpdateRequest(model="Hiace")
        )
        assert (vehicle.make, vehicle.model) == ("Toyota", "Hiace")


class TestSeatCount:
    async def test_a_new_seat_count_sends_it_back_for_review(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario = await _scenario(db_session, make_user)
        vehicle = await fleet_service(db_session).update_vehicle(
            scenario.owner_user_id, scenario.vehicle_id, VehicleUpdateRequest(capacity=14)
        )
        assert (vehicle.capacity, vehicle.status) == (14, ApprovalStatus.PENDING)

    async def test_the_same_seat_count_changes_nothing(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario = await _scenario(db_session, make_user)
        current = await db_session.get(Vehicle, scenario.vehicle_id)
        assert current is not None
        vehicle = await fleet_service(db_session).update_vehicle(
            scenario.owner_user_id,
            scenario.vehicle_id,
            VehicleUpdateRequest(capacity=current.capacity),
        )
        assert vehicle.status == ApprovalStatus.APPROVED

    async def test_refused_below_the_seat_map_or_with_seats_held(
        self, db_session: AsyncSession, make_user
    ) -> None:
        scenario = await _scenario(db_session, make_user)
        service = fleet_service(db_session)
        with pytest.raises(ConflictError) as below:
            await service.update_vehicle(
                scenario.owner_user_id, scenario.vehicle_id, VehicleUpdateRequest(capacity=2)
            )
        await book(db_session, (await make_user()).id, scenario, seat=0)
        with pytest.raises(ConflictError) as held:
            await service.update_vehicle(
                scenario.owner_user_id, scenario.vehicle_id, VehicleUpdateRequest(capacity=20)
            )

        assert below.value.code == "SEAT_LAYOUT_EXCEEDS_CAPACITY"
        assert held.value.code == "VEHICLE_SEATS_IN_USE"
        vehicle = await db_session.get(Vehicle, scenario.vehicle_id)
        assert vehicle is not None
        assert vehicle.status == ApprovalStatus.APPROVED

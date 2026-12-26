"""A realistic trip for tests of the list and read endpoints.

Built through the services an admin, a fleet owner and a driver would use: a
three-stop route (Madina -> Legon -> Circle), an approved driver and an
approved 4-seat minibus with a seat layout, and a trip with both assigned.
Not a test module itself (no ``test_`` prefix), so pytest does not collect
it.
"""

from __future__ import annotations

import uuid
from dataclasses import dataclass
from datetime import UTC, date, datetime, timedelta
from decimal import Decimal

from sqlalchemy.ext.asyncio import AsyncSession

from app.models.bookings import Booking
from app.models.drivers import DocumentStatus, DriverDocument
from app.models.payments import Payment, PaymentPurpose, PaymentStatus
from app.models.tickets import TicketStatus
from app.models.vehicles import VehicleDocument, VehicleType
from app.providers.payments.base import PaymentChannel
from app.providers.storage.malware_scan import NoOpMalwareScanner
from app.providers.storage.sandbox import SandboxStorageProvider
from app.repositories.payment_repository import PaymentRepository
from app.repositories.ticket_repository import TicketRepository
from app.schemas.booking import BookingCreateRequest, PassengerInput
from app.schemas.driver import DriverRegisterRequest
from app.schemas.fleet import (
    FleetCreateRequest,
    FleetOwnerRegisterRequest,
    SeatInput,
    SeatLayoutRequest,
    VehicleCreateRequest,
)
from app.services.booking_service import BookingService
from app.services.driver_papers import REQUIRED_PAPERS
from app.services.driver_service import DriverService
from app.services.fleet_service import FleetService
from app.services.route_service import RouteService
from app.services.trip_service import TripService
from app.services.vehicle_papers import REQUIRED_VEHICLE_PAPERS


@dataclass(frozen=True)
class TripScenario:
    trip_id: uuid.UUID
    route_id: uuid.UUID
    route_name: str
    stop_ids: list[uuid.UUID]  # along the route: Madina, Legon, Circle
    stop_names: list[str]
    driver_user_id: uuid.UUID
    driver_id: uuid.UUID
    owner_user_id: uuid.UUID
    fleet_id: uuid.UUID
    vehicle_id: uuid.UUID
    registration_number: str
    seat_ids: list[uuid.UUID]  # labelled A1, A2, ...


def fleet_service(session: AsyncSession) -> FleetService:
    return FleetService(session, SandboxStorageProvider(), NoOpMalwareScanner())


def driver_service(session: AsyncSession) -> DriverService:
    return DriverService(session, SandboxStorageProvider(), NoOpMalwareScanner())


async def add_approved_papers(session: AsyncSession, driver_id: uuid.UUID) -> None:
    """The licence, Ghana Card and profile photo a driver can't be approved
    without, each already approved."""
    for document_type in REQUIRED_PAPERS:
        session.add(
            DriverDocument(
                driver_id=driver_id,
                document_type=document_type,
                storage_key=f"drivers/{driver_id}/documents/{document_type.value}.jpg",
                original_filename=f"{document_type.value}.jpg",
                mime_type="image/jpeg",
                file_size_bytes=100,
                status=DocumentStatus.APPROVED,
            )
        )
    await session.flush()


async def add_approved_vehicle_papers(session: AsyncSession, vehicle_id: uuid.UUID) -> None:
    """The registration, insurance and roadworthiness certificate a vehicle
    can't be approved without, each already approved."""
    for document_type in REQUIRED_VEHICLE_PAPERS:
        session.add(
            VehicleDocument(
                vehicle_id=vehicle_id,
                document_type=document_type,
                storage_key=f"vehicles/{vehicle_id}/documents/{document_type.value}.pdf",
                original_filename=f"{document_type.value}.pdf",
                mime_type="application/pdf",
                file_size_bytes=100,
                status=DocumentStatus.APPROVED,
            )
        )
    await session.flush()


async def approved_driver(session: AsyncSession, make_user, **user_fields: object):
    """An approved driver; returns ``(user, driver)``."""
    user = await make_user(**user_fields)
    drivers = driver_service(session)
    driver = await drivers.register(
        user.id,
        DriverRegisterRequest(
            license_number=f"GHA-{uuid.uuid4().hex[:8]}",
            license_expiry=date.today() + timedelta(days=365),
        ),
    )
    await add_approved_papers(session, driver.id)
    await drivers.approve(driver.id, reviewer_id=(await make_user()).id, notes=None)
    return user, driver


async def build_trip_scenario(
    session: AsyncSession, make_user, *, departure: datetime, seats: int = 4
) -> TripScenario:
    suffix = uuid.uuid4().hex[:6]
    routes = RouteService(session)
    stops = [
        await routes.create_stop(
            name=f"{name}-{suffix}",
            code=None,
            latitude=5.6 + index / 10,
            longitude=-1.0,
            address=None,
            city=None,
            region=None,
        )
        for index, name in enumerate(("Madina", "Legon", "Circle"))
    ]
    route = await routes.create_route(
        name=f"Madina-Circle-{suffix}",
        origin_stop_id=stops[0].id,
        destination_stop_id=stops[2].id,
        distance_km=Decimal("20"),
        estimated_duration_minutes=40,
        intermediate_stop_ids=[stops[1].id],
        created_by=None,
    )

    return await _staffed_trip(
        session,
        make_user,
        route_id=route.id,
        route_name=route.name,
        stops=[(stop.id, stop.name) for stop in stops],
        departure=departure,
        seats=seats,
    )


async def another_trip(
    session: AsyncSession, make_user, scenario: TripScenario, *, departure: datetime, seats: int = 4
) -> TripScenario:
    """A second trip on the scenario's route, with its own driver and
    vehicle: somewhere for a booking to go when it is moved."""
    return await _staffed_trip(
        session,
        make_user,
        route_id=scenario.route_id,
        route_name=scenario.route_name,
        stops=list(zip(scenario.stop_ids, scenario.stop_names, strict=True)),
        departure=departure,
        seats=seats,
    )


async def _staffed_trip(
    session: AsyncSession,
    make_user,
    *,
    route_id: uuid.UUID,
    route_name: str,
    stops: list[tuple[uuid.UUID, str]],
    departure: datetime,
    seats: int,
) -> TripScenario:
    suffix = uuid.uuid4().hex[:6]
    driver_user, driver = await approved_driver(session, make_user)

    fleets = fleet_service(session)
    owner = await make_user()
    await fleets.register(owner.id, FleetOwnerRegisterRequest(business_name=f"Co {suffix}"))
    fleet = await fleets.create_fleet(owner.id, FleetCreateRequest(name=f"Fleet {suffix}"))
    registration = f"GR-{uuid.uuid4().hex[:6].upper()}"
    vehicle = await fleets.create_vehicle(
        owner.id,
        fleet.id,
        VehicleCreateRequest(
            registration_number=registration, vehicle_type=VehicleType.MINIBUS, capacity=seats
        ),
    )
    _, seat_rows = await fleets.set_seat_layout(
        owner.id,
        vehicle.id,
        SeatLayoutRequest(
            rows=1,
            columns=seats,
            seats=[
                SeatInput(seat_number=f"A{i + 1}", row_number=1, column_number=i + 1)
                for i in range(seats)
            ],
        ),
    )
    await add_approved_vehicle_papers(session, vehicle.id)
    await fleets.approve_vehicle(vehicle.id, reviewer_id=(await make_user()).id, notes=None)

    trips = TripService(session)
    trip = await trips.create_trip(
        route_id=route_id,
        route_schedule_id=None,
        scheduled_departure_at=departure,
        scheduled_arrival_at=None,
        fare_amount=Decimal("8.00"),
        created_by=None,
    )
    await trips.assign_vehicle(trip.id, vehicle.id, assigned_by=None)
    await trips.assign_driver(trip.id, driver.id, assigned_by=None)

    return TripScenario(
        trip_id=trip.id,
        route_id=route_id,
        route_name=route_name,
        stop_ids=[stop_id for stop_id, _ in stops],
        stop_names=[name for _, name in stops],
        driver_user_id=driver_user.id,
        driver_id=driver.id,
        owner_user_id=owner.id,
        fleet_id=fleet.id,
        vehicle_id=vehicle.id,
        registration_number=registration,
        seat_ids=[seat.id for seat in seat_rows],
    )


async def book(
    session: AsyncSession,
    passenger_id: uuid.UUID,
    scenario: TripScenario,
    *,
    seat: int,
    origin: uuid.UUID | None = None,
    destination: uuid.UUID | None = None,
    name: str = "Ama Owusu",
    phone: str | None = None,
    confirm: bool = True,
) -> Booking:
    """Book one seat; confirmed (paid, ticket issued) unless ``confirm`` is
    False, in which case the seat is only held."""
    service = BookingService(session)
    booking = await service.create_booking(
        passenger_id,
        BookingCreateRequest(
            trip_id=scenario.trip_id,
            passengers=[
                PassengerInput(seat_id=scenario.seat_ids[seat], full_name=name, phone_number=phone)
            ],
            origin_stop_id=origin,
            destination_stop_id=destination,
        ),
        idempotency_key=None,
    )
    if confirm:
        booking = await service.confirm_booking(booking.id)
    return booking


async def pay_for(session: AsyncSession, booking: Booking) -> Payment:
    """``book`` confirms without any money; this is the money."""
    payment = await PaymentRepository(session).create_payment(
        user_id=booking.passenger_id,
        booking_id=booking.id,
        purpose=PaymentPurpose.BOOKING_PAYMENT,
        channel=PaymentChannel.WALLET,
        amount=booking.total_amount,
        payer_phone_number=None,
        internal_reference=f"PAY-{uuid.uuid4().hex[:12]}",
        idempotency_key=None,
        idempotency_request_hash=None,
        status=PaymentStatus.SUCCESSFUL,
    )
    payment.completed_at = datetime.now(UTC)
    await session.flush()
    return payment


async def scan_tickets(
    session: AsyncSession, booking_id: uuid.UUID, *, by: uuid.UUID, count: int | None = None
) -> None:
    """The driver ``by`` scans the booking's tickets, or ``count`` of them."""
    tickets = TicketRepository(session)
    for ticket in (await tickets.list_for_booking(booking_id))[:count]:
        await tickets.set_status(ticket, new_status=TicketStatus.VALIDATED, validated_by=by)

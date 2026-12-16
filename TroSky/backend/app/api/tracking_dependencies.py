"""A trip while it is moving: live location, and safety (SOS, incidents)."""

from __future__ import annotations

from typing import Annotated

from fastapi import Depends

from app.api.common_dependencies import DbSession, RedisClient
from app.api.trip_dependencies import get_ticket_service, get_trip_service
from app.services.boarding_service import BoardingService
from app.services.driver_availability_service import DriverAvailabilityService
from app.services.safety_service import SafetyService
from app.services.system_settings_service import effective_settings
from app.services.ticket_service import TicketService
from app.services.tracking_service import TrackingService
from app.services.trip_autopilot import TripAutopilot
from app.services.trip_service import TripService


async def get_tracking_service(db: DbSession, redis: RedisClient) -> TrackingService:
    # The live-update interval is an admin setting.
    return TrackingService(db, redis, await effective_settings(db))


async def get_trip_autopilot(db: DbSession, redis: RedisClient) -> TripAutopilot:
    return TripAutopilot(db, redis, await effective_settings(db))


def get_safety_service(db: DbSession) -> SafetyService:
    return SafetyService(db)


TrackingServiceDep = Annotated[TrackingService, Depends(get_tracking_service)]


async def get_boarding_service(
    db: DbSession,
    tracking: TrackingServiceDep,
    trips: Annotated[TripService, Depends(get_trip_service)],
    tickets: Annotated[TicketService, Depends(get_ticket_service)],
) -> BoardingService:
    return BoardingService(
        db, trips=trips, tickets=tickets, tracking=tracking, settings=await effective_settings(db)
    )


def get_driver_availability_service(db: DbSession) -> DriverAvailabilityService:
    return DriverAvailabilityService(db)


BoardingServiceDep = Annotated[BoardingService, Depends(get_boarding_service)]
DriverAvailabilityServiceDep = Annotated[
    DriverAvailabilityService, Depends(get_driver_availability_service)
]
SafetyServiceDep = Annotated[SafetyService, Depends(get_safety_service)]
TripAutopilotDep = Annotated[TripAutopilot, Depends(get_trip_autopilot)]

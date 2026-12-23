"""The passenger journey: finding a trip, booking it, riding it, rating it."""

from __future__ import annotations

from typing import Annotated

from fastapi import Depends

from app.api.common_dependencies import DbSession, RedisClient
from app.services.alighting_service import AlightingService
from app.services.booking_acceptance_service import BookingAcceptanceService
from app.services.booking_service import BookingService
from app.services.no_show_service import NoShowService
from app.services.rating_service import RatingService
from app.services.route_request_service import RouteRequestService
from app.services.route_service import RouteService
from app.services.system_settings_service import effective_settings
from app.services.ticket_service import TicketService
from app.services.trip_search_service import TripSearchService
from app.services.trip_service import TripService
from app.services.waiting_list_service import WaitingListService


def get_route_service(db: DbSession, redis: RedisClient) -> RouteService:
    return RouteService(db, redis)


# Services whose behaviour admins can tune (fees, holds, driver share, fare
# sharing) get the settings with those changes applied.
async def get_trip_service(db: DbSession) -> TripService:
    return TripService(db, await effective_settings(db))


async def get_booking_service(db: DbSession, redis: RedisClient) -> BookingService:
    return BookingService(db, redis, await effective_settings(db))


async def get_trip_search_service(db: DbSession, redis: RedisClient) -> TripSearchService:
    return TripSearchService(db, redis, await effective_settings(db))


async def get_booking_acceptance_service(
    db: DbSession, redis: RedisClient
) -> BookingAcceptanceService:
    return BookingAcceptanceService(db, redis, await effective_settings(db))


async def get_alighting_service(db: DbSession, redis: RedisClient) -> AlightingService:
    return AlightingService(db, redis, await effective_settings(db))


async def get_no_show_service(db: DbSession, redis: RedisClient) -> NoShowService:
    return NoShowService(db, redis, await effective_settings(db))


async def get_waiting_list_service(db: DbSession, redis: RedisClient) -> WaitingListService:
    return WaitingListService(db, redis, await effective_settings(db))


def get_route_request_service(db: DbSession) -> RouteRequestService:
    return RouteRequestService(db)


def get_ticket_service(db: DbSession) -> TicketService:
    return TicketService(db)


def get_rating_service(db: DbSession) -> RatingService:
    return RatingService(db)


RouteServiceDep = Annotated[RouteService, Depends(get_route_service)]
TripServiceDep = Annotated[TripService, Depends(get_trip_service)]
TripSearchServiceDep = Annotated[TripSearchService, Depends(get_trip_search_service)]
BookingServiceDep = Annotated[BookingService, Depends(get_booking_service)]
BookingAcceptanceServiceDep = Annotated[
    BookingAcceptanceService, Depends(get_booking_acceptance_service)
]
AlightingServiceDep = Annotated[AlightingService, Depends(get_alighting_service)]
NoShowServiceDep = Annotated[NoShowService, Depends(get_no_show_service)]
WaitingListServiceDep = Annotated[WaitingListService, Depends(get_waiting_list_service)]
RouteRequestServiceDep = Annotated[RouteRequestService, Depends(get_route_request_service)]
TicketServiceDep = Annotated[TicketService, Depends(get_ticket_service)]
RatingServiceDep = Annotated[RatingService, Depends(get_rating_service)]

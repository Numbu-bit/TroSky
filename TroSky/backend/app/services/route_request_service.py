"""Rides passengers would like TroSky to run. The team sees them counted by
pair, never who asked, and decides for everyone who asked at once."""

from __future__ import annotations

import unicodedata
import uuid

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings, get_settings
from app.core.exceptions import NotFoundError, ValidationAppError
from app.core.logging import get_logger
from app.models.demand import RouteRequest, RouteRequestStatus
from app.models.notifications import NotificationTopic
from app.repositories.demand_repository import RouteRequestRepository
from app.services.notification_service import NotificationService

logger = get_logger(__name__)

_OWN_LIMIT = 50


def pair_key(origin: str, destination: str) -> str:
    """ "Kasoa Toll-Booth" and "kasoa  toll booth" are the same place."""
    return f"{_fold(origin)}>{_fold(destination)}"


def _fold(name: str) -> str:
    plain = unicodedata.normalize("NFKD", name)
    kept = "".join(
        c if c.isalnum() else " " for c in plain if not unicodedata.combining(c)
    ).casefold()
    return " ".join(kept.split())[:120]


class RouteRequestService:
    def __init__(self, session: AsyncSession, settings: Settings | None = None) -> None:
        self._requests = RouteRequestRepository(session)
        self._notifications = NotificationService(session, settings or get_settings())

    async def ask(
        self, user_id: uuid.UUID, *, origin_name: str, destination_name: str, note: str | None
    ) -> RouteRequest:
        key = pair_key(origin_name, destination_name)
        origin, _, destination = key.partition(">")
        if len(origin) < 2 or len(destination) < 2:
            raise ValidationAppError("Name both places.", code="PLACE_NAME_NEEDED")
        if origin == destination:
            raise ValidationAppError("Choose two different places.", code="SAME_PLACE")
        request = await self._requests.ask(
            user_id=user_id,
            origin_name=origin_name,
            destination_name=destination_name,
            pair_key=key,
            note=note,
        )
        logger.info("route_requested", request_id=str(request.id))
        return request

    async def list_own(self, user_id: uuid.UUID) -> list[RouteRequest]:
        return await self._requests.list_for_user(user_id, limit=_OWN_LIMIT)

    async def decide(self, key: str, status: RouteRequestStatus) -> int:
        """Set it for everyone who asked; they hear when it runs. Returns
        how many requests changed."""
        if not await self._requests.exists(key):
            raise NotFoundError("Nobody asked for this ride.")
        changed = await self._requests.decide(key, status)
        if status == RouteRequestStatus.ADDED:
            for request in changed:
                await self._notifications.notify(
                    request.user_id,
                    topic=NotificationTopic.BOOKING_UPDATES,
                    title="Your route is here",
                    body=(
                        f"You asked for {request.origin_name} to {request.destination_name}: "
                        "TroSky runs it now. Search for a ride."
                    ),
                    data={"action": "route_added"},
                )
        return len(changed)

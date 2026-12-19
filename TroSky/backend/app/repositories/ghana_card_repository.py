"""Ghana Card checks: each time a card was sent, the admin queue, and the
verified card on a person's profile."""

from __future__ import annotations

import uuid
from collections.abc import Collection
from dataclasses import dataclass
from datetime import datetime
from typing import Any

from sqlalchemy import ColumnElement, Select, and_, func, or_, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import aliased

from app.models.identity import (
    GhanaCardRequestStatus,
    GhanaCardVerification,
    User,
    UserProfile,
)


class GhanaCardRequestExistsError(Exception):
    """This person already has a request waiting, or one with this
    idempotency key."""


class GhanaCardInUseError(Exception):
    """The card already verifies another account."""


@dataclass(frozen=True, slots=True)
class VerificationRow:
    request: GhanaCardVerification
    phone_number: str
    account_created_at: datetime
    full_name: str | None
    reviewer_name: str | None


class GhanaCardRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    # ----------------------------------------------------- one person's card
    async def latest_for_user(
        self, user_id: uuid.UUID, *, status: GhanaCardRequestStatus | None = None
    ) -> GhanaCardVerification | None:
        stmt = select(GhanaCardVerification).where(GhanaCardVerification.user_id == user_id)
        if status is not None:
            stmt = stmt.where(GhanaCardVerification.status == status)
        result = await self._session.execute(
            stmt.order_by(
                GhanaCardVerification.created_at.desc(), GhanaCardVerification.id.desc()
            ).limit(1)
        )
        return result.scalar_one_or_none()

    async def get_by_idempotency_key(
        self, user_id: uuid.UUID, key: uuid.UUID
    ) -> GhanaCardVerification | None:
        result = await self._session.execute(
            select(GhanaCardVerification).where(
                GhanaCardVerification.user_id == user_id,
                GhanaCardVerification.idempotency_key == key,
            )
        )
        return result.scalar_one_or_none()

    async def count_for_user(self, user_id: uuid.UUID, *, since: datetime | None = None) -> int:
        stmt = select(func.count(GhanaCardVerification.id)).where(
            GhanaCardVerification.user_id == user_id
        )
        if since is not None:
            stmt = stmt.where(GhanaCardVerification.created_at >= since)
        return int(await self._session.scalar(stmt) or 0)

    async def add(self, request: GhanaCardVerification) -> None:
        try:
            # A savepoint, so a second request at the same moment does not
            # poison the transaction: its photos still have to be deleted.
            async with self._session.begin_nested():
                self._session.add(request)
                await self._session.flush()
        except IntegrityError as exc:
            raise GhanaCardRequestExistsError() from exc

    async def verifies_another_account(self, card_number: str, user_id: uuid.UUID) -> bool:
        found = await self._session.scalar(
            select(UserProfile.id)
            .where(
                UserProfile.ghana_card_number == card_number,
                UserProfile.ghana_card_verified_at.is_not(None),
                UserProfile.user_id != user_id,
            )
            .limit(1)
        )
        return found is not None

    async def set_verified(
        self, user_id: uuid.UUID, card_number: str, *, verified_at: datetime
    ) -> None:
        result = await self._session.execute(
            select(UserProfile).where(UserProfile.user_id == user_id)
        )
        profile = result.scalar_one()
        try:
            async with self._session.begin_nested():
                profile.ghana_card_number = card_number
                profile.ghana_card_verified_at = verified_at
                await self._session.flush()
        except IntegrityError as exc:
            raise GhanaCardInUseError() from exc

    # --------------------------------------------------------- admin's queue
    def _rows(self) -> Select[Any]:
        """Requests of accounts that still exist: a deleted account's are on
        their way out (``with_photos_to_delete``)."""
        owner, reviewer = aliased(UserProfile), aliased(UserProfile)
        return (
            select(
                GhanaCardVerification,
                User.phone_number,
                User.created_at,
                owner.full_name,
                reviewer.full_name,
            )
            .join(User, User.id == GhanaCardVerification.user_id)
            .outerjoin(owner, owner.user_id == GhanaCardVerification.user_id)
            .outerjoin(reviewer, reviewer.user_id == GhanaCardVerification.reviewed_by)
            .where(User.deleted_at.is_(None))
        )

    async def list_requests(
        self,
        *,
        statuses: Collection[GhanaCardRequestStatus] | None,
        descending: bool,
        limit: int,
        offset: int,
    ) -> tuple[list[VerificationRow], int]:
        conditions: list[ColumnElement[bool]] = [User.deleted_at.is_(None)]
        if statuses:
            conditions.append(GhanaCardVerification.status.in_(statuses))
        total = int(
            await self._session.scalar(
                select(func.count(GhanaCardVerification.id))
                .join(User, User.id == GhanaCardVerification.user_id)
                .where(*conditions)
            )
            or 0
        )
        sent = GhanaCardVerification.created_at
        rows = await self._session.execute(
            self._rows()
            .where(*conditions)
            .order_by(sent.desc() if descending else sent.asc(), GhanaCardVerification.id)
            .limit(limit)
            .offset(offset)
        )
        return [VerificationRow(*row) for row in rows.all()], total

    async def get_request(self, request_id: uuid.UUID) -> VerificationRow | None:
        row = (
            await self._session.execute(self._rows().where(GhanaCardVerification.id == request_id))
        ).first()
        return VerificationRow(*row) if row is not None else None

    async def lock_request(self, request_id: uuid.UUID) -> GhanaCardVerification | None:
        """The request, held until the transaction ends, so that two admins
        deciding at once take turns."""
        result = await self._session.execute(
            select(GhanaCardVerification)
            .join(User, User.id == GhanaCardVerification.user_id)
            .where(GhanaCardVerification.id == request_id, User.deleted_at.is_(None))
            .with_for_update(of=GhanaCardVerification)
            .execution_options(populate_existing=True)
        )
        return result.scalar_one_or_none()

    # ------------------------------------------------- photos nobody may keep
    async def with_photos_to_delete(self, *, limit: int) -> list[uuid.UUID]:
        """Rejected requests whose photos are still stored, and every request
        of a deleted account."""
        rejected_with_photos = and_(
            GhanaCardVerification.status == GhanaCardRequestStatus.REJECTED,
            or_(
                GhanaCardVerification.card_front_key.is_not(None),
                GhanaCardVerification.selfie_key.is_not(None),
            ),
        )
        rows = await self._session.scalars(
            select(GhanaCardVerification.id)
            .join(User, User.id == GhanaCardVerification.user_id)
            .where(or_(User.deleted_at.is_not(None), rejected_with_photos))
            .order_by(GhanaCardVerification.created_at)
            .limit(limit)
        )
        return list(rows.all())

    async def lock_for_purge(
        self, request_id: uuid.UUID
    ) -> tuple[GhanaCardVerification, bool] | None:
        """``(request, whether its account is deleted)``; ``None`` if gone."""
        row = (
            await self._session.execute(
                select(GhanaCardVerification, User.deleted_at)
                .join(User, User.id == GhanaCardVerification.user_id)
                .where(GhanaCardVerification.id == request_id)
                .with_for_update(of=GhanaCardVerification)
            )
        ).first()
        return (row[0], row[1] is not None) if row is not None else None

    async def delete(self, request: GhanaCardVerification) -> None:
        await self._session.delete(request)
        await self._session.flush()

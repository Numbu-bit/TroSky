"""The optional Ghana Card check: a person sends their card's number, a photo
of it and a selfie; an admin compares them and approves or rejects.

Who learns what
---------------
* The person sees only a masked number, where the check stands and, if it was
  rejected, why.
* A card that already verifies another account is taken like any other, and
  the admin is told. Refusing it on the spot would let anyone find out whether
  a card number belongs to a TroSky account.

What is kept
------------
* A rejection deletes both photos at once. If storage is down at that moment
  their keys stay on the request and the hourly purge
  (``app.workers.tasks.identity``) tries again.
* An approved card's photos stay until the account is deleted; then the same
  purge removes them with the requests.
"""

from __future__ import annotations

import hashlib
import uuid
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings, get_settings
from app.core.exceptions import (
    ConflictError,
    FileValidationError,
    ForbiddenError,
    IdempotencyConflictError,
    NotFoundError,
    ProviderError,
    ValidationAppError,
)
from app.core.logging import get_logger
from app.models.identity import (
    GhanaCardRequestStatus,
    GhanaCardStatus,
    GhanaCardVerification,
)
from app.models.notifications import NotificationTopic
from app.providers.storage.base import ObjectStorageProvider
from app.providers.storage.malware_scan import MalwareScanner
from app.repositories.ghana_card_repository import (
    GhanaCardInUseError,
    GhanaCardRepository,
    GhanaCardRequestExistsError,
    VerificationRow,
)
from app.repositories.user_repository import UserRepository
from app.services.document_service import store_uploaded_document
from app.services.notification_service import NotificationService
from app.utilities.file_validation import check_contents
from app.utilities.ghana_card import mask_card_number, parse_card_number

logger = get_logger(__name__)

PHOTO_LINK_SECONDS = 300
_EXTENSIONS = {"image/jpeg": "jpg", "image/png": "png"}


@dataclass(frozen=True, slots=True)
class Photo:
    data: bytes
    content_type: str


@dataclass(frozen=True, slots=True)
class CardStanding:
    """Where a person's card stands. The number is masked."""

    status: GhanaCardStatus
    card_number: str | None = None
    rejection_reason: str | None = None
    submitted_at: datetime | None = None
    verified_at: datetime | None = None


@dataclass(frozen=True, slots=True)
class OpenedRequest:
    row: VerificationRow
    tries: int
    verifies_another_account: bool
    card_front_url: str | None
    selfie_url: str | None
    links_expire_at: datetime


def _request_hash(card_number: str, card_front: Photo, selfie: Photo) -> str:
    digest = hashlib.sha256(card_number.encode())
    for photo in (card_front, selfie):
        digest.update(hashlib.sha256(photo.data).digest())
    return digest.hexdigest()


async def delete_photos(request: GhanaCardVerification, storage: ObjectStorageProvider) -> bool:
    """Delete a request's photos and forget their keys. ``False`` if storage
    refused one: its key stays, so the purge can find it again."""
    for name in ("card_front_key", "selfie_key"):
        key = getattr(request, name)
        if key is None:
            continue
        try:
            await storage.delete_object(key)
        except ProviderError:
            logger.warning("ghana_card_photo_not_deleted", request_id=str(request.id), photo=name)
            continue
        setattr(request, name, None)
    return request.card_front_key is None and request.selfie_key is None


class GhanaCardService:
    def __init__(self, session: AsyncSession, settings: Settings | None = None) -> None:
        self._session = session
        self._settings = settings or get_settings()
        self._cards = GhanaCardRepository(session)
        self._users = UserRepository(session)

    # ------------------------------------------------------------------
    # The person whose card it is
    # ------------------------------------------------------------------
    async def standing(self, user_id: uuid.UUID) -> CardStanding:
        user = await self._users.get_by_id(user_id)
        if user is None or user.profile is None:
            raise NotFoundError("User not found.")
        if user.profile.ghana_card_verified_at is not None:
            approved = await self._cards.latest_for_user(
                user_id, status=GhanaCardRequestStatus.APPROVED
            )
            return CardStanding(
                status=GhanaCardStatus.VERIFIED,
                card_number=mask_card_number(user.profile.ghana_card_number),
                submitted_at=approved.created_at if approved is not None else None,
                verified_at=user.profile.ghana_card_verified_at,
            )
        latest = await self._cards.latest_for_user(user_id)
        if latest is None or latest.status == GhanaCardRequestStatus.APPROVED:
            return CardStanding(status=GhanaCardStatus.UNVERIFIED)
        return CardStanding(
            status=GhanaCardStatus(latest.status.value),
            card_number=mask_card_number(latest.card_number),
            rejection_reason=latest.rejection_reason,
            submitted_at=latest.created_at,
        )

    async def submit(
        self,
        user_id: uuid.UUID,
        *,
        card_number: str,
        card_front: Photo,
        selfie: Photo,
        idempotency_key: uuid.UUID | None,
        storage: ObjectStorageProvider,
        scanner: MalwareScanner,
    ) -> CardStanding:
        number = parse_card_number(card_number)
        if number is None:
            raise ValidationAppError(
                "Enter the number as it is on your card, like GHA-123456789-0.",
                details={"param": "card_number"},
            )
        self._check_photo(card_front, param="card_front", what="photo of your card")
        self._check_photo(selfie, param="selfie", what="selfie")

        request_hash = _request_hash(number, card_front, selfie)
        if await self._already_sent(user_id, idempotency_key, request_hash):
            return await self.standing(user_id)
        await self._check_may_send(user_id)

        request = GhanaCardVerification(
            id=uuid.uuid4(),
            user_id=user_id,
            card_number=number,
            status=GhanaCardRequestStatus.PENDING,
            idempotency_key=idempotency_key,
            idempotency_request_hash=request_hash if idempotency_key is not None else None,
        )
        try:
            request.card_front_key = await self._store(
                user_id, card_front, "card-front", storage, scanner
            )
            request.selfie_key = await self._store(user_id, selfie, "selfie", storage, scanner)
            await self._cards.add(request)
        except GhanaCardRequestExistsError:
            await delete_photos(request, storage)
            # Two at once: the other one won. The same request sent twice
            # gets its answer; a different one waits its turn.
            if await self._already_sent(user_id, idempotency_key, request_hash):
                return await self.standing(user_id)
            raise self._already_waiting() from None
        except Exception:
            await delete_photos(request, storage)
            raise
        logger.info("ghana_card_sent", request_id=str(request.id), user_id=str(user_id))
        return await self.standing(user_id)

    def _check_photo(self, photo: Photo, *, param: str, what: str) -> None:
        max_bytes = self._settings.GHANA_CARD_PHOTO_MAX_SIZE_BYTES
        if photo.content_type not in _EXTENSIONS:
            raise FileValidationError(
                f"Send the {what} as a JPEG or PNG.",
                details={"param": param, "allowed_types": sorted(_EXTENSIONS)},
            )
        if len(photo.data) > max_bytes:
            raise FileValidationError(
                f"The {what} is too large. It can be up to {max_bytes // (1024 * 1024)} MB.",
                details={"param": param, "max_bytes": max_bytes, "actual_bytes": len(photo.data)},
            )
        try:
            check_contents(data=photo.data, content_type=photo.content_type)
        except FileValidationError as exc:
            raise FileValidationError(
                f"The {what} couldn't be read. Try another one.", details={"param": param}
            ) from exc

    async def _already_sent(
        self, user_id: uuid.UUID, idempotency_key: uuid.UUID | None, request_hash: str
    ) -> bool:
        if idempotency_key is None:
            return False
        earlier = await self._cards.get_by_idempotency_key(user_id, idempotency_key)
        if earlier is None:
            return False
        if earlier.idempotency_request_hash != request_hash:
            raise IdempotencyConflictError()
        return True

    async def _check_may_send(self, user_id: uuid.UUID) -> None:
        standing = await self.standing(user_id)
        if standing.status == GhanaCardStatus.VERIFIED:
            raise ConflictError(
                "Your Ghana Card is already verified.", code="GHANA_CARD_ALREADY_VERIFIED"
            )
        if standing.status == GhanaCardStatus.PENDING:
            raise self._already_waiting()
        tries = self._settings.GHANA_CARD_TRIES_PER_DAY
        since = datetime.now(UTC) - timedelta(days=1)
        if await self._cards.count_for_user(user_id, since=since) >= tries:
            raise ConflictError(
                f"You can send your card {tries} times a day. Please try again tomorrow.",
                code="GHANA_CARD_TOO_MANY_TRIES",
                details={"tries_per_day": tries},
            )

    @staticmethod
    def _already_waiting() -> ConflictError:
        return ConflictError(
            "We're already checking your Ghana Card.", code="GHANA_CARD_ALREADY_SUBMITTED"
        )

    async def _store(
        self,
        user_id: uuid.UUID,
        photo: Photo,
        name: str,
        storage: ObjectStorageProvider,
        scanner: MalwareScanner,
    ) -> str:
        # The file's own name is never used: it comes from the client, and
        # phones put dates and people's names in it.
        uploaded = await store_uploaded_document(
            storage=storage,
            scanner=scanner,
            settings=self._settings,
            key_prefix=f"identity/{user_id}",
            filename=f"{name}.{_EXTENSIONS[photo.content_type]}",
            content_type=photo.content_type,
            data=photo.data,
        )
        return uploaded.storage_key

    # ------------------------------------------------------------------
    # The admin who checks it
    # ------------------------------------------------------------------
    async def open_request(
        self, request_id: uuid.UUID, *, storage: ObjectStorageProvider
    ) -> OpenedRequest:
        """One request with links to its photos, valid for five minutes."""
        row = await self._cards.get_request(request_id)
        if row is None:
            raise NotFoundError("Verification request not found.")
        request = row.request

        async def link(key: str | None) -> str | None:
            if key is None:
                return None
            return await storage.generate_download_url(key, expires_in_seconds=PHOTO_LINK_SECONDS)

        return OpenedRequest(
            row=row,
            tries=await self._cards.count_for_user(request.user_id),
            verifies_another_account=await self._cards.verifies_another_account(
                request.card_number, request.user_id
            ),
            card_front_url=await link(request.card_front_key),
            selfie_url=await link(request.selfie_key),
            links_expire_at=datetime.now(UTC) + timedelta(seconds=PHOTO_LINK_SECONDS),
        )

    async def review(
        self,
        request_id: uuid.UUID,
        *,
        reviewer_id: uuid.UUID,
        approve: bool,
        reason: str | None,
        storage: ObjectStorageProvider,
    ) -> VerificationRow:
        """Approve the card, which verifies the account, or reject it with a
        reason, which deletes the photos. The person is told either way."""
        request = await self._cards.lock_request(request_id)
        if request is None:
            raise NotFoundError("Verification request not found.")
        if request.user_id == reviewer_id:
            raise ForbiddenError("You cannot review your own card.", code="OWN_GHANA_CARD")
        if request.status != GhanaCardRequestStatus.PENDING:
            raise ConflictError(
                "This card has already been reviewed.",
                code="GHANA_CARD_ALREADY_REVIEWED",
                details={"status": request.status.value},
            )
        if not approve and reason is None:
            raise ValidationAppError(
                "Give a reason for rejecting this card.", details={"param": "reason"}
            )

        now = datetime.now(UTC)
        if approve:
            try:
                await self._cards.set_verified(
                    request.user_id, request.card_number, verified_at=now
                )
            except GhanaCardInUseError:
                raise ConflictError(
                    "This card already verifies another account, so it can't be approved here.",
                    code="GHANA_CARD_IN_USE",
                ) from None
            request.status = GhanaCardRequestStatus.APPROVED
        else:
            request.status = GhanaCardRequestStatus.REJECTED
            request.rejection_reason = reason
        request.reviewed_by, request.reviewed_at = reviewer_id, now
        await self._session.flush()
        await self._tell(request)
        if not approve:
            # Last, once nothing above can refuse the decision any more.
            await delete_photos(request, storage)
            await self._session.flush()
        logger.info(
            "ghana_card_reviewed",
            request_id=str(request_id),
            approved=approve,
            by=str(reviewer_id),
        )
        row = await self._cards.get_request(request_id)
        if row is None:
            raise NotFoundError("Verification request not found.")
        return row

    async def _tell(self, request: GhanaCardVerification) -> None:
        if request.status == GhanaCardRequestStatus.APPROVED:
            status = GhanaCardStatus.VERIFIED
            title = "Your Ghana Card is verified"
            body = "Your profile now shows the verified badge."
        else:
            status = GhanaCardStatus.REJECTED
            title = "We couldn't verify your Ghana Card"
            reason = (request.rejection_reason or "").rstrip(" .")
            body = f"{reason}. You can send it again from your profile."
        await NotificationService(self._session).notify(
            request.user_id,
            topic=NotificationTopic.ACCOUNT,
            title=title,
            body=body,
            data={"type": "ghana_card_reviewed", "status": status.value},
        )

"""Incident reporting and SOS distress alerts.

SOS notification to emergency contacts deliberately bypasses
``NotificationService``/``NotificationPreference`` entirely: emergency
contacts are not platform users (they have no preference row to check),
and a safety-critical alert must never be silenced by an opt-out that
exists for promotional/transactional messages, not this.
"""

from __future__ import annotations

import asyncio
import uuid
from collections.abc import Callable, Sequence
from datetime import UTC, datetime, timedelta

from sqlalchemy import and_, or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.admin_events import announce
from app.core.background import run_in_background
from app.core.config import Settings, get_settings
from app.core.exceptions import (
    FileValidationError,
    ForbiddenError,
    IdempotencyConflictError,
    InvalidStateTransitionError,
    NotFoundError,
    ProviderError,
    ValidationAppError,
)
from app.core.logging import get_logger
from app.core.telemetry import SOS_EVENTS_TOTAL
from app.models.bookings import Booking, BookingStatus
from app.models.identity import UserProfile
from app.models.notifications import NotificationTopic
from app.models.safety import (
    DEFAULT_SEVERITY,
    EscalationContactType,
    Incident,
    IncidentSeverity,
    IncidentStatus,
    IncidentType,
    SosAlert,
    SosAlertStatus,
    SosEscalation,
    SosReason,
)
from app.models.vehicles import Fleet, FleetOwner
from app.providers.sms.factory import get_sms_provider
from app.providers.storage.base import ObjectStorageProvider
from app.providers.storage.malware_scan import MalwareScanner
from app.repositories.booking_repository import BookingRepository
from app.repositories.driver_repository import DriverRepository
from app.repositories.profile_repository import EmergencyContactRepository
from app.repositories.safety_repository import (
    AlreadySentError,
    IncidentRepository,
    SosAlertRepository,
)
from app.repositories.trip_repository import TripRepository
from app.repositories.trip_view_repository import TripViewRepository
from app.services.document_service import store_uploaded_document
from app.services.notification_service import NotificationService
from app.utilities.geo import latlng_to_wkt
from app.utilities.phone import mask_phone_number
from app.utilities.share_link import encode_share_token

logger = get_logger(__name__)

_PHOTO_TYPES = {"image/jpeg", "image/png"}
_CLOCK_LEEWAY = timedelta(minutes=2)

# What the operations team reads on an alert its own sender closed.
MARKED_SAFE_NOTE = "Marked safe in the app by the person who raised it."
_MARKED_SAFE_SMS = "TroSky: your contact who sent an emergency alert has told us they are safe now."

# How each kind of incident the driver reports is put to the trip's
# passengers. A passenger issue concerns one of them, so the others are not
# told of it.
_INCIDENT_FOR_PASSENGERS = {
    IncidentType.ACCIDENT: "an accident",
    IncidentType.BREAKDOWN: "a breakdown",
    IncidentType.DELAY: "a delay",
    IncidentType.SAFETY_CONCERN: "a safety concern",
    IncidentType.ROAD_HAZARD: "a hazard on the road",
    IncidentType.OTHER: "a problem on the trip",
}

_ACTIVE_BOOKING_STATUSES = (
    BookingStatus.PENDING,
    BookingStatus.PAYMENT_PENDING,
    BookingStatus.CONFIRMED,
)
# How long after getting off a passenger can still report something about the
# ride, or send an SOS from it.
_AFTER_THE_RIDE = timedelta(days=7)
_SMS_NAME_LENGTH = 40


def _name_for_text(full_name: str) -> str:
    """The name as an SOS text shows it: letters, spaces, hyphens and
    apostrophes only. Whoever types their name chooses it, and the text goes
    to other people: no links, numbers or offers in it."""
    kept = "".join(c if c.isalpha() or c in "-'\u2019" else " " for c in full_name)
    return " ".join(kept.split())[:_SMS_NAME_LENGTH]


# Turns a share token into the address of the live trip page.
ShareUrl = Callable[[str], str]


class SafetyService:
    def __init__(self, session: AsyncSession, settings: Settings | None = None) -> None:
        self._session = session
        self._settings = settings or get_settings()
        self._incidents = IncidentRepository(session)
        self._sos = SosAlertRepository(session)
        self._trips = TripRepository(session)
        self._drivers = DriverRepository(session)
        self._contacts = EmergencyContactRepository(session)

    async def _is_trip_driver(self, trip_id: uuid.UUID, user_id: uuid.UUID) -> bool:
        driver = await self._drivers.get_by_user_id(user_id)
        if driver is None:
            return False
        assignment = await self._trips.get_active_driver_assignment(trip_id)
        return assignment is not None and assignment.driver_id == driver.id

    async def _assert_trip_participant(self, trip_id: uuid.UUID, user_id: uuid.UUID) -> None:
        if await self._is_trip_driver(trip_id, user_id):
            return
        # Someone may hold several bookings on one trip: any will do.
        booked = await self._session.scalar(
            select(Booking.id)
            .where(
                Booking.trip_id == trip_id,
                Booking.passenger_id == user_id,
                or_(
                    Booking.status.in_(_ACTIVE_BOOKING_STATUSES),
                    and_(
                        Booking.status == BookingStatus.COMPLETED,
                        Booking.updated_at >= datetime.now(UTC) - _AFTER_THE_RIDE,
                    ),
                ),
            )
            .limit(1)
        )
        if booked is not None:
            return
        raise ForbiddenError("You are not a participant on this trip.")

    # ------------------------------------------------------------------
    # Incidents
    # ------------------------------------------------------------------
    async def report_incident(
        self,
        trip_id: uuid.UUID,
        *,
        reported_by: uuid.UUID,
        incident_type: IncidentType,
        severity: IncidentSeverity | None,
        description: str,
        latitude: float | None,
        longitude: float | None,
        idempotency_key: uuid.UUID | None = None,
    ) -> Incident:
        """File a report. Sent again with the same ``idempotency_key`` (the
        answer was lost), it returns the first report and tells nobody twice.
        What the reporter changed in between is saved, as long as nobody has
        started on the report: the app keeps one key while they edit."""
        if idempotency_key is not None:
            sent = await self._incidents.get_by_idempotency_key(reported_by, idempotency_key)
            if sent is not None:
                return await self._incident_sent_again(
                    sent, trip_id, incident_type, severity, description, latitude, longitude
                )
        trip = await self._trips.get_by_id(trip_id)
        if trip is None:
            raise NotFoundError("Trip not found.")
        by_driver = await self._is_trip_driver(trip_id, reported_by)
        if not by_driver:
            await self._assert_trip_participant(trip_id, reported_by)
        severity = severity or DEFAULT_SEVERITY[incident_type]

        try:
            incident = await self._incidents.create(
                trip_id=trip_id,
                reported_by=reported_by,
                incident_type=incident_type,
                severity=severity,
                description=description,
                latitude=latitude,
                longitude=longitude,
                idempotency_key=idempotency_key,
            )
        except AlreadySentError:
            # The same report, sent twice at once: the other one is saved.
            assert idempotency_key is not None
            sent = await self._incidents.get_by_idempotency_key(reported_by, idempotency_key)
            if sent is None:
                raise
            return await self._incident_sent_again(
                sent, trip_id, incident_type, severity, description, latitude, longitude
            )
        announce(
            self._session,
            "incident.reported",
            incident_id=incident.id,
            trip_id=trip_id,
            severity=severity.value,
        )
        logger.warning(
            "incident_reported",
            incident_id=str(incident.id),
            trip_id=str(trip_id),
            severity=severity.value,
        )
        if by_driver:
            await self._tell_passengers(incident)
        return incident

    async def _incident_sent_again(
        self,
        incident: Incident,
        trip_id: uuid.UUID,
        incident_type: IncidentType,
        severity: IncidentSeverity | None,
        description: str,
        latitude: float | None,
        longitude: float | None,
    ) -> Incident:
        if incident.trip_id != trip_id:
            raise IdempotencyConflictError()
        if incident.status == IncidentStatus.REPORTED:
            incident.incident_type = incident_type
            incident.severity = severity or DEFAULT_SEVERITY[incident_type]
            incident.description = description
            if latitude is not None and longitude is not None:
                incident.location = latlng_to_wkt(latitude, longitude)
            await self._session.flush()
        return incident

    async def _tell_passengers(self, incident: Incident) -> None:
        """The driver reported ``incident``: everyone booked on the trip and
        not yet off it hears of it, aboard or still waiting to board. In
        TroSky's words, never the driver's own: those are for the
        operations team."""
        what = _INCIDENT_FOR_PASSENGERS.get(incident.incident_type)
        if what is None:
            return
        notifications = NotificationService(self._session, self._settings)
        told: set[uuid.UUID] = set()
        for booking in await BookingRepository(self._session).list_confirmed_for_trip(
            incident.trip_id
        ):
            if booking.passenger_id in told:
                continue
            told.add(booking.passenger_id)
            await notifications.notify(
                booking.passenger_id,
                topic=NotificationTopic.SAFETY,
                title=f"Your driver reported {what}",
                body=(
                    "TroSky's operations team has been told and is following it up. "
                    "If you feel unsafe, use SOS in the app."
                ),
                data={
                    "type": "trip_incident",
                    "booking_id": str(booking.id),
                    "trip_id": str(incident.trip_id),
                    "incident_id": str(incident.id),
                    "incident_type": incident.incident_type.value,
                },
            )
        if told:
            logger.info("incident_passengers_told", incident_id=str(incident.id), count=len(told))

    async def attach_incident_photo(
        self,
        incident_id: uuid.UUID,
        *,
        reported_by: uuid.UUID,
        filename: str,
        content_type: str,
        data: bytes,
        storage: ObjectStorageProvider,
        scanner: MalwareScanner,
    ) -> Incident:
        """Attach the one photo an incident can carry, replacing (and
        deleting) an earlier one. Only whoever reported it may add it."""
        incident = await self.get_incident(incident_id, requesting_user_id=reported_by)
        if content_type not in _PHOTO_TYPES:
            raise FileValidationError(
                "Upload a JPEG or PNG image.", details={"allowed_types": sorted(_PHOTO_TYPES)}
            )
        limit = self._settings.INCIDENT_PHOTO_MAX_SIZE_BYTES
        if len(data) > limit:
            raise FileValidationError(
                "The photo is too large.", details={"max_bytes": limit, "actual_bytes": len(data)}
            )
        uploaded = await store_uploaded_document(
            storage=storage,
            scanner=scanner,
            settings=self._settings,
            key_prefix=f"incidents/{incident.id}",
            filename=filename,
            content_type=content_type,
            data=data,
        )
        previous = incident.photo_storage_key
        incident.photo_storage_key = uploaded.storage_key
        await self._session.flush()
        if previous and previous != uploaded.storage_key:
            try:
                await storage.delete_object(previous)
            except Exception:
                # Only costs storage: the old photo is no longer referenced.
                logger.warning("incident_previous_photo_not_deleted", incident_id=str(incident.id))
        return incident

    async def get_incident(
        self, incident_id: uuid.UUID, *, requesting_user_id: uuid.UUID, is_privileged: bool = False
    ) -> Incident:
        incident = await self._incidents.get_by_id(incident_id)
        if incident is None:
            raise NotFoundError("Incident not found.")
        if not is_privileged and incident.reported_by != requesting_user_id:
            raise NotFoundError("Incident not found.")
        return incident

    async def list_incidents(
        self, *, status: IncidentStatus | None, limit: int, offset: int
    ) -> tuple[list[Incident], int]:
        return await self._incidents.list_all(status=status, limit=limit, offset=offset)

    async def resolve_incident(
        self, incident_id: uuid.UUID, *, reviewer_id: uuid.UUID, notes: str | None
    ) -> Incident:
        incident = await self._incidents.get_for_update(incident_id)
        if incident is None:
            raise NotFoundError("Incident not found.")
        if incident.status in (IncidentStatus.RESOLVED, IncidentStatus.CLOSED):
            raise InvalidStateTransitionError(
                f"Cannot resolve an incident already in status '{incident.status.value}'."
            )
        await self._incidents.set_status(
            incident,
            new_status=IncidentStatus.RESOLVED,
            resolved_by=reviewer_id,
            resolution_notes=notes,
        )
        return incident

    # ------------------------------------------------------------------
    # SOS
    # ------------------------------------------------------------------
    async def trigger_sos(
        self,
        trip_id: uuid.UUID,
        *,
        triggered_by: uuid.UUID,
        latitude: float | None,
        longitude: float | None,
        reason: SosReason | None = None,
        idempotency_key: uuid.UUID | None = None,
        share_url: ShareUrl | None = None,
    ) -> SosAlert:
        """Raise an alert and text the emergency contacts, with who it is, the
        vehicle and (``share_url``, a paid booking) a link that follows the
        trip live. The operations team's phones are texted too, and the
        vehicle's fleet owner notified. Sent again with
        the same ``idempotency_key`` (the answer was lost), it returns the
        first alert and texts no one a second time."""
        sent = await self._sos_already_sent(triggered_by, idempotency_key, latitude, longitude)
        if sent is not None:
            return sent
        trip = await self._trips.get_by_id(trip_id)
        if trip is None:
            raise NotFoundError("Trip not found.")
        await self._assert_trip_participant(trip_id, triggered_by)

        return await self._raise_alert(
            trip_id,
            triggered_by=triggered_by,
            latitude=latitude,
            longitude=longitude,
            reason=reason,
            idempotency_key=idempotency_key,
            share_url=share_url,
        )

    async def trigger_sos_without_trip(
        self,
        *,
        triggered_by: uuid.UUID,
        latitude: float | None,
        longitude: float | None,
        reason: SosReason | None = None,
        idempotency_key: uuid.UUID | None = None,
    ) -> SosAlert:
        """An emergency outside any trip: the Home screen's SOS button. Same
        alert and the same messages to emergency contacts; there is just no
        trip to attach it to, so the location is the only context."""
        sent = await self._sos_already_sent(triggered_by, idempotency_key, latitude, longitude)
        if sent is not None:
            return sent
        return await self._raise_alert(
            None,
            triggered_by=triggered_by,
            latitude=latitude,
            longitude=longitude,
            reason=reason,
            idempotency_key=idempotency_key,
        )

    async def _raise_alert(
        self,
        trip_id: uuid.UUID | None,
        *,
        triggered_by: uuid.UUID,
        latitude: float | None,
        longitude: float | None,
        reason: SosReason | None,
        idempotency_key: uuid.UUID | None,
        share_url: ShareUrl | None = None,
    ) -> SosAlert:
        try:
            alert = await self._sos.create(
                trip_id=trip_id,
                triggered_by=triggered_by,
                latitude=latitude,
                longitude=longitude,
                reason=reason,
                idempotency_key=idempotency_key,
            )
        except AlreadySentError:
            # The same alert, sent twice at once: the other one is saved, and
            # its request texts the contacts.
            sent = await self._sos_already_sent(triggered_by, idempotency_key, latitude, longitude)
            if sent is None:
                raise
            return sent
        SOS_EVENTS_TOTAL.labels(status=alert.status.value).inc()
        logger.warning(
            "sos_triggered",
            alert_id=str(alert.id),
            trip_id=str(trip_id) if trip_id is not None else None,
        )
        self._announce(
            alert, "sos.created", latitude=latitude, longitude=longitude, reason=alert.reason
        )
        await self._tell_people(alert, latitude=latitude, longitude=longitude, share_url=share_url)
        return alert

    async def _sos_already_sent(
        self,
        triggered_by: uuid.UUID,
        idempotency_key: uuid.UUID | None,
        latitude: float | None,
        longitude: float | None,
    ) -> SosAlert | None:
        """The alert this key already raised, if any. Never refused for a
        different body: an emergency must always be answered. A position the
        first try didn't have yet is added."""
        if idempotency_key is None:
            return None
        alert = await self._sos.get_by_idempotency_key(triggered_by, idempotency_key)
        if alert is None:
            return None
        if alert.location is None and latitude is not None and longitude is not None:
            alert.location = latlng_to_wkt(latitude, longitude)
            await self._session.flush()
            self._announce(alert, "sos.updated", latitude=latitude, longitude=longitude)
        logger.info("sos_sent_again", alert_id=str(alert.id))
        return alert

    async def get_open_sos(self, user_id: uuid.UUID) -> SosAlert | None:
        """The caller's own alert that nobody has closed yet, newest first."""
        return await self._sos.latest_open_for(user_id)

    async def _tell_people(
        self,
        alert: SosAlert,
        *,
        latitude: float | None,
        longitude: float | None,
        share_url: ShareUrl | None,
    ) -> None:
        user_id = alert.triggered_by
        profile = await self._session.scalar(
            select(UserProfile).where(UserProfile.user_id == user_id)
        )
        name = _name_for_text(profile.full_name if profile else "")
        trip = None
        if alert.trip_id is not None:
            trip = (await TripViewRepository(self._session).summaries_by_ids([alert.trip_id])).get(
                alert.trip_id
            )
        plate = trip.vehicle_registration_number if trip is not None else None

        during = " during a trip" if alert.trip_id is not None else ""
        vehicle = f" in vehicle {plate}" if plate else ""
        where = (
            f" Location: https://maps.google.com/?q={latitude:.6f},{longitude:.6f}"
            if latitude is not None and longitude is not None
            else ""
        )

        contacts = await self._contacts.list_for_user(user_id)
        if contacts:
            token = await self._live_token(alert) if share_url is not None else None
            live = f" Follow the trip: {share_url(token)}" if share_url and token else ""
            await self._send_texts(
                [contact.phone_number for contact in contacts],
                f"TroSky SOS: {name or 'your contact'} has sent an emergency alert{during}"
                f"{vehicle}. Please check on them.{where}{live}",
            )
        else:
            logger.warning("sos_triggered_no_emergency_contacts", user_id=str(user_id))

        on_call = [n.strip() for n in self._settings.SOS_ONCALL_PHONE_NUMBERS.split(",")]
        await self._send_texts(
            [number for number in on_call if number],
            f"TroSky SOS raised{during}{vehicle}. Open the SOS queue in the dashboard now.{where}",
        )
        if trip is not None and trip.fleet_id is not None:
            await self._tell_fleet_owner(alert, trip.fleet_id, plate)

    async def _live_token(self, alert: SosAlert) -> str | None:
        """A share token for the paid booking the alert came from, so that
        the contacts can follow the vehicle."""
        booking_id = await self._session.scalar(
            select(Booking.id)
            .where(
                Booking.trip_id == alert.trip_id,
                Booking.passenger_id == alert.triggered_by,
                Booking.status == BookingStatus.CONFIRMED,
            )
            .limit(1)
        )
        if booking_id is None:
            return None
        expires_at = datetime.now(UTC) + timedelta(
            seconds=self._settings.TRIP_SHARE_LINK_TTL_SECONDS
        )
        return encode_share_token(
            booking_id, expires_at, self._settings.SECRET_KEY.get_secret_value()
        )

    async def _tell_fleet_owner(
        self, alert: SosAlert, fleet_id: uuid.UUID, plate: str | None
    ) -> None:
        """The owner of the vehicle hears that there is an alert, not who
        raised it. Never at the cost of the alert itself."""
        owner_id = await self._session.scalar(
            select(FleetOwner.user_id)
            .join(Fleet, Fleet.fleet_owner_id == FleetOwner.id)
            .where(Fleet.id == fleet_id)
        )
        if owner_id is None or owner_id == alert.triggered_by:
            return
        try:
            async with self._session.begin_nested():
                await NotificationService(self._session, self._settings).notify(
                    owner_id,
                    topic=NotificationTopic.SAFETY,
                    title="Emergency alert on your vehicle",
                    body=(
                        f"An SOS was raised on {plate or 'one of your vehicles'}. "
                        "TroSky's operations team has been told and may call you."
                    ),
                    data={
                        "type": "sos_alert",
                        "trip_id": str(alert.trip_id),
                        "alert_id": str(alert.id),
                    },
                )
        except Exception:
            logger.exception("sos_fleet_owner_not_told", alert_id=str(alert.id))

    async def _send_texts(self, numbers: Sequence[str], message: str) -> None:
        """Text everyone at once. A phone in an emergency doesn't wait for
        it (``SOS_SEND_IN_BACKGROUND``)."""
        if not numbers:
            return
        sending = self._text_all(list(dict.fromkeys(numbers)), message)
        if self._settings.SOS_SEND_IN_BACKGROUND:
            run_in_background(sending, name="sos-texts")
        else:
            await sending

    async def _text_all(self, numbers: list[str], message: str) -> None:
        try:
            provider = get_sms_provider(self._settings)
        except ProviderError:
            logger.error("sos_texts_not_sent", count=len(numbers), exc_info=True)
            return

        async def text(number: str) -> None:
            try:
                sent = await provider.send_sms(number, message)
            except Exception:
                logger.error("sos_text_failed", number=mask_phone_number(number), exc_info=True)
                return
            if not sent.success:
                logger.error("sos_text_failed", number=mask_phone_number(number), error=sent.error)

        await asyncio.gather(*(text(number) for number in numbers))

    async def mark_safe(self, alert_id: uuid.UUID, *, user_id: uuid.UUID) -> SosAlert:
        """The app's "I'm safe now" button, for the person who raised the alert.

        Ends the alert as resolved, with a note for the operations team
        (``MARKED_SAFE_NOTE``), and texts the emergency contacts who were
        told about the alert. Anyone else gets the 404 of an alert that
        doesn't exist, as for reading it. Pressing it again, or after the
        team has already closed the alert, changes nothing and texts no one.
        """
        alert = await self._sos.get_for_update(alert_id)
        if alert is None or alert.triggered_by != user_id:
            raise NotFoundError("SOS alert not found.")
        if alert.status not in (SosAlertStatus.ACTIVE, SosAlertStatus.ACKNOWLEDGED):
            return alert
        await self._sos.resolve(
            alert,
            resolved_by=user_id,
            resolution_notes=MARKED_SAFE_NOTE,
            status=SosAlertStatus.RESOLVED,
        )
        SOS_EVENTS_TOTAL.labels(status=alert.status.value).inc()
        logger.warning("sos_marked_safe", alert_id=str(alert.id))
        self._announce(alert, "sos.updated", marked_safe=True)
        contacts = await self._contacts.list_for_user(user_id)
        if contacts:
            await self._send_texts([c.phone_number for c in contacts], _MARKED_SAFE_SMS)
        return alert

    async def get_sos_alert(
        self, alert_id: uuid.UUID, *, requesting_user_id: uuid.UUID, is_privileged: bool = False
    ) -> SosAlert:
        alert = await self._sos.get_by_id(alert_id)
        if alert is None:
            raise NotFoundError("SOS alert not found.")
        if not is_privileged and alert.triggered_by != requesting_user_id:
            raise NotFoundError("SOS alert not found.")
        return alert

    async def list_sos_alerts(
        self, *, status: SosAlertStatus | None, limit: int, offset: int
    ) -> tuple[list[SosAlert], int]:
        return await self._sos.list_all(status=status, limit=limit, offset=offset)

    async def acknowledge_sos(self, alert_id: uuid.UUID, *, reviewer_id: uuid.UUID) -> SosAlert:
        alert = await self._sos.get_for_update(alert_id)
        if alert is None:
            raise NotFoundError("SOS alert not found.")
        if alert.status != SosAlertStatus.ACTIVE:
            raise InvalidStateTransitionError(
                f"Cannot acknowledge an SOS alert in status '{alert.status.value}'."
            )
        await self._sos.acknowledge(alert, acknowledged_by=reviewer_id)
        SOS_EVENTS_TOTAL.labels(status=alert.status.value).inc()
        self._announce(alert, "sos.updated")
        return alert

    async def resolve_sos(
        self,
        alert_id: uuid.UUID,
        *,
        reviewer_id: uuid.UUID,
        notes: str | None,
        false_alarm: bool = False,
    ) -> SosAlert:
        alert = await self._sos.get_for_update(alert_id)
        if alert is None:
            raise NotFoundError("SOS alert not found.")
        if alert.status not in (SosAlertStatus.ACTIVE, SosAlertStatus.ACKNOWLEDGED):
            raise InvalidStateTransitionError(
                f"Cannot resolve an SOS alert in status '{alert.status.value}'."
            )
        status = SosAlertStatus.FALSE_ALARM if false_alarm else SosAlertStatus.RESOLVED
        await self._sos.resolve(
            alert, resolved_by=reviewer_id, resolution_notes=notes, status=status
        )
        SOS_EVENTS_TOTAL.labels(status=alert.status.value).inc()
        self._announce(alert, "sos.updated")
        return alert

    async def escalate_sos(
        self,
        alert_id: uuid.UUID,
        *,
        logged_by: uuid.UUID,
        contact_type: EscalationContactType,
        contact_name: str | None,
        phone_number: str | None,
        contacted_at: datetime | None,
        notes: str | None,
    ) -> SosEscalation:
        """Record that the operations team contacted someone about an alert
        (the police, an ambulance, the fleet owner...). Calling for help
        means someone has picked the alert up: an alert still waiting is
        acknowledged by the same person."""
        alert = await self._sos.get_for_update(alert_id)
        if alert is None:
            raise NotFoundError("SOS alert not found.")
        now = datetime.now(UTC)
        contacted_at = contacted_at or now
        # A little leeway for the clock on the admin's computer.
        if contacted_at > now + _CLOCK_LEEWAY or contacted_at < alert.created_at - _CLOCK_LEEWAY:
            raise ValidationAppError(
                "A contact is made after the alert was raised, and not in the future.",
                details={"param": "contacted_at"},
            )
        if alert.status == SosAlertStatus.ACTIVE:
            await self._sos.acknowledge(alert, acknowledged_by=logged_by)
            SOS_EVENTS_TOTAL.labels(status=alert.status.value).inc()
        escalation = SosEscalation(
            sos_alert_id=alert.id,
            contact_type=contact_type,
            contact_name=contact_name,
            phone_number=phone_number,
            contacted_at=contacted_at,
            notes=notes,
            logged_by=logged_by,
        )
        self._session.add(escalation)
        await self._session.flush()
        logger.warning("sos_escalated", alert_id=str(alert.id), contact_type=contact_type.value)
        self._announce(alert, "sos.updated", escalated_to=contact_type)
        return escalation

    async def list_escalations(self, alert_id: uuid.UUID) -> list[SosEscalation]:
        result = await self._session.execute(
            select(SosEscalation)
            .where(SosEscalation.sos_alert_id == alert_id)
            .order_by(SosEscalation.contacted_at, SosEscalation.id)
        )
        return list(result.scalars().all())

    def _announce(self, alert: SosAlert, event_type: str, **extra: object) -> None:
        announce(
            self._session,
            event_type,
            alert_id=alert.id,
            status=alert.status,
            trip_id=alert.trip_id,
            triggered_by=alert.triggered_by,
            **extra,
        )

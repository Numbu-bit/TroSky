"""Incident reporting and SOS distress alerts. Any authenticated trip
participant (its assigned driver, or a passenger with an active booking on
it — enforced by ``SafetyService``) can report an incident or trigger SOS
for that trip. Admin review lives in ``app.api.v1.admin``.
"""

from __future__ import annotations

import uuid
from functools import partial

from fastapi import APIRouter, Depends, File, Request, UploadFile, status

from app.api.auth_dependencies import get_current_principal
from app.api.dependencies import (
    CurrentPrincipal,
    MalwareScannerDep,
    OptionalIdempotencyKey,
    SafetyServiceDep,
    StorageProviderDep,
)
from app.api.v1.shared_trips import trip_share_url
from app.api.v1.views import incident_response
from app.core.permissions import Permission
from app.core.ratelimit import rate_limit
from app.schemas.safety import (
    IncidentResponse,
    ReportIncidentRequest,
    SosAlertResponse,
    TriggerSosRequest,
)

router = APIRouter()


@router.post(
    "/trips/{trip_id}/incidents",
    response_model=IncidentResponse,
    status_code=status.HTTP_201_CREATED,
)
async def report_incident(
    trip_id: uuid.UUID,
    body: ReportIncidentRequest,
    principal: CurrentPrincipal,
    service: SafetyServiceDep,
    storage: StorageProviderDep,
    idempotency_key: OptionalIdempotencyKey,
) -> IncidentResponse:
    """Report an incident on a trip the caller is part of. Add a photo
    afterwards with ``POST /incidents/{incident_id}/photo``.

    Send an ``Idempotency-Key``: a resend after a lost answer then returns
    the first report, with any edits saved while nobody has reviewed it."""
    incident = await service.report_incident(
        trip_id,
        reported_by=principal.user_id,
        incident_type=body.incident_type,
        severity=body.severity,
        description=body.description,
        latitude=body.latitude,
        longitude=body.longitude,
        idempotency_key=idempotency_key,
    )
    return await incident_response(incident, storage)


@router.get("/incidents/{incident_id}", response_model=IncidentResponse)
async def get_incident(
    incident_id: uuid.UUID,
    principal: CurrentPrincipal,
    service: SafetyServiceDep,
    storage: StorageProviderDep,
) -> IncidentResponse:
    is_privileged = principal.has_permission(Permission.INCIDENTS_MANAGE)
    incident = await service.get_incident(
        incident_id, requesting_user_id=principal.user_id, is_privileged=is_privileged
    )
    return await incident_response(incident, storage)


@router.post("/incidents/{incident_id}/photo", response_model=IncidentResponse)
async def upload_incident_photo(
    incident_id: uuid.UUID,
    principal: CurrentPrincipal,
    service: SafetyServiceDep,
    storage: StorageProviderDep,
    scanner: MalwareScannerDep,
    file: UploadFile = File(..., description="JPEG or PNG, up to 8 MB."),
) -> IncidentResponse:
    """Attach a photo of the scene to an incident you reported. An incident
    holds one photo: uploading again replaces it."""
    incident = await service.attach_incident_photo(
        incident_id,
        reported_by=principal.user_id,
        filename=file.filename or "photo",
        content_type=file.content_type or "application/octet-stream",
        data=await file.read(),
        storage=storage,
        scanner=scanner,
    )
    return await incident_response(incident, storage)


@router.post(
    "/trips/{trip_id}/sos",
    response_model=SosAlertResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("sos:trigger"))],
)
async def trigger_sos(
    trip_id: uuid.UUID,
    request: Request,
    body: TriggerSosRequest,
    principal: CurrentPrincipal,
    service: SafetyServiceDep,
    idempotency_key: OptionalIdempotencyKey,
) -> SosAlertResponse:
    """Triggers an emergency alert for the caller's own participation in
    this trip, also for a week after getting off. Every emergency contact is
    texted at once, whatever the notification preferences say: who it is, the
    vehicle's plate, the position and, on a paid booking, a link that follows
    the trip live. TroSky's on-call phones are texted and the vehicle's fleet
    owner is notified.

    Send an ``Idempotency-Key``: a resend after a lost answer then returns
    the first alert, and the contacts aren't texted twice."""
    alert = await service.trigger_sos(
        trip_id,
        triggered_by=principal.user_id,
        latitude=body.latitude,
        longitude=body.longitude,
        reason=body.reason,
        idempotency_key=idempotency_key,
        share_url=partial(trip_share_url, request),
    )
    return SosAlertResponse.model_validate(alert)


@router.post(
    "/sos",
    response_model=SosAlertResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(get_current_principal), Depends(rate_limit("sos:trigger"))],
)
async def trigger_sos_without_trip(
    body: TriggerSosRequest,
    principal: CurrentPrincipal,
    service: SafetyServiceDep,
    idempotency_key: OptionalIdempotencyKey,
) -> SosAlertResponse:
    """Emergency alert when the caller is not on a trip (the Home screen's
    SOS button). Send the phone's position: with no trip it is the only
    clue to where they are. Emergency contacts are texted straight away,
    exactly as for an SOS during a trip, ``Idempotency-Key`` included."""
    alert = await service.trigger_sos_without_trip(
        triggered_by=principal.user_id,
        latitude=body.latitude,
        longitude=body.longitude,
        reason=body.reason,
        idempotency_key=idempotency_key,
    )
    return SosAlertResponse.model_validate(alert)


@router.get("/sos/active", response_model=SosAlertResponse | None)
async def get_my_open_sos(
    principal: CurrentPrincipal, service: SafetyServiceDep
) -> SosAlertResponse | None:
    """The caller's own alert that is still open (``active`` or
    ``acknowledged``), or null. Lets the app offer "I'm safe now" after the
    person left the screen that sent it."""
    alert = await service.get_open_sos(principal.user_id)
    return SosAlertResponse.model_validate(alert) if alert is not None else None


@router.get("/sos/{alert_id}", response_model=SosAlertResponse)
async def get_sos_alert(
    alert_id: uuid.UUID, principal: CurrentPrincipal, service: SafetyServiceDep
) -> SosAlertResponse:
    is_privileged = principal.has_permission(Permission.SOS_REVIEW)
    alert = await service.get_sos_alert(
        alert_id, requesting_user_id=principal.user_id, is_privileged=is_privileged
    )
    return SosAlertResponse.model_validate(alert)


@router.post("/sos/{alert_id}/resolved", response_model=SosAlertResponse)
async def mark_sos_safe(
    alert_id: uuid.UUID, principal: CurrentPrincipal, service: SafetyServiceDep
) -> SosAlertResponse:
    """The "I'm safe now" button. Only the person who raised the alert can
    use it (anyone else gets 404). The alert ends as ``resolved``, with
    ``resolved_by`` the caller and a ``resolution_notes`` line telling the
    operations team the sender closed it; the emergency contacts texted
    when it was raised are told the sender is safe. Calling it again, or
    after the team has already closed the alert, returns the alert as it
    is and texts no one. The admin equivalent is
    ``POST /admin/sos-alerts/{id}/resolve``."""
    alert = await service.mark_safe(alert_id, user_id=principal.user_id)
    return SosAlertResponse.model_validate(alert)

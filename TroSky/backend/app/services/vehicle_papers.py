"""Which papers a vehicle needs before an admin can approve it.

A vehicle is approved only with an approved, in-date registration, insurance
and roadworthiness certificate, as a driver is only with their licence, Ghana
Card and photo (``driver_papers``). Only the approved ones matter: a newer
upload still waiting, or sent back, doesn't undo a paper that was approved
and is still in date. A paper is good through the day it expires; one
approved without a date has none to pass.
"""

from __future__ import annotations

from collections.abc import Sequence
from datetime import date

from app.core.exceptions import ConflictError
from app.models.drivers import DocumentStatus, DocumentType
from app.models.vehicles import VehicleDocument
from app.services.driver_papers import PaperProblem, papers_incomplete, upload_state

REQUIRED_VEHICLE_PAPERS = (
    DocumentType.VEHICLE_REGISTRATION,
    DocumentType.VEHICLE_INSURANCE,
    DocumentType.ROADWORTHINESS_CERTIFICATE,
)


def vehicle_paper_problems(
    documents: Sequence[VehicleDocument], *, today: date
) -> list[PaperProblem]:
    """What still stands between this vehicle and approval; empty when every
    required paper is approved and in date. ``documents`` come newest first."""

    def good(document: VehicleDocument) -> bool:
        expiry = document.expiry_date
        return document.status == DocumentStatus.APPROVED and (expiry is None or expiry >= today)

    problems: list[PaperProblem] = []
    for document_type in REQUIRED_VEHICLE_PAPERS:
        uploads = [d for d in documents if d.document_type == document_type]
        if not any(good(d) for d in uploads):
            problems.append(PaperProblem(document_type, None, upload_state(uploads)))
    return problems


def vehicle_papers_incomplete(problems: Sequence[PaperProblem]) -> ConflictError:
    """409 ``VEHICLE_DOCUMENTS_INCOMPLETE``, listing each paper and its state."""
    return papers_incomplete(problems, subject="vehicle", code="VEHICLE_DOCUMENTS_INCOMPLETE")

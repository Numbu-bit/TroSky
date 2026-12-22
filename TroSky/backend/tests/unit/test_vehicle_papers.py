"""Which papers let a vehicle be approved (no database needed)."""

from __future__ import annotations

from datetime import date, timedelta

from app.models.drivers import DocumentStatus, DocumentType
from app.models.vehicles import VehicleDocument
from app.services.vehicle_papers import (
    REQUIRED_VEHICLE_PAPERS,
    vehicle_paper_problems,
    vehicle_papers_incomplete,
)

TODAY = date(2026, 12, 22)
REGISTRATION, INSURANCE, ROADWORTHY = REQUIRED_VEHICLE_PAPERS
APPROVED = DocumentStatus.APPROVED


def _paper(
    document_type: DocumentType,
    status: DocumentStatus = APPROVED,
    expires: date | None = None,
) -> VehicleDocument:
    return VehicleDocument(document_type=document_type, status=status, expiry_date=expires)


def _problems(*documents: VehicleDocument) -> list[tuple[DocumentType, str]]:
    return [(p.document_type, p.state) for p in vehicle_paper_problems(documents, today=TODAY)]


class TestVehiclePapers:
    def test_all_three_approved_and_in_date(self) -> None:
        assert (
            _problems(
                _paper(REGISTRATION),
                _paper(INSURANCE, expires=TODAY + timedelta(days=200)),
                _paper(ROADWORTHY, expires=TODAY),  # good through the day it expires
            )
            == []
        )

    def test_nothing_uploaded(self) -> None:
        assert _problems() == [
            (REGISTRATION, "missing"),
            (INSURANCE, "missing"),
            (ROADWORTHY, "missing"),
        ]

    def test_expired_insurance_holds_it_back(self) -> None:
        found = _problems(
            _paper(REGISTRATION),
            _paper(INSURANCE, expires=TODAY - timedelta(days=1)),
            _paper(ROADWORTHY),
        )
        assert found == [(INSURANCE, "expired")]

    def test_waiting_and_sent_back_papers_do_not_count(self) -> None:
        found = _problems(
            _paper(REGISTRATION, DocumentStatus.PENDING),
            _paper(INSURANCE, DocumentStatus.REJECTED),
            _paper(ROADWORTHY),
        )
        assert found == [(REGISTRATION, "in_review"), (INSURANCE, "rejected")]

    def test_a_newer_upload_waiting_does_not_undo_an_approved_one(self) -> None:
        newest_first = (
            _paper(INSURANCE, DocumentStatus.PENDING),
            _paper(INSURANCE, expires=TODAY + timedelta(days=30)),
            _paper(REGISTRATION),
            _paper(ROADWORTHY),
        )
        assert _problems(*newest_first) == []

    def test_driver_papers_do_not_stand_in(self) -> None:
        others = [_paper(t) for t in DocumentType if t not in REQUIRED_VEHICLE_PAPERS]
        assert len(_problems(*others)) == 3

    def test_the_refusal_names_each_paper(self) -> None:
        error = vehicle_papers_incomplete(
            vehicle_paper_problems([_paper(REGISTRATION)], today=TODAY)
        )
        assert error.code == "VEHICLE_DOCUMENTS_INCOMPLETE"
        assert error.message.startswith("This vehicle can't be approved yet.")
        assert [d["document_type"] for d in error.details["documents"]] == [
            "vehicle_insurance",
            "roadworthiness_certificate",
        ]

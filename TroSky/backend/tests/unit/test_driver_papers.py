"""Which papers let a driver be approved (no database needed)."""

from __future__ import annotations

from datetime import date, timedelta

import pytest

from app.core.ratelimit import DEFAULT_RULES
from app.models.drivers import DocumentSide, DocumentStatus, DocumentType, DriverDocument
from app.services.driver_papers import (
    REQUIRED_PAPERS,
    paper_name,
    paper_problems,
    papers_incomplete,
)

TODAY = date(2026, 12, 20)
LICENCE, CARD, PHOTO = REQUIRED_PAPERS
FRONT, BACK = DocumentSide.FRONT, DocumentSide.BACK
APPROVED, PENDING = DocumentStatus.APPROVED, DocumentStatus.PENDING


def _paper(
    document_type: DocumentType,
    status: DocumentStatus = APPROVED,
    side: DocumentSide | None = None,
    expires: date | None = None,
) -> DriverDocument:
    return DriverDocument(
        document_type=document_type, status=status, side=side, expiry_date=expires
    )


def _problems(*documents: DriverDocument, license_expiry: date = TODAY + timedelta(days=365)):
    found = paper_problems(documents, license_expiry=license_expiry, today=TODAY)
    return [(p.document_type, p.side, p.state) for p in found]


class TestPapers:
    def test_all_three_approved(self) -> None:
        assert _problems(_paper(LICENCE), _paper(CARD), _paper(PHOTO)) == []

    def test_nothing_uploaded(self) -> None:
        assert _problems() == [
            (LICENCE, None, "missing"),
            (CARD, None, "missing"),
            (PHOTO, None, "missing"),
        ]

    def test_other_documents_do_not_stand_in(self) -> None:
        others = [_paper(t) for t in DocumentType if t not in REQUIRED_PAPERS]
        assert len(_problems(*others)) == 3

    @pytest.mark.parametrize(
        ("status", "state"),
        [
            (DocumentStatus.PENDING, "in_review"),
            (DocumentStatus.UNDER_REVIEW, "in_review"),
            (DocumentStatus.REJECTED, "rejected"),
            (DocumentStatus.EXPIRED, "expired"),
        ],
    )
    def test_uploaded_is_not_enough(self, status: DocumentStatus, state: str) -> None:
        assert _problems(_paper(LICENCE), _paper(CARD, status), _paper(PHOTO)) == [
            (CARD, None, state)
        ]

    def test_the_latest_upload_says_why(self) -> None:
        """Documents come newest first: sent back, then uploaded again."""
        again = (_paper(CARD, PENDING), _paper(CARD, DocumentStatus.REJECTED))
        assert _problems(_paper(LICENCE), *again, _paper(PHOTO)) == [(CARD, None, "in_review")]

    def test_an_approved_paper_outlives_a_newer_one_sent_back(self) -> None:
        renewal = _paper(CARD, DocumentStatus.REJECTED)
        assert _problems(_paper(LICENCE), renewal, _paper(CARD), _paper(PHOTO)) == []


class TestDates:
    def test_good_through_the_day_it_expires(self) -> None:
        assert _problems(_paper(LICENCE), _paper(CARD, expires=TODAY), _paper(PHOTO)) == []

    def test_expired_the_day_after(self) -> None:
        yesterday = TODAY - timedelta(days=1)
        assert _problems(_paper(LICENCE), _paper(CARD, expires=yesterday), _paper(PHOTO)) == [
            (CARD, None, "expired")
        ]

    def test_a_licence_without_a_date_is_held_to_the_one_on_the_profile(self) -> None:
        papers = (_paper(LICENCE), _paper(CARD), _paper(PHOTO))
        yesterday = TODAY - timedelta(days=1)
        assert _problems(*papers, license_expiry=yesterday) == [(LICENCE, None, "expired")]

    def test_the_date_an_admin_confirmed_comes_before_the_profiles(self) -> None:
        renewed = _paper(LICENCE, expires=TODAY + timedelta(days=700))
        yesterday = TODAY - timedelta(days=1)
        assert _problems(renewed, _paper(CARD), _paper(PHOTO), license_expiry=yesterday) == []


class TestSides:
    def test_both_sides_approved(self) -> None:
        card = (_paper(CARD, side=FRONT), _paper(CARD, side=BACK))
        assert _problems(_paper(LICENCE), *card, _paper(PHOTO)) == []

    def test_one_side_is_half_a_card(self) -> None:
        assert _problems(_paper(LICENCE), _paper(CARD, side=FRONT), _paper(PHOTO)) == [
            (CARD, BACK, "missing")
        ]

    def test_each_side_is_judged_on_its_own(self) -> None:
        licence = (
            _paper(LICENCE, PENDING, side=BACK),
            _paper(LICENCE, side=FRONT, expires=TODAY - timedelta(days=1)),
        )
        assert _problems(*licence, _paper(CARD), _paper(PHOTO)) == [
            (LICENCE, FRONT, "expired"),
            (LICENCE, BACK, "in_review"),
        ]

    def test_an_upload_without_a_side_is_the_whole_paper(self) -> None:
        card = (_paper(CARD, PENDING, side=FRONT), _paper(CARD))
        assert _problems(_paper(LICENCE), *card, _paper(PHOTO)) == []

    def test_a_photo_has_no_back(self) -> None:
        assert _problems(_paper(LICENCE), _paper(CARD), _paper(PHOTO, side=FRONT)) == []


class TestWords:
    def test_the_message_names_each_paper_and_its_state(self) -> None:
        error = papers_incomplete(
            paper_problems(
                [_paper(CARD, PENDING, side=BACK), _paper(CARD, side=FRONT), _paper(PHOTO)],
                license_expiry=TODAY,
                today=TODAY,
            )
        )
        assert (error.status_code, error.code) == (409, "DRIVER_DOCUMENTS_INCOMPLETE")
        assert error.message == (
            "This driver can't be approved yet. Driver's licence: not uploaded. "
            "Ghana Card (back): not approved yet."
        )
        assert error.details == {
            "documents": [
                {"document_type": "driver_license", "side": None, "state": "missing"},
                {"document_type": "ghana_card", "side": "back", "state": "in_review"},
            ]
        }

    def test_papers_without_a_name_of_their_own(self) -> None:
        assert paper_name(DocumentType.POLICE_REPORT) == "police report"


def test_ten_uploads_an_hour() -> None:
    rule = DEFAULT_RULES["drivers:document_upload"]
    assert (rule.limit, rule.window_seconds) == (10, 3600)

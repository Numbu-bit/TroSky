"""Which papers a driver needs before an admin can approve them.

A driver is approved only with an approved, in-date driver's licence, Ghana
Card and profile photo. The licence and the card have two sides. An upload
that names its side (``DriverDocument.side``) counts for that side alone, so
both must be approved; one that doesn't is taken as the whole paper, which is
how every document was sent before sides existed.

Only the approved ones matter: a newer upload still waiting, or sent back,
doesn't undo a paper that was approved and is still in date.
"""

from __future__ import annotations

from collections.abc import Sequence
from dataclasses import dataclass
from datetime import date
from typing import Literal, Protocol

from app.core.exceptions import ConflictError
from app.models.drivers import DocumentSide, DocumentStatus, DocumentType, DriverDocument

REQUIRED_PAPERS = (
    DocumentType.DRIVER_LICENSE,
    DocumentType.GHANA_CARD,
    DocumentType.PROFILE_PHOTO,
)
_TWO_SIDED = (DocumentType.DRIVER_LICENSE, DocumentType.GHANA_CARD)

PaperState = Literal["missing", "in_review", "rejected", "expired"]

_NAMES = {
    DocumentType.DRIVER_LICENSE: "driver's licence",
    DocumentType.PROFILE_PHOTO: "profile photo",
    DocumentType.GHANA_CARD: "Ghana Card",
}
_WORDS: dict[PaperState, str] = {
    "missing": "not uploaded",
    "in_review": "not approved yet",
    "rejected": "sent back, not uploaded again",
    "expired": "expired",
}


def paper_name(document_type: DocumentType, side: DocumentSide | None = None) -> str:
    """ "Ghana Card (back)", "police report": for messages people read."""
    name = _NAMES.get(document_type, document_type.value.replace("_", " "))
    return f"{name} ({side.value})" if side is not None else name


def _sentence_case(text: str) -> str:
    return text[:1].upper() + text[1:]


@dataclass(frozen=True, slots=True)
class PaperProblem:
    document_type: DocumentType
    side: DocumentSide | None
    state: PaperState


def paper_problems(
    documents: Sequence[DriverDocument], *, license_expiry: date, today: date
) -> list[PaperProblem]:
    """What still stands between this driver and approval; empty when every
    required paper is approved and in date. ``documents`` come newest first.

    A paper is good through the day it expires. A licence approved without a
    date is held to ``license_expiry``, the one on the driver's profile; any
    other paper without a date has none to pass."""

    def good(document: DriverDocument) -> bool:
        expiry = document.expiry_date
        if expiry is None and document.document_type == DocumentType.DRIVER_LICENSE:
            expiry = license_expiry
        return document.status == DocumentStatus.APPROVED and (expiry is None or expiry >= today)

    problems: list[PaperProblem] = []
    for document_type in REQUIRED_PAPERS:
        uploads = [d for d in documents if d.document_type == document_type]
        two_sided = document_type in _TWO_SIDED
        if any(good(d) for d in uploads if d.side is None or not two_sided):
            continue
        if two_sided and any(d.side is not None for d in uploads):
            for side in DocumentSide:
                of_side = [d for d in uploads if d.side == side]
                if not any(good(d) for d in of_side):
                    problems.append(PaperProblem(document_type, side, upload_state(of_side)))
        else:
            problems.append(PaperProblem(document_type, None, upload_state(uploads)))
    return problems


class _Upload(Protocol):
    @property
    def status(self) -> DocumentStatus: ...


def upload_state(uploads: Sequence[_Upload]) -> PaperState:
    """Why none of these counts, going by the latest."""
    if not uploads:
        return "missing"
    latest = uploads[0].status
    if latest == DocumentStatus.REJECTED:
        return "rejected"
    if latest in (DocumentStatus.APPROVED, DocumentStatus.EXPIRED):
        return "expired"
    return "in_review"


def papers_incomplete(
    problems: Sequence[PaperProblem],
    *,
    subject: str = "driver",
    code: str = "DRIVER_DOCUMENTS_INCOMPLETE",
) -> ConflictError:
    """409 ``DRIVER_DOCUMENTS_INCOMPLETE`` (or ``code``), listing each paper
    and its state."""
    listed = " ".join(
        f"{_sentence_case(paper_name(p.document_type, p.side))}: {_WORDS[p.state]}."
        for p in problems
    )
    return ConflictError(
        f"This {subject} can't be approved yet. {listed}",
        code=code,
        details={
            "documents": [
                {
                    "document_type": p.document_type.value,
                    "side": p.side.value if p.side is not None else None,
                    "state": p.state,
                }
                for p in problems
            ]
        },
    )

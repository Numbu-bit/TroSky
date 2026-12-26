"""Draws a booking receipt as a one-page PDF. No database, no settings: it is
given everything it prints."""

from __future__ import annotations

from collections.abc import Sequence
from dataclasses import dataclass
from datetime import datetime
from decimal import Decimal
from pathlib import Path

from fpdf import FPDF
from fpdf.enums import XPos, YPos

# Inter covers the Ghanaian letters (ɛ, ɔ, ŋ) the PDF built-in fonts lack.
_FONTS = Path(__file__).resolve().parent.parent / "assets" / "fonts"
_GREEN = (11, 126, 87)
_INK = (29, 32, 39)
_MUTED = (90, 98, 112)
_LINE = (222, 226, 230)
_MARGIN = 18.0


@dataclass(frozen=True, slots=True)
class ReceiptDetails:
    number: str
    issued_at: datetime
    issuer_name: str
    issuer_address: str
    issuer_tin: str
    booking_reference: str
    payer_name: str | None
    route: str
    departure_at: datetime | None
    vehicle: str | None
    seats: Sequence[str]
    passengers: Sequence[str]
    currency: str
    fare: Decimal
    fee: Decimal
    discount: Decimal
    not_ridden: Decimal
    total: Decimal
    paid_with: str
    paid_at: datetime | None
    payment_reference: str
    refunded: Decimal
    refund_pending: bool


def _when(moment: datetime) -> str:
    # Stored in UTC, which is Ghana's time all year.
    return moment.strftime("%d %b %Y, %H:%M")


class _Page(FPDF):
    def __init__(self) -> None:
        super().__init__(format=(148, 210))  # A5
        self.add_font("Inter", "", str(_FONTS / "Inter-Regular.ttf"))
        self.add_font("Inter", "B", str(_FONTS / "Inter-Bold.ttf"))
        self.set_margins(_MARGIN, _MARGIN, _MARGIN)
        self.set_auto_page_break(True, margin=_MARGIN)
        self.add_page()

    def text_line(
        self,
        text: str,
        *,
        size: float = 9,
        bold: bool = False,
        color: tuple[int, int, int] = _INK,
        height: float = 5,
    ) -> None:
        self.set_font("Inter", "B" if bold else "", size)
        self.set_text_color(*color)
        self.multi_cell(0, height, text, new_x=XPos.LMARGIN, new_y=YPos.NEXT)

    def pair(self, label: str, value: str, *, bold: bool = False) -> None:
        """A label on the left, its value on the right, wrapping if long."""
        label_width = 38.0
        top = self.get_y()
        self.set_font("Inter", "B" if bold else "", 9)
        self.set_text_color(*(_INK if bold else _MUTED))
        self.multi_cell(label_width, 5.5, label, new_x=XPos.LMARGIN, new_y=YPos.NEXT)
        below_label = self.get_y()
        self.set_xy(_MARGIN + label_width, top)
        self.set_text_color(*_INK)
        self.multi_cell(0, 5.5, value, align="R", new_x=XPos.LMARGIN, new_y=YPos.NEXT)
        self.set_y(max(below_label, self.get_y()))

    def rule(self) -> None:
        self.ln(2.5)
        self.set_draw_color(*_LINE)
        self.line(_MARGIN, self.get_y(), self.w - _MARGIN, self.get_y())
        self.ln(2.5)


def draw_receipt(details: ReceiptDetails) -> bytes:
    def money(amount: Decimal) -> str:
        return f"{details.currency} {amount:,.2f}"

    page = _Page()
    page.set_title(f"Receipt {details.number}")
    page.set_author(details.issuer_name)

    page.text_line(details.issuer_name, size=16, bold=True, color=_GREEN, height=8)
    if details.issuer_address:
        page.text_line(details.issuer_address, color=_MUTED)
    if details.issuer_tin:
        page.text_line(f"TIN {details.issuer_tin}", color=_MUTED)
    page.ln(4)
    page.text_line("Receipt", size=13, bold=True, height=7)
    page.pair("Receipt number", details.number)
    page.pair("Issued", _when(details.issued_at))
    page.pair("Booking", details.booking_reference)
    if details.payer_name:
        page.pair("Paid by", details.payer_name)
    page.rule()

    page.pair("Trip", details.route)
    if details.departure_at is not None:
        page.pair("Departure", _when(details.departure_at))
    if details.vehicle:
        page.pair("Vehicle", details.vehicle)
    page.pair("Passengers", ", ".join(details.passengers))
    if details.seats:
        page.pair("Seats" if len(details.seats) > 1 else "Seat", ", ".join(details.seats))
    page.rule()

    page.pair("Fare", money(details.fare))
    if details.fee > 0:
        page.pair("Booking fee", money(details.fee))
    if details.discount > 0:
        page.pair("In-app discount", f"-{money(details.discount)}")
    if details.not_ridden > 0:
        page.pair("Passengers not there", f"-{money(details.not_ridden)}")
    page.pair("Total paid", money(details.total), bold=True)
    if details.refunded > 0:
        page.pair("Refunded", f"-{money(details.refunded)}")
        page.pair("Paid after refund", money(details.total - details.refunded), bold=True)
    if details.refund_pending:
        page.ln(1)
        page.text_line("A refund for this booking is being processed.", color=_MUTED)
    page.rule()

    page.pair("Paid with", details.paid_with)
    if details.paid_at is not None:
        page.pair("Paid on", _when(details.paid_at))
    page.pair("Payment reference", details.payment_reference)
    return bytes(page.output())

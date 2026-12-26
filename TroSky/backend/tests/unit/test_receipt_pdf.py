"""The receipt's rows never print over each other, and a fee only when paid."""

from __future__ import annotations

from datetime import UTC, datetime
from decimal import Decimal

import pytest

from app.services.receipt_pdf import ReceiptDetails, _Page, draw_receipt


def test_a_long_label_pushes_the_next_row_down() -> None:
    page = _Page()
    top = page.get_y()
    page.pair("Fare", "GHS 8.00")
    row = page.get_y() - top
    top = page.get_y()
    page.pair("A label far too long for its own column", "GHS 8.00")
    assert page.get_y() - top >= 2 * row


@pytest.mark.parametrize("fee", [Decimal("0.00"), Decimal("0.50")])
def test_a_booking_fee_is_a_row_only_when_one_was_paid(
    fee: Decimal, monkeypatch: pytest.MonkeyPatch
) -> None:
    rows: dict[str, str] = {}
    draw = _Page.pair

    def pair(self: _Page, label: str, value: str, *args: object, **kwargs: object) -> None:
        rows[label] = value
        draw(self, label, value, *args, **kwargs)  # type: ignore[arg-type]

    monkeypatch.setattr(_Page, "pair", pair)
    now = datetime(2026, 12, 23, 10, 0, tzinfo=UTC)
    draw_receipt(
        ReceiptDetails(
            number="TS-000001",
            issued_at=now,
            issuer_name="TroSky",
            issuer_address="",
            issuer_tin="",
            booking_reference="TS-ABC123",
            payer_name="Ama Mensah",
            route="Madina to Circle",
            departure_at=now,
            vehicle="GT 1234-22",
            seats=["4"],
            passengers=["Ama Mensah"],
            currency="GHS",
            fare=Decimal("100.00"),
            fee=fee,
            discount=Decimal("0.00"),
            not_ridden=Decimal("0.00"),
            total=Decimal("100.00") + fee,
            paid_with="MTN Mobile Money",
            paid_at=now,
            payment_reference="PAY-1",
            refunded=Decimal("0.00"),
            refund_pending=False,
        )
    )

    assert rows["Fare"] == "GHS 100.00"
    assert rows.get("Booking fee") == ("GHS 0.50" if fee else None)

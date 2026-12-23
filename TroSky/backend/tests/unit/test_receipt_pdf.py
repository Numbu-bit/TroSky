"""The receipt's rows never print over each other."""

from __future__ import annotations

from app.services.receipt_pdf import _Page


def test_a_long_label_pushes_the_next_row_down() -> None:
    page = _Page()
    top = page.get_y()
    page.pair("Fare", "GHS 8.00")
    row = page.get_y() - top
    top = page.get_y()
    page.pair("A label far too long for its own column", "GHS 8.00")
    assert page.get_y() - top >= 2 * row

"""Website enquiries: the account deletion request, and the dates the daily
clean-up of closed enquiries works from. The database side is
tests/api/test_enquiry_retention_api.py."""

from __future__ import annotations

from datetime import UTC, datetime

import pytest
from pydantic import TypeAdapter, ValidationError

from app.schemas.website import AccountDeletionEnquiry, EnquiryCreateRequest
from app.workers.tasks.website import months_before


def _deletion(**changes: object) -> dict[str, object]:
    body: dict[str, object] = {
        "kind": "account_deletion",
        "full_name": "Abena Darko",
        "phone_number": "024 123 4567",
        "email": None,
        "account_type": "passenger",
        "consent": True,
        "source_page": "/account/delete",
        "website": "",
    }
    body.update(changes)
    return body


class TestAccountDeletionEnquiry:
    adapter: TypeAdapter[object] = TypeAdapter(EnquiryCreateRequest)

    def test_chosen_by_its_kind(self) -> None:
        enquiry = self.adapter.validate_python(_deletion(account_type="fleet_owner"))
        assert isinstance(enquiry, AccountDeletionEnquiry)
        assert enquiry.phone_number == "+233241234567"
        assert enquiry.account_type.value == "fleet_owner"
        assert enquiry.message is None

    def test_needs_the_accounts_phone_number(self) -> None:
        with pytest.raises(ValidationError, match="phone number of the account"):
            self.adapter.validate_python(_deletion(phone_number=None, email="abena@example.com"))

    def test_needs_a_known_account_type(self) -> None:
        with pytest.raises(ValidationError):
            self.adapter.validate_python(_deletion(account_type="admin"))
        with pytest.raises(ValidationError):
            self.adapter.validate_python(
                {k: v for k, v in _deletion().items() if k != "account_type"}
            )


class TestMonthsBefore:
    @pytest.mark.parametrize(
        ("moment", "months", "expected"),
        [
            (
                datetime(2026, 12, 22, 3, 30, tzinfo=UTC),
                12,
                datetime(2025, 12, 22, 3, 30, tzinfo=UTC),
            ),
            (datetime(2026, 1, 15, tzinfo=UTC), 1, datetime(2025, 12, 15, tzinfo=UTC)),
            (datetime(2026, 3, 31, tzinfo=UTC), 1, datetime(2026, 2, 28, tzinfo=UTC)),
            (datetime(2028, 3, 31, tzinfo=UTC), 1, datetime(2028, 2, 29, tzinfo=UTC)),
            (datetime(2029, 2, 28, tzinfo=UTC), 12, datetime(2028, 2, 28, tzinfo=UTC)),
            (datetime(2026, 5, 31, tzinfo=UTC), 15, datetime(2025, 2, 28, tzinfo=UTC)),
        ],
    )
    def test_same_day_or_the_last_of_a_shorter_month(
        self, moment: datetime, months: int, expected: datetime
    ) -> None:
        assert months_before(moment, months) == expected


class TestSchedule:
    def test_the_clean_up_runs_daily(self) -> None:
        from app.workers.celery_app import celery_app

        job = celery_app.conf.beat_schedule["delete-old-enquiries"]
        assert job["task"] == "app.workers.tasks.website.delete_old_enquiries"
        assert "app.workers.tasks.website" in celery_app.conf.include

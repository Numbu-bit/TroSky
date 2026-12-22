"""When a team member's session runs out (no database needed)."""

from __future__ import annotations

from datetime import UTC, datetime, timedelta

import pytest

from app.core.config import get_settings
from app.models.identity import UserSession
from app.services.session_limits import (
    activity_time,
    is_team,
    moved_on,
    session_ended,
    why_ended,
)

NOW = datetime(2026, 12, 22, 12, 0, tzinfo=UTC)


def _session(*, signed_in: timedelta, last_seen: timedelta) -> UserSession:
    return UserSession(created_at=NOW - signed_in, last_seen_at=NOW - last_seen)


def _why(roles: list[str], **ago: timedelta) -> str | None:
    return why_ended(_session(**ago), roles, now=NOW, settings=get_settings())


class TestWhyEnded:
    @pytest.mark.parametrize("role", ["super_admin", "admin", "staff"])
    def test_team_members_are_signed_out_after_30_idle_minutes(self, role: str) -> None:
        idle = _why([role], signed_in=timedelta(hours=1), last_seen=timedelta(minutes=31))
        active = _why([role], signed_in=timedelta(hours=1), last_seen=timedelta(minutes=29))
        assert (idle, active) == ("admin_session_idle", None)

    def test_and_12_hours_after_signing_in_however_busy(self) -> None:
        assert (
            _why(["admin"], signed_in=timedelta(hours=12, minutes=1), last_seen=timedelta(0))
            == "admin_session_max_age"
        )
        assert _why(["admin"], signed_in=timedelta(hours=11), last_seen=timedelta(0)) is None

    @pytest.mark.parametrize("roles", [["passenger"], ["driver"], ["fleet_owner"], []])
    def test_other_accounts_keep_their_sessions(self, roles: list[str]) -> None:
        assert _why(roles, signed_in=timedelta(days=20), last_seen=timedelta(days=3)) is None

    def test_a_driver_who_is_also_staff_counts_as_team(self) -> None:
        assert is_team(["driver", "staff"])


class TestSessionEnded:
    def test_it_is_a_401_saying_why(self) -> None:
        error = session_ended("admin_session_idle")
        assert (error.status_code, error.code) == (401, "SESSION_EXPIRED")
        assert error.details == {"reason": "admin_session_idle"}
        assert "Sign in again" in error.message


class TestActivityTime:
    def test_epoch_milliseconds(self) -> None:
        sent = NOW - timedelta(minutes=5)
        assert activity_time(str(int(sent.timestamp() * 1000)), now=NOW) == sent

    @pytest.mark.parametrize(
        "header", ["2026-12-22T11:55:00Z", "2026-12-22T11:55:00+00:00", "2026-12-22T11:55:00"]
    )
    def test_iso_8601(self, header: str) -> None:
        assert activity_time(header, now=NOW) == NOW - timedelta(minutes=5)

    @pytest.mark.parametrize("header", [None, "", "soon", "-5", "99999999999999999999999"])
    def test_missing_or_unreadable_means_now(self, header: str | None) -> None:
        assert activity_time(header, now=NOW) == NOW

    def test_never_later_than_now(self) -> None:
        assert activity_time("2030-01-01T00:00:00Z", now=NOW) == NOW


class TestMovedOn:
    def test_written_at_most_once_a_minute(self) -> None:
        record = _session(signed_in=timedelta(hours=1), last_seen=timedelta(seconds=59))
        assert not moved_on(record, NOW)
        record = _session(signed_in=timedelta(hours=1), last_seen=timedelta(seconds=60))
        assert moved_on(record, NOW)

    def test_an_older_activity_never_moves_it_back(self) -> None:
        record = _session(signed_in=timedelta(hours=1), last_seen=timedelta(minutes=5))
        assert not moved_on(record, NOW - timedelta(minutes=20))

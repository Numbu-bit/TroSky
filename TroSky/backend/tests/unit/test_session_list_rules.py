"""Which sessions the Devices & sessions screen lists, and the User-Agent each
sign-in keeps. The database side runs in tests/api/test_sessions_api.py."""

from __future__ import annotations

from sqlalchemy import select
from sqlalchemy.dialects import postgresql

from app.models.identity import UserSession
from app.repositories.session_repository import still_signed_in
from app.services.auth_service import _clip_user_agent


class TestStillSignedIn:
    def test_needs_an_unrevoked_session_with_a_live_refresh_token(self) -> None:
        sql = " ".join(
            str(
                select(UserSession.id)
                .where(still_signed_in())
                .compile(dialect=postgresql.dialect())  # type: ignore[no-untyped-call]
            ).split()
        )

        assert "user_sessions.revoked_at IS NULL" in sql
        assert "EXISTS (SELECT refresh_tokens.id FROM refresh_tokens WHERE" in sql
        assert "refresh_tokens.session_id = user_sessions.id" in sql  # correlated, per session
        assert "refresh_tokens.revoked_at IS NULL" in sql
        assert "refresh_tokens.expires_at >" in sql


class TestClipUserAgent:
    def test_kept_as_sent_up_to_255_characters(self) -> None:
        assert _clip_user_agent("Dart/3.6 (dart:io)") == "Dart/3.6 (dart:io)"
        assert _clip_user_agent("  Mozilla/5.0  ") == "Mozilla/5.0"
        assert _clip_user_agent("x" * 600) == "x" * 255

    def test_none_when_there_was_none(self) -> None:
        assert _clip_user_agent(None) is None
        assert _clip_user_agent("   ") is None

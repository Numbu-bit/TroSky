"""The "still signed in somewhere?" query behind taking a driver offline at
sign-out builds and asks the right thing: no database needed."""

from __future__ import annotations

import uuid
from typing import Any

from sqlalchemy.dialects import postgresql

from app.repositories.session_repository import SessionRepository


class _Recorder:
    def __init__(self) -> None:
        self.sql = ""

    async def scalar(self, statement: Any) -> bool:
        self.sql = str(statement.compile(dialect=postgresql.dialect()))
        return True


async def test_a_session_counts_only_with_a_usable_refresh_token() -> None:
    recorder = _Recorder()
    assert await SessionRepository(recorder).has_signed_in_session(uuid.uuid4())  # type: ignore[arg-type]
    sql = " ".join(recorder.sql.split())
    assert sql.startswith(
        "SELECT EXISTS (SELECT user_sessions.id FROM user_sessions JOIN refresh_tokens"
    )
    for condition in (
        "user_sessions.user_id =",
        "user_sessions.revoked_at IS NULL",
        "refresh_tokens.revoked_at IS NULL",
        "refresh_tokens.expires_at >",
    ):
        assert condition in sql

"""How long a TroSky team member's session lasts: it ends after
ADMIN_SESSION_IDLE_SECONDS (30 minutes) without activity and
ADMIN_SESSION_MAX_SECONDS (12 hours) after sign-in, whatever happens. Other
accounts' sessions last as long as their refresh token.

Activity is what the person does, not what their browser does by itself:
the dashboard polls and refreshes its token in the background. A client can
send ``X-Last-Activity`` (when the person last clicked or typed, as epoch
milliseconds or ISO 8601) with each request; the session's ``last_seen_at``
moves to that time. Without the header every HTTP request counts. Token
refreshes and WebSocket re-checks never count for team members.
"""

from __future__ import annotations

from collections.abc import Collection
from datetime import UTC, datetime, timedelta

from app.core.config import Settings
from app.core.exceptions import UnauthorizedError
from app.core.permissions import SystemRole
from app.models.identity import UserSession

TEAM_ROLES = frozenset({SystemRole.SUPER_ADMIN, SystemRole.ADMIN, SystemRole.STAFF})

# last_seen_at is written at most this often, not on every request.
_ACTIVITY_STEP = timedelta(seconds=60)


def is_team(roles: Collection[str]) -> bool:
    return any(role in TEAM_ROLES for role in roles)


def why_ended(
    record: UserSession, roles: Collection[str], *, now: datetime, settings: Settings
) -> str | None:
    """``"admin_session_max_age"`` or ``"admin_session_idle"`` when a team
    member's session has run out, else ``None``."""
    if not is_team(roles):
        return None
    if now - record.created_at > timedelta(seconds=settings.ADMIN_SESSION_MAX_SECONDS):
        return "admin_session_max_age"
    if now - record.last_seen_at > timedelta(seconds=settings.ADMIN_SESSION_IDLE_SECONDS):
        return "admin_session_idle"
    return None


def session_ended(reason: str) -> UnauthorizedError:
    """401 ``SESSION_EXPIRED``: sign in again."""
    message = (
        "You were signed out because nothing happened for a while. Sign in again."
        if reason == "admin_session_idle"
        else "You were signed out because your session reached its time limit. Sign in again."
    )
    return UnauthorizedError(message, code="SESSION_EXPIRED", details={"reason": reason})


def activity_time(header: str | None, *, now: datetime) -> datetime:
    """When the person last did something, from ``X-Last-Activity``: never
    later than now; ``now`` when the header is missing or unreadable."""
    if not header:
        return now
    value = header.strip()
    try:
        when = (
            datetime.fromtimestamp(int(value) / 1000, tz=UTC)
            if value.isdigit()
            else datetime.fromisoformat(value.replace("Z", "+00:00"))
        )
    except (ValueError, OverflowError, OSError):
        return now
    if when.tzinfo is None:
        when = when.replace(tzinfo=UTC)
    return min(when, now)


def moved_on(record: UserSession, activity: datetime) -> bool:
    """Whether ``activity`` is worth writing to ``last_seen_at``."""
    return activity - record.last_seen_at >= _ACTIVITY_STEP

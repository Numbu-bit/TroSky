"""Push notification provider interface."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Any, Protocol


@dataclass(frozen=True, slots=True)
class PushSendResult:
    success: bool
    provider_message_id: str | None = None
    error: str | None = None


@dataclass(frozen=True, slots=True)
class UrgentPush:
    """A push worth waking the phone for, and worthless late: a ring."""

    channel: str  # the app's Android notification channel
    tag: str  # a newer one replaces an older one with the same tag
    ttl_seconds: int  # dropped if it can't be delivered by then


class PushProvider(Protocol):
    async def send(
        self,
        *,
        token: str,
        title: str,
        body: str,
        data: dict[str, Any],
        urgent: UrgentPush | None = None,
    ) -> PushSendResult:
        """Send a push notification to a single device token. Must never
        raise for an expected provider-side failure (an invalid/expired
        token, the device unregistered) — return a failed
        :class:`PushSendResult` instead; only raise
        :class:`app.core.exceptions.ProviderError` for transport-level
        failures the caller cannot otherwise interpret."""
        ...

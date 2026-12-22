"""Calls provider factory."""

from __future__ import annotations

from app.core.config import CallsProviderName, Settings, get_settings
from app.providers.calls.base import CallsProvider
from app.providers.calls.livekit import LiveKitCallsProvider
from app.providers.calls.sandbox import SandboxCallsProvider


def get_calls_provider(settings: Settings | None = None) -> CallsProvider | None:
    """The service calls go through; ``None`` while there isn't one."""
    settings = settings or get_settings()
    if settings.CALLS_PROVIDER == CallsProviderName.LIVEKIT:
        return LiveKitCallsProvider(settings)
    if settings.CALLS_PROVIDER == CallsProviderName.SANDBOX:
        return SandboxCallsProvider()
    return None

"""Voice call service interface: what carries the sound of a call."""

from __future__ import annotations

from typing import Protocol


class CallsProvider(Protocol):
    @property
    def url(self) -> str:
        """Where the app connects."""
        ...

    def join_token(self, *, room: str, identity: str, ttl_seconds: int) -> str:
        """Lets one person into one room, to speak and listen. ``identity``
        is shown to the other person's app, so it must say nothing about who
        they are."""
        ...

    async def close_room(self, room: str) -> None:
        """Disconnect whoever is in the room. Raises
        :class:`app.core.exceptions.ProviderError` if it can't be told."""
        ...

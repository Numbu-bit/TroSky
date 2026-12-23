"""Sandbox calls: everything but the sound, for tests and local work."""

from __future__ import annotations

from typing import ClassVar


class SandboxCallsProvider:
    closed_rooms: ClassVar[list[str]] = []

    @property
    def url(self) -> str:
        return "wss://calls.sandbox.invalid"

    def join_token(self, *, room: str, identity: str, ttl_seconds: int) -> str:
        return f"sandbox:{room}:{identity}:{ttl_seconds}"

    async def close_room(self, room: str) -> None:
        self.closed_rooms.append(room)

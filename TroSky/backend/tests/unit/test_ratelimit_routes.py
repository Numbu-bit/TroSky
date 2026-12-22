"""Every rate limit on a signed-in route counts per person.

FastAPI runs a route's dependencies in order, and the limiter counts by user
only when the caller is known by then; otherwise by IP address, which many
phones on one mobile network share: a full bus would block its own driver.
"""

from __future__ import annotations

from collections.abc import Iterator
from typing import Any

from fastapi.dependencies.models import Dependant
from fastapi.routing import APIRoute

from app.api.auth_dependencies import get_current_principal
from app.api.router import api_router


def _in_order(dependant: Dependant) -> Iterator[object]:
    """What a route runs, in the order it runs it."""
    for dependency in dependant.dependencies:
        yield from _in_order(dependency)
        yield dependency.call


def _routes(router: Any) -> Iterator[APIRoute]:
    """Every route, whether this FastAPI copies included routers' routes or
    keeps the routers themselves (``original_router``)."""
    for route in router.routes:
        if isinstance(route, APIRoute):
            yield route
        elif (included := getattr(route, "original_router", None)) is not None:
            yield from _routes(included)


def _is_limit(call: object) -> bool:
    return getattr(call, "__qualname__", "").startswith("rate_limit.")


def test_the_caller_is_known_before_the_limit_counts() -> None:
    limited, late = 0, []
    for route in _routes(api_router):
        calls = list(_in_order(route.dependant))
        if get_current_principal not in calls or not any(map(_is_limit, calls)):
            continue
        limited += 1
        if next(i for i, call in enumerate(calls) if _is_limit(call)) < calls.index(
            get_current_principal
        ):
            late.append(f"{sorted(route.methods)} {route.path}")
    assert limited > 10, "the check no longer finds the limited routes"
    assert late == [], "put Depends(get_current_principal) before rate_limit(...)"

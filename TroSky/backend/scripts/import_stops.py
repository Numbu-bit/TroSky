"""Add stops from ``scripts/data/accra_places.csv``.

    python -m scripts.import_stops --codes GA-ODORKOR,CR-KASOA   # some
    python -m scripts.import_stops --all                         # every one
    python -m scripts.import_stops --all --dry-run               # say what it would do

Each stop is created through ``RouteService.create_stop``, so it gets its
website address. A code that already exists is skipped, and so is a place
with a stop already on the spot. The places marked ``already_on_server``
are on the server under other codes (``ACC-CIR`` for Circle); they are not
created again, but their other spellings are added to the stop of that name
when it has none.

Add stops together with a route and trips that serve them: passengers do
not see a stop until an active route uses it (``GET /stops``), so a stop
alone only waits there for the operations team.

Where the positions come from (World Bank 2015 trotro survey, CC BY 4.0,
and OpenStreetMap, ODbL) is in ``scripts/data/README.md``. Many mark the
middle of an area rather than the roadside stop: check each one on the
ground when its route goes live.
"""

from __future__ import annotations

import argparse
import asyncio
import csv
from collections.abc import Collection, Sequence
from dataclasses import dataclass, field
from pathlib import Path

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import dispose_engine, transactional_session
from app.core.logging import configure_logging, get_logger
from app.models.routes import Stop
from app.repositories.route_repository import StopRepository
from app.services.route_service import RouteService

logger = get_logger(__name__)

PLACES_CSV = Path(__file__).parent / "data" / "accra_places.csv"


@dataclass(frozen=True)
class Place:
    name: str
    code: str
    latitude: float
    longitude: float
    city: str
    region: str
    other_names: tuple[str, ...]
    # The name of the stop already on the server, for the places it has.
    already_on_server: str | None


@dataclass
class ImportOutcome:
    created: list[str] = field(default_factory=list)
    # Codes already in use, and places with a stop already on the spot.
    skipped: list[str] = field(default_factory=list)
    named: list[str] = field(default_factory=list)


# A place this close to an existing stop is that stop under another code
# ("Tema Community 1" is the demo seed's "Tema Station"). The two nearest
# different places in the list, Makola Market and Tudu, are 31 m apart.
SAME_SPOT_M = 20


def load_places(path: Path = PLACES_CSV) -> list[Place]:
    with path.open(encoding="utf-8", newline="") as handle:
        return [
            Place(
                name=row["name"].strip(),
                code=row["code"].strip(),
                latitude=float(row["latitude"]),
                longitude=float(row["longitude"]),
                city=row["city"].strip(),
                region=row["region"].strip(),
                other_names=tuple(
                    name.strip() for name in row["other_names"].split(";") if name.strip()
                ),
                already_on_server=row["already_on_server"].strip() or None,
            )
            for row in csv.DictReader(handle)
        ]


async def import_places(
    session: AsyncSession, places: Sequence[Place], *, codes: Collection[str] | None = None
) -> ImportOutcome:
    """Create the places' stops that don't exist yet (only ``codes``, when
    given), and give stops already on the server their other spellings."""
    wanted = set(codes) if codes is not None else None
    if wanted is not None:
        unknown = wanted - {place.code for place in places}
        if unknown:
            raise ValueError(f"Not in the list of places: {', '.join(sorted(unknown))}")
    service, stops = RouteService(session), StopRepository(session)
    outcome = ImportOutcome()
    for place in places:
        if wanted is not None and place.code not in wanted:
            continue
        if place.already_on_server is not None:
            stop = await session.scalar(
                select(Stop)
                .where(Stop.name == place.already_on_server, Stop.is_active.is_(True))
                .order_by(Stop.created_at)
                .limit(1)
            )
            if stop is not None and not stop.other_names and place.other_names:
                stop.other_names = list(place.other_names)
                outcome.named.append(stop.code or stop.name)
            continue
        if await session.scalar(select(Stop.id).where(Stop.code == place.code)) is not None:
            outcome.skipped.append(place.code)
            continue
        same_spot = await stops.find_nearby(
            latitude=place.latitude, longitude=place.longitude, radius_m=SAME_SPOT_M, limit=1
        )
        if same_spot:
            outcome.skipped.append(
                f"{place.code} (at {same_spot[0][0].code or same_spot[0][0].name})"
            )
            continue
        await service.create_stop(
            name=place.name,
            code=place.code,
            latitude=place.latitude,
            longitude=place.longitude,
            address=None,
            city=place.city,
            region=place.region,
            other_names=place.other_names,
        )
        outcome.created.append(place.code)
    await session.flush()
    return outcome


async def _run(codes: Collection[str] | None, *, dry_run: bool) -> ImportOutcome:
    places = load_places()
    try:
        async with transactional_session() as session:
            outcome = await import_places(session, places, codes=codes)
            if dry_run:
                await session.rollback()
    finally:
        await dispose_engine()
    return outcome


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    which = parser.add_mutually_exclusive_group(required=True)
    which.add_argument("--codes", help="Comma-separated stop codes from the list.")
    which.add_argument("--all", action="store_true", help="Every place in the list.")
    parser.add_argument("--dry-run", action="store_true", help="Change nothing; say what it would.")
    args = parser.parse_args(argv)
    configure_logging(log_level="INFO", json_logs=False)
    codes = None if args.all else [c.strip() for c in args.codes.split(",") if c.strip()]
    outcome = asyncio.run(_run(codes, dry_run=args.dry_run))
    verb = "Would create" if args.dry_run else "Created"
    print(f"{verb} {len(outcome.created)} stops: {', '.join(outcome.created) or '-'}")
    print(f"Already there, skipped: {', '.join(outcome.skipped) or '-'}")
    print(f"Other spellings added to: {', '.join(outcome.named) or '-'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

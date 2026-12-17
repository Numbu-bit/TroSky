"""The migration step of ``scripts/render-start.sh``, safe after a rollback.

Every start runs ``alembic upgrade head``. After a rollback on Render the
older image starts on a database that a newer image has already migrated.
Its revision is not in this image's ``alembic/versions``, so Alembic stops
with "Can't locate revision", the start fails, and Render keeps the bad
deploy running. So when the database is ahead of this code, nothing is
migrated and the start goes on. That works because TroSky's migrations only
add: the older code runs on the newer schema. ``docs/deploy-render.md``,
"Rolling back".
"""

from __future__ import annotations

import time
from collections.abc import Iterable

from alembic import command
from alembic.config import Config
from alembic.runtime.migration import MigrationContext
from alembic.script import ScriptDirectory
from alembic.util import CommandError
from sqlalchemy import create_engine, pool


def database_revisions(url: str) -> tuple[str, ...]:
    """The revisions recorded in the database's ``alembic_version`` (none
    for an empty database)."""
    engine = create_engine(url, poolclass=pool.NullPool)
    try:
        with engine.connect() as connection:
            return tuple(MigrationContext.configure(connection).get_current_heads())
    finally:
        engine.dispose()


def unknown_revisions(script: ScriptDirectory, revisions: Iterable[str]) -> list[str]:
    """Those of ``revisions`` that this code has no migration file for."""
    unknown = []
    for revision in revisions:
        try:
            script.get_revision(revision)
        except CommandError:
            unknown.append(revision)
    return unknown


def migrate(url: str, config: Config | None = None) -> bool:
    """Upgrade the database at ``url`` to this code's head. Returns False,
    with nothing migrated, when the database is ahead of this code."""
    config = config or Config("alembic.ini")
    script = ScriptDirectory.from_config(config)
    ahead = unknown_revisions(script, database_revisions(url))
    if ahead:
        when = time.strftime("%H:%M:%S", time.gmtime())
        print(
            f"[render-start] {when} the database is at {', '.join(ahead)}, newer than this "
            f"version's last migration ({script.get_current_head()}): a newer version migrated "
            "it, so this is a rollback. Starting without migrating "
            "(docs/deploy-render.md, 'Rolling back').",
            flush=True,
        )
        return False
    command.upgrade(config, "head")
    return True

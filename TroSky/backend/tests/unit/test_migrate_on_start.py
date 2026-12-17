"""The start-up migration after a Render rollback (``scripts/migrate_on_start.py``).

An older image starting on a database that a newer image migrated must start
without migrating, instead of failing on "Can't locate revision". The
database here is a SQLite file holding only ``alembic_version``: enough for
Alembic to read the revision, and no Postgres needed.
"""

from __future__ import annotations

import sqlite3
from pathlib import Path
from typing import Any

import pytest
from alembic.config import Config
from alembic.script import ScriptDirectory
from scripts import migrate_on_start
from scripts.migrate_on_start import migrate, unknown_revisions

BACKEND = Path(__file__).resolve().parents[2]
FUTURE = "20991231_9999_from_a_newer_version"


@pytest.fixture
def config(monkeypatch: pytest.MonkeyPatch) -> Config:
    # alembic.ini's script_location is relative to the working directory, as
    # it is in the image (/app).
    monkeypatch.chdir(BACKEND)
    return Config("alembic.ini")


@pytest.fixture
def upgrades(monkeypatch: pytest.MonkeyPatch) -> list[str]:
    """Each target ``command.upgrade`` is called with, instead of migrating."""
    calls: list[str] = []

    def upgrade(_config: Config, revision: str, **_: Any) -> None:
        calls.append(revision)

    monkeypatch.setattr(migrate_on_start.command, "upgrade", upgrade)
    return calls


def _database(tmp_path: Path, revision: str | None) -> str:
    path = tmp_path / "db.sqlite"
    with sqlite3.connect(path) as db:
        if revision is not None:
            db.execute("create table alembic_version (version_num varchar(64) primary key)")
            db.execute("insert into alembic_version values (?)", (revision,))
    return f"sqlite:///{path.as_posix()}"


def _head(config: Config) -> str:
    head = ScriptDirectory.from_config(config).get_current_head()
    assert head is not None
    return head


class TestMigrateOnStart:
    def test_after_a_rollback_it_starts_without_migrating(
        self,
        config: Config,
        upgrades: list[str],
        tmp_path: Path,
        capsys: pytest.CaptureFixture[str],
    ) -> None:
        migrated = migrate(_database(tmp_path, FUTURE), config)

        assert migrated is False
        assert upgrades == []
        said = capsys.readouterr().out
        assert FUTURE in said
        assert _head(config) in said
        assert "rollback" in said

    def test_a_database_behind_this_code_is_migrated(
        self, config: Config, upgrades: list[str], tmp_path: Path
    ) -> None:
        script = ScriptDirectory.from_config(config)
        older = script.get_revision(_head(config))
        assert older is not None
        assert isinstance(older.down_revision, str)

        assert migrate(_database(tmp_path, older.down_revision), config) is True
        assert upgrades == ["head"]

    def test_a_database_at_this_codes_head_runs_the_usual_upgrade(
        self, config: Config, upgrades: list[str], tmp_path: Path
    ) -> None:
        assert migrate(_database(tmp_path, _head(config)), config) is True
        assert upgrades == ["head"]

    def test_an_empty_database_is_migrated_from_the_start(
        self, config: Config, upgrades: list[str], tmp_path: Path
    ) -> None:
        assert migrate(_database(tmp_path, None), config) is True
        assert upgrades == ["head"]

    def test_only_revisions_without_a_migration_file_are_unknown(self, config: Config) -> None:
        script = ScriptDirectory.from_config(config)

        assert unknown_revisions(script, [_head(config), FUTURE]) == [FUTURE]

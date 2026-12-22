#!/usr/bin/env bash
# Start command of the Render web service "trosky-api" (render.yaml at the
# repository root). See docs/deploy-render.md.
#
# Render's free plan has no background workers, so this one container runs:
#   * a Celery worker with the beat scheduler embedded (seat holds expire,
#     unanswered bookings move, trips change status), in the background;
#   * the API: Gunicorn with one Uvicorn worker.
# If either of them stops, the container exits (status 1) and Render
# restarts it.
#
# Before that it turns Render's connection strings into the URLs the app
# expects, waits for Postgres and Key Value, then one Python process migrates
# the database and adds the reference data (roles and permissions). The API
# starts next; once it answers, the demo trips are topped up if needed, then
# Celery starts. An administrator account is created only from
# DEV_ADMIN_PASSWORD, and demo data only with SEED_DEMO_DATA=true. No secret
# is ever printed.
#
# Every wake-up from sleep runs all of this, on 0.1 CPU, while the first
# request waits: anything that can wait goes after the API answers.
set -euo pipefail

# Run from the image's /app (this script's parent folder), whatever the
# working directory: alembic.ini and the `scripts` package live there.
cd "$(dirname "$0")/.."

# UTC time on each line: the phases of a start can be timed from the logs.
log() { echo "[render-start] $(date -u +%H:%M:%S) $*"; }

# Fewer malloc arenas: less memory per Python process, to fit 512 MB.
export MALLOC_ARENA_MAX="${MALLOC_ARENA_MAX:-2}"

# --- Database: Supabase's Session pooler URI, postgres(ql)://… -------------
# The app talks asyncpg, Alembic talks psycopg 3, and they spell TLS
# differently: asyncpg rejects "sslmode", psycopg doesn't know "ssl". So any
# ?query part is dropped and each driver gets its own. Supabase requires TLS
# ("require": encrypted, certificate not checked); DATABASE_SSLMODE can
# change it, e.g. "disable" for a local Postgres without TLS.
db_url="${DATABASE_URL:?DATABASE_URL is not set (render.yaml: sync: false, set it under Environment)}"
db_rest="${db_url#*://}"
db_rest="${db_rest%%\?*}"
ssl_mode="${DATABASE_SSLMODE:-require}"
export DATABASE_URL="postgresql+asyncpg://${db_rest}?ssl=${ssl_mode}"
export DATABASE_URL_SYNC="postgresql+psycopg://${db_rest}?sslmode=${ssl_mode}"

# --- Key Value: one database for everything -------------------------------
# Render documents no logical database indexes for Key Value, so the cache,
# rate limits, the Celery broker and its results share the URL as given.
# Their keys don't collide (Celery's are "celery*", "_kombu.*").
redis_url="${REDIS_URL:?REDIS_URL is not set (render.yaml: fromService trosky-redis)}"
export CELERY_BROKER_URL="${CELERY_BROKER_URL:-$redis_url}"
export CELERY_RESULT_BACKEND="${CELERY_RESULT_BACKEND:-$redis_url}"

# --- Host header: Render's health checks use the onrender.com hostname -----
TRUSTED_HOSTS="${TRUSTED_HOSTS:-localhost,127.0.0.1}"
if [ -n "${RENDER_EXTERNAL_HOSTNAME:-}" ]; then
    TRUSTED_HOSTS="${TRUSTED_HOSTS},${RENDER_EXTERNAL_HOSTNAME}"
fi
export TRUSTED_HOSTS

# --- Say which test-server switches are on -----------------------------------
signup_countries="${PASSENGER_SIGNUP_COUNTRIES-GH}"
signup_countries="${signup_countries//[ ,]/}"
if [ -z "$signup_countries" ]; then
    log "passenger sign-up: no location needed (PASSENGER_SIGNUP_COUNTRIES is empty)"
else
    log "passenger sign-up: the phone's location must be in ${PASSENGER_SIGNUP_COUNTRIES-GH}"
fi
log "booking acceptance by the driver: ${BOOKING_ACCEPTANCE_REQUIRED:-true}"

# --- Wait for Postgres and Key Value ---------------------------------------
# A plain TCP check in bash: on Render's 0.1 CPU every Python process that
# imports the app costs most of a minute, and this runs on every start
# (every wake-up from sleep). Alembic then connects for real and stops the
# start (and Render retries) if the database isn't ready after all.
endpoint() {  # "host port" of a URL scheme://[user[:password]@]host[:port][/…]
    local rest="${1#*://}"
    rest="${rest##*@}"
    rest="${rest%%/*}"
    rest="${rest%%\?*}"
    local host="${rest%%:*}" port="${rest##*:}"
    [ "$port" = "$rest" ] && port="$2"
    echo "$host $port"
}
wait_for() {  # name host port
    local i
    for i in $(seq 1 60); do
        if (exec 3<>"/dev/tcp/$2/$3") 2>/dev/null; then
            return 0
        fi
        sleep 2
    done
    log "$1 ($2:$3) did not answer within 2 minutes"
    return 1
}
read -r db_host db_port <<<"$(endpoint "$db_url" 5432)"
log "database: $db_host:$db_port (TLS $ssl_mode)"  # host only, never the URL
log "waiting for Postgres and Key Value"
wait_for Postgres "$db_host" "$db_port"
wait_for "Key Value" $(endpoint "$redis_url" 6379)

# --- Migrations, reference data, administrator, demo trips left -------------
# One Python process for all four: each process that imports the app costs
# tens of seconds on 0.1 CPU.
# * Migrations: Alembic's API, as `alembic upgrade head` would, except after a
#   rollback (the database is newer than this code): scripts/migrate_on_start.py.
# * Roles and permissions always (idempotent; creates no users).
# * The administrator: scripts/seed_dev_data.py would fall back to a password
#   written in the code, and also adds example routes, so it is not run here.
#   Only its ensure_dev_admin() is, once the password has been checked here;
#   it does nothing when the administrator already exists.
# * With SEED_DEMO_DATA=true: are fewer than $demo_days_left days of demo
#   trips left? Then $demo_flag is written and the demo seed runs once the
#   API answers (below). Otherwise the seed would only find nothing to add.
create_admin=0
admin_password="${DEV_ADMIN_PASSWORD:-}"
if [ -z "$admin_password" ]; then
    log "DEV_ADMIN_PASSWORD is not set: no administrator account is created"
elif [ "${#admin_password}" -lt 12 ]; then
    log "DEV_ADMIN_PASSWORD is shorter than 12 characters: no administrator account is created"
elif [ "$admin_password" = "TroSkyDevAdmin!2026" ]; then
    log "DEV_ADMIN_PASSWORD is the public development default: no administrator account is created"
else
    create_admin=1
fi
unset admin_password

demo_flag=/tmp/trosky-demo-seed-needed
demo_days_left=2
rm -f "$demo_flag"
log "migrating the database, adding missing roles and permissions"
CREATE_ADMIN="$create_admin" DEMO_FLAG="$demo_flag" DEMO_DAYS_LEFT="$demo_days_left" python - <<'PY'
import ast
import asyncio
import os
from datetime import UTC, datetime, timedelta
from pathlib import Path

from sqlalchemy import func, select

from app.core.database import dispose_engine, transactional_session
from app.core.logging import configure_logging, get_logger
from app.core.permissions import SystemRole
from app.models.notifications import Notification
from app.models.routes import Route
from app.models.trips import Trip
from scripts.migrate_on_start import migrate
from scripts.seed_dev_data import ensure_dev_admin
from scripts.seed_reference_data import ensure_roles, seed_reference_data

logger = get_logger("render-start")


def demo_route_names() -> list[str]:
    """The names in scripts/seed_demo_data.py's ROUTES, read from its source:
    importing it loads the booking services, seconds more on 0.1 CPU."""
    tree = ast.parse(Path("scripts/seed_demo_data.py").read_text(encoding="utf-8"))
    return [
        node.args[0].value
        for node in ast.walk(tree)
        if isinstance(node, ast.Call)
        and getattr(node.func, "id", None) == "RouteSpec"
        and node.args
        and isinstance(node.args[0], ast.Constant)
    ]


def demo_inbox_mark() -> str | None:
    """DEMO_INBOX_MARK in scripts/seed_demo_data.py, read from its source."""
    tree = ast.parse(Path("scripts/seed_demo_data.py").read_text(encoding="utf-8"))
    for node in ast.walk(tree):
        if (
            isinstance(node, ast.Assign)
            and any(getattr(target, "id", None) == "DEMO_INBOX_MARK" for target in node.targets)
            and isinstance(node.value, ast.Constant)
        ):
            return str(node.value.value)
    return None


async def demo_seed_needed() -> bool:
    days = int(os.environ["DEMO_DAYS_LEFT"])
    mark = demo_inbox_mark()
    names = demo_route_names()
    async with transactional_session() as session:
        found = await session.execute(
            select(Route.name, func.max(Trip.scheduled_departure_at))
            .join(Trip, Trip.route_id == Route.id)
            .where(Route.name.in_(names))
            .group_by(Route.name)
        )
        last_by_route = {name: last for name, last in found.all()}
        inbox = None
        if mark is not None:
            inbox = await session.scalar(
                select(Notification.id).where(Notification.data.contains({"demo": mark})).limit(1)
            )
    # Per route: a route just added to the seed has no trips yet, while
    # the others still run days ahead.
    without_trips = [name for name in names if name not in last_by_route]
    last = min(last_by_route.values(), default=None)
    soon = datetime.now(UTC) + timedelta(days=days)
    trips_low = bool(without_trips) or last is None or last < soon
    needed = trips_low or (mark is not None and inbox is None)
    logger.info(
        "demo_trips_checked",
        last_departure=last.isoformat() if last else None,
        routes_without_trips=without_trips,
        demo_inbox_missing=mark is not None and inbox is None,
        seed_needed=needed,
    )
    return needed


async def main() -> None:
    configure_logging(log_level="INFO", json_logs=True)
    try:
        await seed_reference_data()
        if os.environ.get("CREATE_ADMIN") == "1":
            async with transactional_session() as session:
                roles = await ensure_roles(session)
                await ensure_dev_admin(session, roles[SystemRole.ADMIN.value])
        if os.environ.get("SEED_DEMO_DATA") == "true" and await demo_seed_needed():
            Path(os.environ["DEMO_FLAG"]).touch()
    finally:
        await dispose_engine()


# Synchronous (psycopg), so before the event loop starts. Skipped when the
# database is ahead of this code, after a rollback: scripts/migrate_on_start.py.
migrate(os.environ["DATABASE_URL_SYNC"])
asyncio.run(main())
PY

# --- The API ----------------------------------------------------------------
# Started first: Render's health check waits for it, and on 0.1 CPU it boots
# faster without Celery booting alongside. One Uvicorn worker. Uvicorn only
# rewrites the client address for proxies in --forwarded-allow-ips (default
# 127.0.0.1), so the app sees Render's proxy as the peer and
# app.core.client_ip applies TRUSTED_PROXY_CIDRS.
port="${PORT:-10000}"
log "starting the API on port $port"
gunicorn app.main:app \
    --worker-class uvicorn.workers.UvicornWorker \
    --workers 1 \
    --bind "0.0.0.0:$port" \
    --timeout 120 \
    --graceful-timeout 30 \
    --access-logfile - \
    --error-logfile - &
api_pid=$!
seed_pid=""
celery_pid=""

# Gunicorn isn't exec'd: it exits 0 when stopped, so a Celery crash could
# only end the container "successfully", and Render doesn't document
# restarting a web service that exits 0. Instead this script stays PID 1:
# Render's stop signal (SIGTERM) is passed on and the script exits 0; if
# either process ends by itself, the other is stopped and the container
# exits 1, which Render treats as a crash and restarts.
stop_all() {
    local pids="$api_pid $seed_pid $celery_pid"
    # shellcheck disable=SC2086 # word splitting wanted: one to three PIDs
    kill -TERM $pids 2>/dev/null || true
    # shellcheck disable=SC2086
    wait $pids 2>/dev/null || true
}
trap 'log "stopping (SIGTERM)"; stop_all; exit 0' TERM INT

# Wait (up to 10 minutes) for the API to answer, unless it stops.
for i in $(seq 1 300); do
    if ! kill -0 "$api_pid" 2>/dev/null; then
        log "the API stopped while starting"
        stop_all
        exit 1
    fi
    if curl -fsS -m 5 -o /dev/null "http://127.0.0.1:$port/health/live" 2>/dev/null; then
        log "the API answers"
        break
    fi
    sleep 2
done

# --- Demo trips: topped up while the API already answers --------------------
# Only when fewer than $demo_days_left days are left (checked above), so about
# once in five days. Before Celery, not alongside it: the two booting at once
# would come close to the 512 MB limit. In the background with `wait`, so a
# stop signal isn't held up until the seed ends. Demo data is optional: if
# loading it fails, Celery starts anyway.
if [ -f "$demo_flag" ]; then
    log "fewer than $demo_days_left days of demo trips left: loading demo stops, routes, trips and accounts"
    timeout 900 python -m scripts.seed_demo_data &
    seed_pid=$!
    if wait "$seed_pid"; then
        log "demo trips loaded"
    else
        log "loading the demo data failed (see above): carrying on without it"
    fi
    seed_pid=""
elif [ "${SEED_DEMO_DATA:-false}" = "true" ]; then
    log "$demo_days_left days or more of demo trips left: nothing to load"
fi

# --- Celery worker with embedded beat ---------------------------------------
# One task at a time, in one child process kept for good: its tasks share
# one event loop, and with it the database and Redis connections
# (app/workers/loop.py), so no fresh child per task is needed.
# /app isn't writable by the trosky user, so beat keeps its schedule in
# /tmp (lost on restart, which only means each periodic task runs at start).
log "starting the Celery worker with beat"
celery -A app.workers.celery_app worker \
    --beat --schedule /tmp/celerybeat-schedule \
    --pool prefork --concurrency 1 \
    --loglevel INFO &
celery_pid=$!

# --- Supervise both -----------------------------------------------------------
set +e
wait -n "$api_pid" "$celery_pid"
status=$?
set -e
if kill -0 "$api_pid" 2>/dev/null; then
    log "the Celery worker stopped (status $status): stopping the API"
else
    log "the API stopped (status $status): stopping the Celery worker"
fi
stop_all
exit 1

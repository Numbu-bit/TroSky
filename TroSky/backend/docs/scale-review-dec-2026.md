# Scale review, December 2026

What stands between the backend and millions of riders, checked against the code on main
(16 Dec 2026). Each finding says what breaks, when, and what to do.

## What already scales

- **Horizontal API.** Stateless FastAPI under Gunicorn/Uvicorn; the Kubernetes manifests run 3 to
  12 API replicas (`api-hpa.yaml`), a PodDisruptionBudget, and one scheduler replica so timed jobs
  don't run twice (`scheduler-deployment.yaml`). Migrations run once, in a Job.
- **Shared state lives outside the process.** Rate limits are a Redis Lua counter
  (`app/core/ratelimit.py`); seat holds and money are in Postgres under row locks; live positions
  fan out through Redis pub/sub, so a rider and the driver can be on different replicas.
- **Background work** runs in Celery workers with their own HPA, not in the API.
- **Indexes.** 107 declared indexes across the models; hot paths (trip search, bookings by
  passenger, tickets) are covered.

## Findings

### 1. Live tracking took one Redis connection per watching phone — fixed in this PR

`/ws/trips/{id}/track` opened `redis.pubsub()` per socket, and a subscription holds a pooled
connection while it lives. The pool is `REDIS_MAX_CONNECTIONS` (50) per process. The 51st phone
watching a bus on one worker took the last connection, and from then on **every** Redis call on
that worker failed with "Too many connections": rate limits (so every limited route), OTPs, seat-hold
locks, WebSocket tickets.

At rush hour a single full trotro is 14 to 33 riders, so two or three busy trips per worker were
enough.

**Fix:** `app/core/pubsub_hub.py`, one subscriber connection per process, outside the shared pool,
fanned out to sockets through small in-memory queues (latest position wins when a phone is slow).
A thousand riders on one trip are one Redis subscription. Tests:
`tests/integration/test_pubsub_hub.py` (80 sockets leave the shared pool untouched).

### 2. Postgres connections at full scale — needs a pooler before launch

Each API worker has `DATABASE_POOL_SIZE` 10 + `DATABASE_MAX_OVERFLOW` 20 = up to 30 connections.
At the HPA's maximum, 12 replicas × 4 workers × 30 = **1,440**, plus Celery workers. Managed
Postgres plans usually allow 100 to 500. Under a spike the database refuses connections and every
request fails, which is exactly when demand is highest.

**Do before launch:** put PgBouncer (transaction pooling) in front of Postgres, or use the
provider's pooler, and point `DATABASE_URL` at it. With asyncpg behind transaction pooling, set
`statement_cache_size=0` (and `prepared_statement_cache_size=0` in SQLAlchemy's asyncpg URL).
Then size `DATABASE_POOL_SIZE` per worker to `pooler limit ÷ (replicas × workers)`. This is
infrastructure, not code, so it's listed here instead of changed.

### 3. Admin live stream takes a shared-pool connection per admin screen — fine for now

`/admin/stream` (Server-Sent Events) with `positions` still `psubscribe`s on a connection from the
shared pool, one per open admin stream. Admins are a handful of people, far below the 50-connection
limit. If admin screens ever number in the dozens per worker, move them onto the hub (it would need
pattern subscriptions).

### 3b. One account could pile up tracking sockets — capped in this PR

The pool limit used to cap tracking sockets by accident. With the hub there's no such cap, so an
account may now hold at most `WS_TRACK_MAX_SOCKETS_PER_USER` (5) open tracking sockets at once
(a Redis counter, cleared by its TTL if a worker dies); the 6th is refused with 1008.

### 4. Staging runs on one free worker — expected

Render's free plan runs one Gunicorn worker with Celery inside the same container
(`scripts/render-start.sh`) and sleeps when idle (about 90 s to wake). That's right for testing.
Production uses the Kubernetes manifests; nothing in the app assumes the single container.

## Next checks worth running

- A load test of trip search, booking and boarding with `tests/load/` against a staging-sized
  database, to get real p95 numbers per endpoint.
- Postgres slow-query log on staging for a week, to catch any query that outgrows its index.

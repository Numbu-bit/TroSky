import { env } from '@/lib/env'
import { localStore } from '@/lib/storage'

/**
 * When an admin last touched the dashboard, in any of its tabs: one time,
 * shared through localStorage, so working in one tab keeps the others signed
 * in, and a laptop opened again hours later is signed out.
 */
const KEY = 'trosky-admin:last-active'

export const IDLE_LIMIT_MS = env.idleMinutes * 60_000
/** How long before signing out the admin is asked whether they are there. */
export const IDLE_WARNING_MS = 2 * 60_000

/** The same time for this tab, for browsers that block storage. */
let lastHere: number | null = null

export function markActive(now = Date.now()): void {
  localStore.set(KEY, String(now))
  lastHere = localStore.get(KEY) === String(now) ? null : now
}

/**
 * When the admin last touched the dashboard, in milliseconds since 1970;
 * null before anything was recorded. Every API request sends it as
 * `X-Last-Activity`, so the backend ends an idle session too, even while the
 * dashboard keeps fetching on its own.
 */
export function lastActive(): number | null {
  const stored = Number(localStore.get(KEY) ?? Number.NaN)
  const last = Math.max(Number.isFinite(stored) ? stored : 0, lastHere ?? 0)
  return last === 0 ? null : last
}

/** Milliseconds left before signing out; null when there is nothing to count from. */
export function idleTimeLeft(now = Date.now()): number | null {
  if (IDLE_LIMIT_MS === 0) return null
  const last = lastActive()
  if (last === null) return null
  // A time ahead of the clock (it was set back) counts as just now.
  return Math.min(last, now) + IDLE_LIMIT_MS - now
}

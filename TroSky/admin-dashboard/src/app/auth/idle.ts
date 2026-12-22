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

export function markActive(now = Date.now()): void {
  localStore.set(KEY, String(now))
}

/** Milliseconds left before signing out; null when there is nothing to count from. */
export function idleTimeLeft(now = Date.now()): number | null {
  if (IDLE_LIMIT_MS === 0) return null
  const last = Number(localStore.get(KEY) ?? Number.NaN)
  if (!Number.isFinite(last)) return null
  // A time ahead of the clock (it was set back) counts as just now.
  return Math.min(last, now) + IDLE_LIMIT_MS - now
}

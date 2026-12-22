const raw = import.meta.env

function clamp(value: number, min: number, max: number): number {
  return Number.isFinite(value) ? Math.min(Math.max(value, min), max) : min
}

/** Minutes from the build's setting: 30 unless it is a number, and 0 only when it says 0. */
export function idleMinutes(setting: string | undefined): number {
  const minutes = setting?.trim() ? Number(setting) : 30
  if (!Number.isFinite(minutes) || minutes < 0) return 30
  // The question comes 2 minutes before: under 5 it would hardly ever go away.
  return minutes === 0 ? 0 : clamp(minutes, 5, 240)
}

export const env = {
  /** e.g. "/api/v1" (dev proxy) or "https://api.example.com/api/v1". */
  apiBaseUrl: raw.VITE_API_BASE_URL || '/api/v1',
  demoMode: raw.VITE_DEMO_MODE === 'true',
  enabledModules: (raw.VITE_ENABLED_MODULES ?? '')
    .split(',')
    .map((key) => key.trim())
    .filter(Boolean),
  /** Live data refresh, 5-10 s (SRS FR-006). */
  liveRefreshSeconds: clamp(Number(raw.VITE_LIVE_REFRESH_SECONDS ?? 8), 5, 10),
  /** Minutes without a touch before an admin is signed out; 0 turns it off. */
  idleMinutes: idleMinutes(raw.VITE_IDLE_SIGN_OUT_MINUTES),
} as const

/**
 * What the generated API paths (which start "/api/v1/...") are appended to:
 * the base URL without its "/api/v1" suffix. Empty for a same-origin API.
 */
export const apiOrigin = env.apiBaseUrl.replace(/\/api\/v1\/?$/, '')

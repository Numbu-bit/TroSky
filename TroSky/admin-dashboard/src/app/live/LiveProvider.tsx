import { useQueryClient } from '@tanstack/react-query'
import { useCallback, useEffect, useMemo, useState, type ReactNode } from 'react'

import { api, unwrap } from '@/api/client'
import type { Schemas } from '@/api/types'
import { apiOrigin, env } from '@/lib/env'
import { localStore } from '@/lib/storage'

import { useAuth } from '../auth/auth-context'
import { LiveContext, type LiveStatus } from './live-context'

const SAVER_KEY = 'trosky-admin:data-saver'
const SOUND_KEY = 'trosky-admin:sos-sound'

/** Which cached data each pushed event (by its full type, else its topic) makes stale. */
const INVALIDATES: Record<string, string[]> = {
  sos: ['sos', 'alerts', 'overview', 'notifications'],
  complaint: ['complaints', 'alerts', 'overview', 'notifications'],
  approval: ['approvals', 'alerts', 'notifications'],
  fraud: ['fraud', 'alerts'],
  // Passengers booking, paying, cancelling or losing an unpaid hold, and
  // drivers' answers to their bookings (topics "bookings" and "dispatch").
  booking: ['bookings', 'dispatch', 'trips', 'overview', 'revenue', 'notifications'],
  trip: ['dispatch', 'trips'],
  passenger: ['dispatch', 'trips', 'bookings'],
  // Any status change, the driver's, an admin's or the system's own.
  'trip.status_changed': [
    'trips',
    'trip',
    'live-trips',
    'dispatch',
    'bookings',
    'alerts',
    'overview',
  ],
  // A cancellation waiting for review; a refund to approve.
  cancellation: ['bookings', 'alerts', 'overview', 'notifications'],
  refund: ['bookings', 'alerts', 'overview', 'notifications'],
  // Someone signed up.
  account: ['accounts', 'user-growth', 'funnel', 'overview'],
  incident: ['incidents', 'alerts', 'overview', 'notifications'],
  rating: ['driver-ratings'],
  // A message from the public website's forms.
  enquiry: ['enquiries'],
}

/** Every event the stream sends (the SSE event name), bus positions apart. */
const EVENT_TYPES = [
  'sos.created',
  'sos.updated',
  'complaint.created',
  'complaint.updated',
  'approval.requested',
  'approval.document_uploaded',
  'fraud.flagged',
  'fraud.updated',
  'booking.created',
  'booking.confirmed',
  'booking.cancelled',
  'booking.expired',
  'booking.awaiting_acceptance',
  'booking.accepted',
  'booking.moved',
  'booking.not_accepted',
  'booking.awaiting_next_vehicle',
  'booking.ended_after_no_show',
  'trip.accepted',
  'trip.declined',
  'trip.status_changed',
  'passenger.alighted',
  'passenger.no_show',
  'cancellation.requested',
  'refund.requested',
  'account.created',
  'incident.reported',
  'rating.created',
  'enquiry.received',
] as const

/**
 * How often the open page re-checks everything it shows, stream or not:
 * a safety net for anything the stream missed while it was reconnecting,
 * and for changes nothing announces (a wallet top-up, for one).
 */
export const RECHECK_MS = 60_000
export const RECHECK_SAVER_MS = 5 * 60_000

interface PositionEvent {
  trip_id: string
  latitude: number
  longitude: number
  heading_degrees: string | null
  recorded_at: string
}

function useOnline(): boolean {
  const [online, setOnline] = useState(() => navigator.onLine)
  useEffect(() => {
    const on = () => setOnline(true)
    const off = () => setOnline(false)
    window.addEventListener('online', on)
    window.addEventListener('offline', off)
    return () => {
      window.removeEventListener('online', on)
      window.removeEventListener('offline', off)
    }
  }, [])
  return online
}

/**
 * Live data for the signed-in admin: the backend's event stream when it is
 * reachable (GET /admin/stream), reconnecting with backoff, and polling
 * meanwhile. Demo mode always polls.
 */
export function LiveProvider({ children }: { children: ReactNode }) {
  const queryClient = useQueryClient()
  const { state } = useAuth()
  const online = useOnline()
  const [streaming, setStreaming] = useState(false)
  const [dataSaver, setSaver] = useState(() => localStore.get(SAVER_KEY) === 'on')
  const [soundOn, setSound] = useState(() => localStore.get(SOUND_KEY) === 'on')
  const signedIn = state.status === 'signed-in'

  useEffect(() => {
    if (!signedIn || env.demoMode || typeof EventSource === 'undefined') return
    let source: EventSource | null = null
    let retry = 0
    let timer: ReturnType<typeof setTimeout> | undefined
    let stopped = false
    // Asking for a ticket, or open: either way, not to be started again.
    let connecting = false
    let open = false

    const schedule = () => {
      if (stopped) return
      const delay = Math.min(60_000, 5_000 * 2 ** retry)
      retry += 1
      timer = setTimeout(() => void connect(), delay)
    }

    // Back online, or back to the tab: try now rather than at the end of a
    // wait that may have grown to a minute while the network was down.
    const reconnectNow = () => {
      if (stopped || open || connecting) return
      clearTimeout(timer)
      retry = 0
      void connect()
    }
    const onVisible = () => {
      if (document.visibilityState === 'visible') reconnectNow()
    }

    function handle(type: string, data: string) {
      if (type === 'position') {
        const moved = JSON.parse(data) as PositionEvent
        queryClient.setQueryData<Schemas['LiveTripResponse'][]>(['live-trips'], (trips) =>
          trips?.map((trip) =>
            trip.trip_id === moved.trip_id
              ? {
                  ...trip,
                  latitude: moved.latitude,
                  longitude: moved.longitude,
                  heading: moved.heading_degrees,
                  updated_at: moved.recorded_at,
                  is_stale: false,
                }
              : trip,
          ),
        )
        return
      }
      const roots = INVALIDATES[type] ?? INVALIDATES[type.split('.')[0] ?? ''] ?? []
      for (const root of roots) void queryClient.invalidateQueries({ queryKey: [root] })
    }

    async function connect() {
      connecting = true
      // EventSource can't send the token as a header, and a token in the URL
      // ends up in proxy and server logs: open it with a one-time ticket
      // instead, a new one each time. The request renews an expired token
      // like any other, and signs the admin out if the session is over.
      let ticket: string
      try {
        ticket = (await unwrap(api.POST('/api/v1/auth/ws/ticket'))).ticket
      } catch {
        connecting = false
        schedule()
        return
      }
      connecting = false
      if (stopped) return
      const url = new URL(`${apiOrigin}/api/v1/admin/stream`, window.location.origin)
      url.searchParams.set('ticket', ticket)
      source = new EventSource(url)
      open = true
      source.onopen = () => {
        retry = 0
        setStreaming(true)
      }
      source.onerror = () => {
        source?.close()
        open = false
        setStreaming(false)
        schedule()
      }
      for (const type of [...EVENT_TYPES, 'position']) {
        source.addEventListener(type, (event) => handle(type, (event as MessageEvent<string>).data))
      }
      // The server re-checks access while the stream is open and ends it
      // once access is gone (signed out, suspended, permissions taken away).
      // Asking for a new ticket settles which: a session that is over signs
      // the admin out, and one that may no longer follow the feed is refused
      // and retried later.
      source.addEventListener('end', () => {
        source?.close()
        open = false
        setStreaming(false)
        void connect()
      })
    }

    window.addEventListener('online', reconnectNow)
    document.addEventListener('visibilitychange', onVisible)
    void connect()
    return () => {
      stopped = true
      source?.close()
      clearTimeout(timer)
      window.removeEventListener('online', reconnectNow)
      document.removeEventListener('visibilitychange', onVisible)
      setStreaming(false)
    }
  }, [signedIn, queryClient])

  useEffect(() => {
    if (!signedIn || env.demoMode) return
    const timer = setInterval(
      () => {
        // Only what is on screen is fetched again; the rest is just marked stale.
        if (document.visibilityState !== 'hidden') void queryClient.invalidateQueries()
      },
      dataSaver ? RECHECK_SAVER_MS : RECHECK_MS,
    )
    return () => clearInterval(timer)
  }, [signedIn, dataSaver, queryClient])

  const setDataSaver = useCallback((on: boolean) => {
    setSaver(on)
    if (on) localStore.set(SAVER_KEY, 'on')
    else localStore.remove(SAVER_KEY)
  }, [])
  const setSoundOn = useCallback((on: boolean) => {
    setSound(on)
    if (on) localStore.set(SOUND_KEY, 'on')
    else localStore.remove(SOUND_KEY)
  }, [])

  const status: LiveStatus = !online ? 'offline' : streaming ? 'stream' : 'polling'
  const value = useMemo(
    () => ({ status, dataSaver, setDataSaver, soundOn, setSoundOn }),
    [status, dataSaver, setDataSaver, soundOn, setSoundOn],
  )
  return <LiveContext value={value}>{children}</LiveContext>
}

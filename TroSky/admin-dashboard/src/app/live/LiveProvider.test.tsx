import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { act, render, waitFor } from '@testing-library/react'
import { http, HttpResponse } from 'msw'
import { vi } from 'vitest'

import { tokenStore } from '@/api/tokens'
import { server } from '@/test/server'

import { AuthContext, type AdminMe } from '../auth/auth-context'
import { LiveProvider, RECHECK_MS } from './LiveProvider'

// The stream is only opened against a real backend, never in demo mode.
vi.mock(import('@/lib/env'), async (original) => {
  const actual = await original()
  return { ...actual, env: { ...actual.env, demoMode: false } }
})

/** An EventSource that records each connection and plays the server's part. */
class FakeEventSource {
  static opened: FakeEventSource[] = []
  readonly url: URL
  onopen: (() => void) | null = null
  onerror: (() => void) | null = null
  closed = false
  private readonly listeners = new Map<string, ((event: MessageEvent<string>) => void)[]>()

  constructor(url: string | URL) {
    this.url = new URL(String(url))
    FakeEventSource.opened.push(this)
  }

  addEventListener(type: string, listener: (event: MessageEvent<string>) => void) {
    this.listeners.set(type, [...(this.listeners.get(type) ?? []), listener])
  }

  close() {
    this.closed = true
  }

  emit(type: string, data = '{}') {
    for (const listener of this.listeners.get(type) ?? [])
      listener(new MessageEvent(type, { data }))
  }
}

function ticketOf(source: FakeEventSource | undefined): string | null {
  return source?.url.searchParams.get('ticket') ?? null
}

/** Hands out t1, t2, ... from POST /auth/ws/ticket; ``down`` makes it unreachable. */
function issuesTickets(network = { down: false }) {
  let issued = 0
  server.use(
    http.post('*/api/v1/auth/ws/ticket', () => {
      if (network.down) return HttpResponse.error()
      issued += 1
      return HttpResponse.json(
        { ticket: `t${issued}`, expires_in: 60, expires_at: '2026-12-04T00:01:00Z' },
        { status: 201 },
      )
    }),
  )
  return network
}

function renderLive(client = new QueryClient()) {
  const auth = {
    state: { status: 'signed-in' as const, me: {} as AdminMe, permissions: new Set<string>() },
    login: async () => ({ done: true as const }),
    finishSignIn: async () => {},
    logout: async () => {},
  }
  return render(
    <QueryClientProvider client={client}>
      <AuthContext value={auth}>
        <LiveProvider>{null}</LiveProvider>
      </AuthContext>
    </QueryClientProvider>,
  )
}

function renewsTo(access: string, refresh: string, counter?: { calls: number }) {
  server.use(
    http.post('*/api/v1/auth/refresh', () => {
      if (counter) counter.calls += 1
      return HttpResponse.json({
        access_token: access,
        refresh_token: refresh,
        token_type: 'bearer',
        expires_in: 900,
        session_id: 's',
      })
    }),
  )
}

beforeEach(() => {
  FakeEventSource.opened = []
  vi.stubGlobal('EventSource', FakeEventSource)
  issuesTickets()
})

afterEach(() => {
  vi.unstubAllGlobals()
})

describe('the live feed', () => {
  it('opens with a one-time ticket, never the token', async () => {
    // A token in the URL ended up in the dev server's log, and in any proxy's.
    tokenStore.set({ access_token: 'a1', refresh_token: 'r1' })
    renderLive()
    await waitFor(() => expect(FakeEventSource.opened).toHaveLength(1))

    const url = FakeEventSource.opened[0]?.url
    expect(ticketOf(FakeEventSource.opened[0])).toBe('t1')
    expect(url?.searchParams.has('token')).toBe(false)
    expect(url?.href).not.toContain('a1')
  })

  it('asks for a new ticket when the server ends the stream', async () => {
    tokenStore.set({ access_token: 'a1', refresh_token: 'r1' })
    renderLive()
    await waitFor(() => expect(FakeEventSource.opened).toHaveLength(1))

    act(() => FakeEventSource.opened[0]?.emit('end', '{"reason": "Session revoked."}'))

    await waitFor(() => expect(FakeEventSource.opened).toHaveLength(2))
    expect(FakeEventSource.opened[0]?.closed).toBe(true)
    expect(ticketOf(FakeEventSource.opened[1])).toBe('t2')
  })

  it('renews an expired token before asking for the ticket', async () => {
    tokenStore.set({ access_token: 'expired', refresh_token: 'r1' })
    renewsTo('a2', 'r2')
    server.use(
      http.post('*/api/v1/auth/ws/ticket', ({ request }) =>
        request.headers.get('Authorization') === 'Bearer a2'
          ? HttpResponse.json(
              { ticket: 'fresh', expires_in: 60, expires_at: '2026-12-04T00:01:00Z' },
              { status: 201 },
            )
          : HttpResponse.json({ error: { code: 'TOKEN_EXPIRED' } }, { status: 401 }),
      ),
    )
    renderLive()

    await waitFor(() => expect(FakeEventSource.opened).toHaveLength(1))
    expect(ticketOf(FakeEventSource.opened[0])).toBe('fresh')
  })

  it('reconnects as soon as the browser is back online', async () => {
    tokenStore.set({ access_token: 'a1', refresh_token: 'r1' })
    const network = issuesTickets({ down: true })
    renderLive()
    // Offline: no ticket, so nothing opened, and a retry waits.
    await new Promise((resolve) => setTimeout(resolve, 50))
    expect(FakeEventSource.opened).toHaveLength(0)

    network.down = false
    act(() => {
      window.dispatchEvent(new Event('online'))
    })

    await waitFor(() => expect(FakeEventSource.opened).toHaveLength(1))
  })
})

describe("passengers' actions", () => {
  it.each([
    ['booking.created', 'bookings'],
    ['booking.confirmed', 'revenue'],
    ['booking.cancelled', 'bookings'],
    ['booking.expired', 'bookings'],
    ['booking.accepted', 'bookings'],
    ['cancellation.requested', 'bookings'],
    ['refund.requested', 'bookings'],
    ['account.created', 'accounts'],
    ['account.created', 'user-growth'],
    ['incident.reported', 'incidents'],
    ['rating.created', 'driver-ratings'],
    ['passenger.alighted', 'bookings'],
    ['passenger.no_show', 'bookings'],
    ['booking.awaiting_next_vehicle', 'bookings'],
  ])('%s refreshes %s', async (type, root) => {
    tokenStore.set({ access_token: 'a1', refresh_token: 'r1' })
    const client = new QueryClient()
    const invalidate = vi.spyOn(client, 'invalidateQueries')
    renderLive(client)
    await waitFor(() => expect(FakeEventSource.opened).toHaveLength(1))

    act(() => FakeEventSource.opened[0]?.emit(type))

    expect(invalidate).toHaveBeenCalledWith({ queryKey: [root] })
  })

  it('re-checks what the page shows every minute', () => {
    vi.useFakeTimers()
    try {
      tokenStore.set({ access_token: 'a1', refresh_token: 'r1' })
      const client = new QueryClient()
      const invalidate = vi.spyOn(client, 'invalidateQueries')
      renderLive(client)

      act(() => vi.advanceTimersByTime(RECHECK_MS - 1))
      expect(invalidate).not.toHaveBeenCalled()
      act(() => vi.advanceTimersByTime(1))
      expect(invalidate).toHaveBeenCalledTimes(1)
      expect(invalidate).toHaveBeenCalledWith()
    } finally {
      vi.useRealTimers()
    }
  })
})

import { http, HttpResponse } from 'msw'

import { markActive } from '@/app/auth/idle'
import { localStore } from '@/lib/storage'
import { server } from '@/test/server'

import { api, onStepUpNeeded, refreshSession } from './client'
import { tokenStore } from './tokens'

describe('refreshing the session', () => {
  it('can renew after an earlier attempt found no refresh token', async () => {
    // Landing signed out: nothing to refresh.
    expect(await refreshSession()).toBe('ended')

    // Later, signed in: the token is renewed, not refused from memory.
    tokenStore.set({ access_token: 'old', refresh_token: 'demo-refresh.x.y.z' })
    server.use(
      http.post('*/api/v1/auth/refresh', () =>
        HttpResponse.json({
          access_token: 'new-access',
          refresh_token: 'new-refresh',
          token_type: 'bearer',
          expires_in: 900,
          session_id: 's',
        }),
      ),
    )
    expect(await refreshSession()).toBe('renewed')
    expect(tokenStore.access).toBe('new-access')
  })

  it('shares one request between callers, as refresh tokens rotate', async () => {
    tokenStore.set({ access_token: 'old', refresh_token: 'r1' })
    let calls = 0
    server.use(
      http.post('*/api/v1/auth/refresh', async () => {
        calls += 1
        return HttpResponse.json({
          access_token: `a${calls}`,
          refresh_token: `r${calls + 1}`,
          token_type: 'bearer',
          expires_in: 900,
          session_id: 's',
        })
      }),
    )
    const results = await Promise.all([refreshSession(), refreshSession(), refreshSession()])
    expect(results).toEqual(['renewed', 'renewed', 'renewed'])
    expect(calls).toBe(1)
  })

  it('clears the tokens when the refresh token is refused', async () => {
    tokenStore.set({ access_token: 'old', refresh_token: 'revoked' })
    server.use(
      http.post('*/api/v1/auth/refresh', () =>
        HttpResponse.json(
          { error: { code: 'TOKEN_INVALID', message: 'No', details: {} } },
          { status: 401 },
        ),
      ),
    )
    expect(await refreshSession()).toBe('ended')
    expect(tokenStore.refresh).toBeNull()
  })

  it('keeps the tokens when the server cannot be reached', async () => {
    tokenStore.set({ access_token: 'old', refresh_token: 'still-good' })
    server.use(http.post('*/api/v1/auth/refresh', () => HttpResponse.error()))

    expect(await refreshSession()).toBe('unreachable')
    expect(tokenStore.refresh).toBe('still-good')
  })

  // A gateway or server error, or a rate limit, is no verdict on the token.
  it.each([500, 502, 503, 429])('keeps the tokens when the refresh gets a %i', async (status) => {
    tokenStore.set({ access_token: 'old', refresh_token: 'still-good' })
    server.use(
      http.post('*/api/v1/auth/refresh', () => new HttpResponse('Bad Gateway', { status })),
    )

    expect(await refreshSession()).toBe('unreachable')
    expect(tokenStore.refresh).toBe('still-good')
  })
})

describe('telling the backend when the admin was last active', () => {
  const KEY = 'trosky-admin:last-active'
  beforeEach(() => localStore.remove(KEY))

  /** The headers the next GET /admin/me arrives with. */
  async function sent(): Promise<Headers> {
    let headers: Headers | null = null
    server.use(
      http.get('*/api/v1/admin/me', ({ request }) => {
        headers = request.headers
        return HttpResponse.json({}, { status: 200 })
      }),
    )
    await api.GET('/api/v1/admin/me')
    if (!headers) throw new Error('No request was sent.')
    return headers
  }

  it('sends the time of the last touch with the token', async () => {
    tokenStore.set({ access_token: 'access', refresh_token: 'refresh' })
    const touched = Date.now() - 5 * 60_000
    markActive(touched)

    const headers = await sent()

    expect(headers.get('Authorization')).toBe('Bearer access')
    expect(headers.get('X-Last-Activity')).toBe(String(touched))
  })

  it('sends nothing before a touch is recorded, so the backend counts from now', async () => {
    tokenStore.set({ access_token: 'access', refresh_token: 'refresh' })

    const headers = await sent()

    expect(headers.get('Authorization')).toBe('Bearer access')
    expect(headers.get('X-Last-Activity')).toBeNull()
  })

  it('sends nothing when signed out', async () => {
    markActive()

    const headers = await sent()

    expect(headers.get('Authorization')).toBeNull()
    expect(headers.get('X-Last-Activity')).toBeNull()
  })
})

describe('a change that needs a fresh code', () => {
  afterEach(() => onStepUpNeeded(() => Promise.resolve(false)))

  function refuseOnce() {
    const keys: (string | null)[] = []
    server.use(
      http.post('*/api/v1/admin/wallets/:userId/adjustments', ({ request }) => {
        keys.push(request.headers.get('Idempotency-Key'))
        return keys.length === 1
          ? HttpResponse.json(
              {
                error: {
                  code: 'STEP_UP_REQUIRED',
                  message: 'Enter the code from your authenticator app to continue.',
                  details: { step_up_seconds: 900 },
                },
              },
              { status: 403 },
            )
          : HttpResponse.json({ ok: true }, { status: 201 })
      }),
    )
    return keys
  }

  const adjust = () =>
    api.POST('/api/v1/admin/wallets/{user_id}/adjustments', {
      params: { path: { user_id: 'u1' } },
      headers: { 'Idempotency-Key': '7c1d2f3a-0000-4000-8000-000000000001' },
      body: { direction: 'credit', amount: '10.00', reason: 'Goodwill' },
    })

  it('is sent again, the same request, once a code is entered', async () => {
    tokenStore.set({ access_token: 'demo-access.x.y.z', refresh_token: 'demo-refresh.x.y.z' })
    const keys = refuseOnce()
    let asked = 0
    onStepUpNeeded(async () => {
      asked += 1
      return true
    })
    const { response } = await adjust()
    expect(response.status).toBe(201)
    expect(asked).toBe(1)
    expect(keys).toEqual([
      '7c1d2f3a-0000-4000-8000-000000000001',
      '7c1d2f3a-0000-4000-8000-000000000001',
    ])
  })

  it('is answered with the refusal when no code is entered', async () => {
    tokenStore.set({ access_token: 'demo-access.x.y.z', refresh_token: 'demo-refresh.x.y.z' })
    const keys = refuseOnce()
    onStepUpNeeded(() => Promise.resolve(false))
    const { response, error } = await adjust()
    expect(response.status).toBe(403)
    expect(error).toMatchObject({ error: { code: 'STEP_UP_REQUIRED' } })
    expect(keys).toHaveLength(1)
  })
})

import './LoginPage'
import '@/features/overview/OverviewPage'
import '@/features/team/MySessionsPage'

import { act, screen, waitFor } from '@testing-library/react'

import { raiseDemoSos } from '@/api/demo/triggers'
import { tokenStore } from '@/api/tokens'
import { localStore } from '@/lib/storage'
import { ADMIN, renderApp, staffWith } from '@/test/render'

import { IDLE_LIMIT_MS, IDLE_WARNING_MS, idleTimeLeft, markActive } from './idle'

const KEY = 'trosky-admin:last-active'
const SECOND = 1000

/** Time passing with nobody at the desk: the clock jumps, the page checks. */
function leaveFor(ms: number) {
  act(() => {
    vi.setSystemTime(Date.now() + ms)
    document.dispatchEvent(new Event('visibilitychange'))
  })
}

beforeEach(() => localStore.remove(KEY))

describe('a dashboard left alone', () => {
  // Without the SOS permission: the demo's waiting SOS would hold it off.
  it('asks first, and goes on when someone is there', async () => {
    const { user } = renderApp('/me/sessions', { as: staffWith('reports:view') })
    await screen.findByRole('heading', { name: 'Where you’re signed in' })
    leaveFor(IDLE_LIMIT_MS - IDLE_WARNING_MS + SECOND)
    expect(
      await screen.findByRole('alertdialog', { name: 'Are you still there?' }),
    ).toBeInTheDocument()
    await user.click(screen.getByRole('button', { name: 'Stay signed in' }))
    await waitFor(() => expect(screen.queryByRole('alertdialog')).not.toBeInTheDocument())
    expect(idleTimeLeft()).toBeGreaterThan(IDLE_LIMIT_MS - 10 * SECOND)
    expect(tokenStore.refresh).toBeTruthy()
  })

  it('is signed out, and says why', async () => {
    const { router } = renderApp('/me/sessions', { as: ADMIN })
    await screen.findByRole('heading', { name: 'Where you’re signed in' })
    leaveFor(IDLE_LIMIT_MS + SECOND)
    expect(await screen.findByText(/signed out because nobody used/)).toBeInTheDocument()
    expect(router.state.location.search).toContain(encodeURIComponent('/me/sessions'))
    expect(tokenStore.refresh).toBeNull()
  })

  it('stays signed in while another tab is in use', async () => {
    renderApp('/me/sessions', { as: ADMIN })
    await screen.findByRole('heading', { name: 'Where you’re signed in' })
    act(() => {
      vi.setSystemTime(Date.now() + IDLE_LIMIT_MS + SECOND)
      markActive()
      document.dispatchEvent(new Event('visibilitychange'))
    })
    expect(screen.queryByRole('alertdialog')).not.toBeInTheDocument()
    expect(screen.getByRole('heading', { name: 'Where you’re signed in' })).toBeInTheDocument()
  })

  it('stays signed in while an SOS waits for someone', async () => {
    raiseDemoSos()
    renderApp('/me/sessions', { as: ADMIN })
    await screen.findByRole('heading', { name: 'Where you’re signed in' })
    await screen.findAllByRole('alert')
    leaveFor(IDLE_LIMIT_MS - SECOND)
    expect(screen.queryByRole('alertdialog')).not.toBeInTheDocument()
    expect(idleTimeLeft()).toBeGreaterThan(IDLE_LIMIT_MS - 10 * SECOND)
  })

  it('isn’t signed back in by reopening it hours later', async () => {
    markActive(Date.now() - IDLE_LIMIT_MS - SECOND)
    renderApp('/me/sessions', { as: ADMIN })
    expect(await screen.findByText(/signed out because nobody used/)).toBeInTheDocument()
    expect(tokenStore.refresh).toBeNull()
  })
})

describe('idleTimeLeft', () => {
  it('has nothing to count from before the first sign-in', () => {
    expect(idleTimeLeft()).toBeNull()
  })

  it('counts a time ahead of the clock as just now', () => {
    markActive(Date.now() + 60 * 60_000)
    expect(idleTimeLeft()).toBe(IDLE_LIMIT_MS)
  })
})

import './ChangePasswordPage'
import './MySessionsPage'

import { screen, waitFor } from '@testing-library/react'

import { DEMO_PASSWORD } from '@/api/demo/accounts'
import { ADMIN, renderApp } from '@/test/render'
import { server } from '@/test/server'

type User = ReturnType<typeof renderApp>['user']

async function fill(user: User, current: string, next: string, again = next) {
  const field = async (label: string, text: string) => {
    const input = screen.getByLabelText(label)
    await user.clear(input)
    await user.type(input, text)
  }
  await screen.findByLabelText('Current password')
  await field('Current password', current)
  await field('New password', next)
  await field('New password again', again)
  await user.click(screen.getByRole('button', { name: 'Change password' }))
}

describe('Change password', () => {
  it('sets a new one, then shows where they’re signed in', async () => {
    const { user, router } = renderApp('/me/password', { as: ADMIN })
    await fill(user, DEMO_PASSWORD, 'Kente-2027-cloth')
    expect(
      await screen.findByText('Password changed. Your other devices are signed out.'),
    ).toBeInTheDocument()
    await waitFor(() => expect(router.state.location.pathname).toBe('/me/sessions'))
  })

  it('says when the current one is wrong, asking the server only once', async () => {
    let asked = 0
    server.events.on('request:start', ({ request }) => {
      if (request.url.endsWith('/change-password')) asked += 1
    })
    const { user, router } = renderApp('/me/password', { as: ADMIN })
    await fill(user, 'Not-the-one-1', 'Kente-2027-cloth')
    expect(await screen.findByText('The current password is incorrect.')).toBeInTheDocument()
    server.events.removeAllListeners()
    // A second try would count towards locking the account.
    expect(asked).toBe(1)
    expect(router.state.location.pathname).toBe('/me/password')
  })

  it('checks the new one before sending it', async () => {
    const { user } = renderApp('/me/password', { as: ADMIN })
    await fill(user, DEMO_PASSWORD, 'short')
    expect(await screen.findByText('Use at least 8 characters.')).toBeInTheDocument()
    await fill(user, DEMO_PASSWORD, DEMO_PASSWORD)
    expect(await screen.findByText('Choose a password you don’t use now.')).toBeInTheDocument()
    await fill(user, DEMO_PASSWORD, 'Kente-2027-cloth', 'Kente-2027-clot')
    expect(await screen.findByText('The two passwords don’t match.')).toBeInTheDocument()
  })
})

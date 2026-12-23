// Loaded up front: the screens these tests open are lazy.
import './LoginPage'
import '@/features/overview/OverviewPage'
import '@/features/wallets/WalletsPage'

import { screen, waitFor, within } from '@testing-library/react'
import { http, HttpResponse } from 'msw'

import { DEMO_PASSWORD } from '@/api/demo/accounts'
import { getDb } from '@/api/demo/db'
import { walletFor } from '@/api/demo/db/extras'
import { codeAt, stepAt } from '@/api/demo/totp'
import { forgetStepUp, turnOnForTest } from '@/api/demo/twoStep'
import { tokenStore } from '@/api/tokens'
import { formatMoney } from '@/lib/format'
import { ADMIN, renderApp } from '@/test/render'
import { server } from '@/test/server'

async function password(user: ReturnType<typeof renderApp>['user']) {
  await user.type(await screen.findByLabelText('Phone number or email'), ADMIN.email)
  await user.type(screen.getByLabelText('Password'), DEMO_PASSWORD)
  await user.click(screen.getByRole('button', { name: 'Sign in' }))
}

describe('signing in with two-step sign-in on', () => {
  it('asks for the code after the password', async () => {
    const { secret } = turnOnForTest(ADMIN.id)
    const { user, router } = renderApp('/login')
    await password(user)

    const code = await screen.findByLabelText('Code from your authenticator app')
    expect(tokenStore.access).toBeFalsy()
    await user.type(code, '000000')
    await user.click(screen.getByRole('button', { name: 'Continue' }))
    expect(await screen.findByRole('alert')).toHaveTextContent(
      'That code isn’t right. 4 tries left.',
    )

    await user.type(code, await codeAt(secret, stepAt()))
    await user.click(screen.getByRole('button', { name: 'Continue' }))
    await waitFor(() => expect(router.state.location.pathname).toBe('/overview'))
    expect(tokenStore.refresh).toBeTruthy()
  })

  it('takes a recovery code instead, once', async () => {
    const { codes } = turnOnForTest(ADMIN.id)
    const { user, router } = renderApp('/login')
    await password(user)
    await user.click(await screen.findByRole('button', { name: 'Use a recovery code' }))
    await user.type(screen.getByLabelText('Recovery code'), codes[0]!.toLowerCase())
    await user.click(screen.getByRole('button', { name: 'Continue' }))
    await waitFor(() => expect(router.state.location.pathname).toBe('/overview'))
  })

  it('goes back to the password after the last wrong try', async () => {
    turnOnForTest(ADMIN.id)
    const { user } = renderApp('/login')
    await password(user)
    const code = await screen.findByLabelText('Code from your authenticator app')
    for (let attempt = 0; attempt < 5; attempt += 1) {
      await user.type(code, '000000')
      await user.click(screen.getByRole('button', { name: 'Continue' }))
      if (attempt < 4)
        await screen.findByText(`That code isn’t right. ${4 - attempt}`, { exact: false })
    }
    expect(await screen.findByRole('alert')).toHaveTextContent(
      'That code isn’t right, and it was the last try. Enter your password again',
    )
    expect(screen.getByLabelText('Password')).toHaveValue('')
  })
})

describe('when the server makes it compulsory', () => {
  it('shows only the set-up until it is on', async () => {
    server.use(
      http.get('*/api/v1/auth/mfa', () =>
        HttpResponse.json({
          enabled: false,
          enabled_at: null,
          setup_pending: false,
          recovery_codes_left: 0,
          required: true,
          enforced: true,
          verified_until: null,
        }),
      ),
    )
    renderApp('/overview', { as: ADMIN })
    expect(
      await screen.findByRole('heading', { name: 'Set up two-step sign-in' }),
    ).toBeInTheDocument()
    expect(screen.getByRole('button', { name: 'Set it up' })).toBeInTheDocument()
    expect(screen.queryByRole('link', { name: 'Payouts' })).not.toBeInTheDocument()
  })
})

describe('money and team changes', () => {
  it('ask for a fresh code, then go ahead', async () => {
    const { secret } = turnOnForTest(ADMIN.id)
    const owner = getDb().users.find((u) => u.roles.includes('passenger') && u.full_name)!
    const before = walletFor(owner.id).balance
    const { user } = renderApp(`/wallets/${owner.id}`, { as: ADMIN })
    // Signed in over 15 minutes ago.
    forgetStepUp(tokenStore.access!.split('.')[2]!)

    await user.type(await screen.findByLabelText('Amount (GH₵)'), '25')
    await user.type(screen.getByLabelText('Why (kept on the transaction)'), 'Bus broke down')
    await user.click(screen.getByRole('button', { name: 'Add money' }))
    const confirm = await screen.findByRole('alertdialog')
    await user.click(within(confirm).getByRole('button', { name: 'Add money' }))

    const prompt = await screen.findByRole('dialog', { name: 'Enter a code to carry on' })
    await user.type(
      within(prompt).getByLabelText('Code from your authenticator app'),
      await codeAt(secret, stepAt()),
    )
    await user.click(within(prompt).getByRole('button', { name: 'Carry on' }))

    expect(
      await screen.findByText(`Done. The balance is now ${formatMoney(before + 25)}.`),
    ).toBeInTheDocument()
    expect(walletFor(owner.id).balance).toBeCloseTo(before + 25, 2)
  })
})

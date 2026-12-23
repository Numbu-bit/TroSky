// Loaded up front: the screen these tests open is lazy.
import './HeldPayPage'

import { screen, within } from '@testing-library/react'

import { walletFor } from '@/api/demo/db/extras'
import { moneyChecks } from '@/api/demo/handlers/money-checks'
import { ADMIN, renderApp } from '@/test/render'

describe('Driver pay on hold', () => {
  it('is paid into the driver’s wallet', async () => {
    const { user } = renderApp('/held-pay', { as: ADMIN })
    const table = await screen.findByRole('table', { name: 'Driver pay on hold' })
    const rows = within(table).getAllByRole('row').slice(1)
    expect(rows).toHaveLength(4)
    const pay = moneyChecks().held[0]!
    const before = walletFor(pay.driver_user_id).balance
    await user.click(within(rows[0]!).getByRole('button', { name: 'Pay' }))
    const dialog = await screen.findByRole('alertdialog')
    await user.click(within(dialog).getByRole('button', { name: 'Pay the driver' }))
    expect(await screen.findByText(/is in the driver’s wallet/)).toBeInTheDocument()
    expect(pay.status).toBe('released')
    expect(walletFor(pay.driver_user_id).balance).toBeCloseTo(before + Number(pay.amount), 2)
  })

  it('is refused only with a reason, and nothing is paid', async () => {
    const { user } = renderApp('/held-pay', { as: ADMIN })
    const table = await screen.findByRole('table', { name: 'Driver pay on hold' })
    const pay = moneyChecks().held.find((candidate) => candidate.status === 'held')!
    const before = walletFor(pay.driver_user_id).balance
    await user.click(within(table).getAllByRole('button', { name: 'Refuse' })[0]!)
    const dialog = await screen.findByRole('alertdialog')
    expect(within(dialog).getByRole('button', { name: 'Refuse' })).toBeDisabled()
    await user.type(within(dialog).getByRole('textbox'), 'The trip never ran.')
    await user.click(within(dialog).getByRole('button', { name: 'Refuse' }))
    expect(await screen.findByText(/^Refused\./)).toBeInTheDocument()
    expect(pay.status).toBe('refused')
    expect(walletFor(pay.driver_user_id).balance).toBe(before)
  })
})

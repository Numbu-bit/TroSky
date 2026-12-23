// Loaded up front: the screen these tests open is lazy.
import './SecondApprovalsPage'

import { screen, within } from '@testing-library/react'
import { HttpResponse, http } from 'msw'

import { walletFor } from '@/api/demo/db/extras'
import { apiPath } from '@/api/demo/http'
import { moneyChecks } from '@/api/demo/handlers/money-checks'
import { ADMIN, renderApp, staffWith, SUPER_ADMIN } from '@/test/render'
import { server } from '@/test/server'

describe('Second approvals', () => {
  it('are carried out by a different admin', async () => {
    const approval = moneyChecks().approvals.find((one) => one.kind === 'wallet_adjustment')!
    const before = walletFor(approval.subject_user_id!).balance
    const { user } = renderApp('/second-approvals', { as: ADMIN })
    const row = (await screen.findByText('Add GH₵1,200.00 to a wallet')).closest('tr')!
    await user.click(within(row).getByRole('button', { name: 'Approve' }))
    const dialog = await screen.findByRole('alertdialog')
    // A large amount is typed again.
    await user.type(within(dialog).getByLabelText(/large amount/), '1200')
    await user.click(within(dialog).getByRole('button', { name: 'Approve' }))
    expect(await screen.findByText('Approved and done.')).toBeInTheDocument()
    expect(walletFor(approval.subject_user_id!).balance).toBeCloseTo(before + 1200, 2)
  })

  it('can’t be approved by the admin who asked', async () => {
    renderApp('/second-approvals?status=pending', { as: SUPER_ADMIN })
    const row = (await screen.findByText('Add GH₵1,200.00 to a wallet')).closest('tr')!
    expect(within(row).queryByRole('button', { name: 'Approve' })).not.toBeInTheDocument()
    expect(within(row).getByRole('button', { name: 'Withdraw' })).toBeInTheDocument()
  })

  it('show only what the admin may decide', async () => {
    renderApp('/second-approvals', { as: staffWith('wallet:adjust') })
    expect(await screen.findByText('Add GH₵1,200.00 to a wallet')).toBeInTheDocument()
    expect(screen.queryByText(/Platform fee/)).not.toBeInTheDocument()
  })

  it('a payout that needs one says it isn’t approved yet', async () => {
    server.use(
      http.post(apiPath('/admin/withdrawals/:id/approve'), () =>
        HttpResponse.json(moneyChecks().approvals[0], { status: 202 }),
      ),
    )
    const { user } = renderApp('/payouts', { as: ADMIN })
    const table = await screen.findByRole('table', { name: 'Payouts' })
    await user.click(within(table).getAllByRole('row')[1]!)
    const drawer = await screen.findByRole('dialog')
    await user.click(await within(drawer).findByRole('button', { name: 'Approve payout' }))
    const dialog = await screen.findByRole('alertdialog')
    await user.click(within(dialog).getByRole('button', { name: 'Approve payout' }))
    expect(await screen.findByText(/another admin has to approve it/)).toBeInTheDocument()
    expect(screen.queryByText(/^Approved\. Send/)).not.toBeInTheDocument()
  })
})

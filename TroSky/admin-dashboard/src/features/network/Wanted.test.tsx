// Loaded up front: the screens these tests open are lazy.
import './NetworkScreen'

import { screen, waitFor, within } from '@testing-library/react'

import { demandState } from '@/api/demo/db/demand'
import { renderApp, staffWith } from '@/test/render'

const planner = () => staffWith('routes:manage')

describe('The waiting list', () => {
  it('shows where another vehicle would fill, the most seats first', async () => {
    renderApp('/network/waiting', { as: planner() })
    const table = await screen.findByRole('table', { name: 'Waiting list' })
    const [first] = demandState().waiting
    await waitFor(() =>
      expect(within(table).getAllByRole('row')[1]).toHaveTextContent(
        `${first!.origin_stop_name} → ${first!.destination_stop_name}`,
      ),
    )
    expect(within(table).getAllByRole('row')[1]).toHaveTextContent(String(first!.seats))
  })

  it('says so when nobody waits', async () => {
    demandState().waiting = []
    renderApp('/network/waiting', { as: planner() })
    expect(await screen.findByText('Nobody is waiting')).toBeInTheDocument()
  })
})

describe('Route requests', () => {
  it('are decided for everyone who asked, after reading what they wrote', async () => {
    const { user } = renderApp('/network/requests', { as: planner() })
    await user.click(await screen.findByRole('button', { name: 'Ashaiman → Kasoa' }))
    const dialog = await screen.findByRole('dialog')
    expect(await within(dialog).findByText(/Before 6 in the morning/)).toBeInTheDocument()
    expect(within(dialog).getByRole('button', { name: 'Save' })).toBeDisabled()

    await user.click(within(dialog).getByRole('combobox', { name: 'Status' }))
    await user.click(await screen.findByRole('option', { name: 'Added' }))
    expect(within(dialog).getByText(/create the route and its trips first/)).toBeInTheDocument()
    await user.click(within(dialog).getByRole('button', { name: 'Save' }))

    expect(await screen.findByText('Marked as added. 34 people told.')).toBeInTheDocument()
    await waitFor(() =>
      expect(screen.queryByRole('button', { name: 'Ashaiman → Kasoa' })).not.toBeInTheDocument(),
    )
  })

  it('are filtered by status', async () => {
    const { user } = renderApp('/network/requests', { as: planner() })
    await screen.findByRole('button', { name: 'Dodowa → Circle' })
    await user.click(screen.getByRole('combobox', { name: 'Status' }))
    await user.click(await screen.findByRole('option', { name: 'Not now' }))
    expect(await screen.findByRole('button', { name: 'Ada Foah → Accra Mall' })).toBeInTheDocument()
  })
})

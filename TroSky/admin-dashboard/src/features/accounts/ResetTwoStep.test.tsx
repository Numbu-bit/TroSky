// Loaded up front: the screen is lazy.
import './AccountsScreen'

import { screen, within } from '@testing-library/react'

import { getDb } from '@/api/demo/db'
import { customerHasTwoStep } from '@/api/demo/twoStep'
import { ADMIN, renderApp, staffWith } from '@/test/render'

const withTwoStep = () =>
  getDb().users.find(
    (user) => user.full_name && user.roles.includes('passenger') && customerHasTwoStep(user.id),
  )!

describe('Resetting someone’s two-step sign-in', () => {
  it('is for a lost phone, after a check, and signs them out', async () => {
    const person = withTwoStep()
    const { user } = renderApp(`/accounts/${person.id}`, { as: ADMIN })
    const fact = (await screen.findByText('Two-step sign-in')).closest('div')!
    expect(fact).toHaveTextContent('On')

    await user.click(screen.getByRole('button', { name: 'Reset two-step sign-in' }))
    const dialog = await screen.findByRole('alertdialog')
    await user.click(within(dialog).getByRole('button', { name: 'Reset it' }))

    expect(
      await screen.findByText(
        `${person.full_name}’s two-step sign-in is reset. They’re signed out everywhere.`,
      ),
    ).toBeInTheDocument()
    expect(customerHasTwoStep(person.id)).toBe(false)
    expect(await screen.findByText('Off')).toBeInTheDocument()
  })

  it('isn’t offered without users:manage', async () => {
    const person = withTwoStep()
    renderApp(`/accounts/${person.id}`, { as: staffWith('users:suspend') })
    expect(await screen.findByText('Two-step sign-in')).toBeInTheDocument()
    expect(screen.queryByRole('button', { name: 'Reset two-step sign-in' })).not.toBeInTheDocument()
  })
})

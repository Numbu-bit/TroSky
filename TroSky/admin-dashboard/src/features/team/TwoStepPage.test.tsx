// Loaded up front: the screen is lazy.
import './TwoStepPage'

import { screen, waitFor, within } from '@testing-library/react'

import { codeAt, stepAt } from '@/api/demo/totp'
import { isOn, turnOnForTest, twoStepOf } from '@/api/demo/twoStep'
import { ADMIN, renderApp } from '@/test/render'

describe('Two-step sign-in', () => {
  it('is set up with a QR code, a first code and saved recovery codes', async () => {
    const { user } = renderApp('/me/two-step', { as: ADMIN })
    await user.click(await screen.findByRole('button', { name: 'Set it up' }))

    expect(
      await screen.findByRole('img', { name: 'QR code to add TroSky to your authenticator app' }),
    ).toBeInTheDocument()
    const secret = twoStepOf(ADMIN.id)!.secret
    // The key, to type in by hand, in groups of four.
    expect(screen.getByText(secret.match(/.{4}/g)!.join(' '))).toBeInTheDocument()

    await user.type(screen.getByLabelText('Code from the app'), '000000')
    await user.click(screen.getByRole('button', { name: 'Turn it on' }))
    expect(await screen.findByText(/That code is not right/)).toHaveAttribute('role', 'alert')
    expect(isOn(ADMIN.id)).toBe(false)

    await user.type(screen.getByLabelText('Code from the app'), await codeAt(secret, stepAt()))
    await user.click(screen.getByRole('button', { name: 'Turn it on' }))
    const codes = await screen.findByRole('list', { name: 'Recovery codes' })
    expect(within(codes).getAllByRole('listitem')).toHaveLength(10)
    expect(isOn(ADMIN.id)).toBe(true)

    const done = screen.getByRole('button', { name: 'Done' })
    expect(done).toBeDisabled()
    await user.click(screen.getByLabelText('I’ve saved them somewhere safe'))
    await user.click(done)
    expect(await screen.findByText(/^On since/)).toBeInTheDocument()
    expect(screen.getByText('10 of 10 recovery codes left.')).toBeInTheDocument()
  })

  it('makes new recovery codes, and is switched off, with a code', async () => {
    const { secret } = turnOnForTest(ADMIN.id)
    const { user } = renderApp('/me/two-step', { as: ADMIN })

    await user.click(await screen.findByRole('button', { name: 'New recovery codes' }))
    let prompt = await screen.findByRole('dialog', { name: 'Make new recovery codes?' })
    await user.type(within(prompt).getByLabelText('Code from your authenticator app'), '000000')
    await user.click(within(prompt).getByRole('button', { name: 'Make new codes' }))
    expect(await within(prompt).findByRole('alert')).toHaveTextContent('That code is not right')
    await user.type(
      within(prompt).getByLabelText('Code from your authenticator app'),
      await codeAt(secret, stepAt()),
    )
    await user.click(within(prompt).getByRole('button', { name: 'Make new codes' }))
    expect(await screen.findByRole('list', { name: 'Recovery codes' })).toBeInTheDocument()

    await user.click(screen.getByRole('button', { name: 'Switch it off' }))
    prompt = await screen.findByRole('dialog', { name: 'Switch off two-step sign-in?' })
    // The code just used works once: a recovery code instead.
    const spare = [...twoStepOf(ADMIN.id)!.recoveryCodes.keys()][0]!
    await user.type(within(prompt).getByLabelText('Code from your authenticator app'), spare)
    await user.click(within(prompt).getByRole('button', { name: 'Switch it off' }))
    await waitFor(() => expect(isOn(ADMIN.id)).toBe(false))
    expect(await screen.findByRole('button', { name: 'Set it up' })).toBeInTheDocument()
  })
})

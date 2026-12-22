// Loaded up front: the screens these tests open are lazy.
import './ApprovalsScreen'

import { screen, waitFor, within } from '@testing-library/react'

import { addDemoDriverApplication } from '@/api/demo/triggers'
import { ADMIN, renderApp, staffWith } from '@/test/render'
import { server } from '@/test/server'

type User = ReturnType<typeof renderApp>['user']

async function openFirst(user: User, queue: 'Drivers waiting' | 'Vehicles waiting') {
  const list = await screen.findByRole('list', { name: queue })
  const first = within(list).getAllByRole('link')[0]!
  const title = first.querySelector('.font-medium')!.textContent!
  await user.click(first)
  await screen.findByRole('heading', { level: 2, name: title })
  return { title, total: within(list).getAllByRole('link').length }
}

async function tickEveryCheck(user: User) {
  const checks = within(await screen.findByRole('group', { name: /Checks/ })).getAllByRole(
    'checkbox',
  )
  for (const check of checks) await user.click(check)
}

/** Accept every document of the open application, one after the other. */
async function acceptEveryDocument(user: User) {
  const list = await screen.findByRole('list', { name: 'Documents' })
  const names = within(list)
    .getAllByRole('button')
    .map((button) => button.querySelector('.font-medium')!.textContent!)
  for (const name of names) {
    const tile = () =>
      within(screen.getByRole('list', { name: 'Documents' })).getByRole('button', {
        name: (label) => label.startsWith(name),
      })
    await user.click(tile())
    const review = await screen.findByRole('region', { name: `Review ${name}` })
    // The panel of the document looked at before is gone, not left above.
    expect(screen.getAllByRole('region', { name: /^Review / })).toHaveLength(1)
    const expiry = within(review).queryByLabelText('Expires on')
    if (expiry) {
      await user.clear(expiry)
      await user.type(expiry, '2027-06-30')
    }
    await user.click(within(review).getByRole('button', { name: 'Accept' }))
    await waitFor(() => expect(tile()).toHaveTextContent('Accepted'))
  }
}

describe('Approvals', () => {
  it('queue applications oldest first, with how long each has waited', async () => {
    renderApp('/approvals', { as: ADMIN })
    const list = await screen.findByRole('list', { name: 'Drivers waiting' })
    const ages = within(list)
      .getAllByRole('link')
      .map((link) => link.lastElementChild!.textContent!)
    expect(ages.length).toBeGreaterThan(1)
    const hours = ages.map((age) => (age.endsWith(' d') ? parseInt(age) * 24 : parseInt(age) || 0))
    expect([...hours].sort((a, b) => b - a)).toEqual(hours)
    expect(screen.getByRole('link', { name: /Drivers/ })).toHaveAttribute('aria-current', 'page')
  })

  it('approve only once every document is accepted and every check ticked, then open the next one', async () => {
    const { user } = renderApp('/approvals', { as: ADMIN })
    const { title } = await openFirst(user, 'Drivers waiting')
    expect(await screen.findByRole('img', { name: /Driver’s licence for/ })).toBeInTheDocument()
    const approve = screen.getByRole('button', { name: 'Approve driver' })
    expect(approve).toBeDisabled()

    await tickEveryCheck(user)
    // Every check ticked isn't enough: the documents come first.
    expect(approve).toBeDisabled()
    expect(screen.getByRole('list', { name: 'Documents to accept first' })).toHaveTextContent(
      'Ghana Card: not accepted yet',
    )
    await acceptEveryDocument(user)
    expect(screen.queryByText('This driver can’t be approved yet')).not.toBeInTheDocument()

    let sent: { notes?: string } = {}
    server.events.on('request:start', ({ request }) => {
      if (!request.url.endsWith('/approve')) return
      void request
        .clone()
        .json()
        .then((body) => (sent = body as typeof sent))
    })
    await user.click(approve)
    const confirm = await screen.findByRole('alertdialog')
    expect(within(confirm).getByText(`Approve ${title}?`)).toBeInTheDocument()
    await user.click(within(confirm).getByRole('button', { name: 'Approve driver' }))

    expect(await screen.findByText(`${title} approved.`)).toBeInTheDocument()
    server.events.removeAllListeners()
    // What was checked goes on the record with the decision.
    expect(sent.notes).toContain('Checked before approving:')
    expect(sent.notes).toContain('- The licence is readable')
    await waitFor(() =>
      expect(screen.getByRole('heading', { level: 2 })).not.toHaveTextContent(title),
    )
    // The next one starts with no checks ticked.
    expect(await screen.findByRole('button', { name: 'Approve driver' })).toBeDisabled()
  })

  it('reject only with a reason the applicant sees', async () => {
    const { user } = renderApp('/approvals', { as: ADMIN })
    const { title } = await openFirst(user, 'Drivers waiting')
    await user.click(screen.getByRole('button', { name: 'Reject' }))
    const confirm = await screen.findByRole('alertdialog')
    const reject = within(confirm).getByRole('button', { name: 'Reject' })
    expect(reject).toBeDisabled()
    await user.type(within(confirm).getByLabelText(/Reason/), 'The licence has expired.')
    await user.click(reject)
    expect(await screen.findByText(`${title} rejected.`)).toBeInTheDocument()
  })

  it('ask for documents again instead of rejecting', async () => {
    const { user } = renderApp('/approvals', { as: ADMIN })
    const { title } = await openFirst(user, 'Drivers waiting')
    await user.click(screen.getByRole('button', { name: 'Ask for documents' }))
    const dialog = await screen.findByRole('dialog')
    const send = within(dialog).getByRole('button', { name: 'Send request' })
    expect(send).toBeDisabled()
    await user.click(within(dialog).getByLabelText('Driver’s licence'))
    await user.type(within(dialog).getByLabelText(/What’s wrong/), 'The photo is blurred.')
    await user.click(send)
    expect(await screen.findByText(`Asked ${title} for a document.`)).toBeInTheDocument()
  })

  it('show the documents zoomed and turned', async () => {
    const { user } = renderApp('/approvals', { as: ADMIN })
    await openFirst(user, 'Drivers waiting')
    const image = await screen.findByRole('img', { name: /Driver’s licence for/ })
    await user.click(screen.getByRole('button', { name: 'Zoom in' }))
    expect(screen.getByText('125%')).toBeInTheDocument()
    expect(image).toHaveStyle({ width: '125%' })
    await user.click(screen.getByRole('button', { name: 'Rotate a quarter turn' }))
    expect(image).toHaveStyle({ transform: 'rotate(90deg)' })
    await user.click(screen.getByRole('button', { name: /^Profile photo/ }))
    expect(await screen.findByRole('img', { name: /Profile photo for/ })).toBeInTheDocument()
    expect(screen.getByRole('button', { name: /^Profile photo/ })).toHaveAttribute(
      'aria-pressed',
      'true',
    )
  })

  it('cover vehicles too', async () => {
    const { user } = renderApp('/approvals?queue=vehicles', { as: ADMIN })
    await openFirst(user, 'Vehicles waiting')
    expect(await screen.findByRole('img', { name: /Vehicle registration for/ })).toBeInTheDocument()
    expect(screen.getByRole('button', { name: 'Approve vehicle' })).toBeDisabled()
    await tickEveryCheck(user)
    expect(screen.getByRole('button', { name: 'Approve vehicle' })).toBeDisabled()
    await acceptEveryDocument(user)
    expect(screen.getByRole('button', { name: 'Approve vehicle' })).toBeEnabled()
  })

  it('put a new application at the back of the queue', async () => {
    const driver = addDemoDriverApplication()
    renderApp('/approvals', { as: ADMIN })
    const list = await screen.findByRole('list', { name: 'Drivers waiting' })
    const last = within(list).getAllByRole('link').at(-1)!
    expect(last).toHaveTextContent(`Licence ${driver.license_number}`)
    expect(last).toHaveTextContent('under 1 h')
  })

  it('tell the front of a card from its back', async () => {
    addDemoDriverApplication()
    const { user } = renderApp('/approvals', { as: ADMIN })
    const list = await screen.findByRole('list', { name: 'Drivers waiting' })
    await user.click(within(list).getAllByRole('link').at(-1)!)
    await user.click(await screen.findByRole('button', { name: /^Ghana Card \(back\)/ }))
    const review = await screen.findByRole('region', { name: 'Review Ghana Card (back)' })
    await user.click(within(review).getByRole('button', { name: 'Accept' }))
    expect(await screen.findByText('Ghana Card (back) accepted.')).toBeInTheDocument()
    expect(screen.getByRole('button', { name: /^Ghana Card \(back\)/ })).toHaveTextContent(
      'Accepted',
    )
    expect(screen.getByRole('button', { name: /^Ghana Card \(front\)/ })).toHaveTextContent(
      'To check',
    )
  })

  it('show only the queues an admin may work', async () => {
    renderApp('/approvals', { as: staffWith('vehicles:approve') })
    expect(await screen.findByRole('list', { name: 'Vehicles waiting' })).toBeInTheDocument()
    expect(screen.queryByRole('link', { name: /^Drivers/ })).not.toBeInTheDocument()
  })
})

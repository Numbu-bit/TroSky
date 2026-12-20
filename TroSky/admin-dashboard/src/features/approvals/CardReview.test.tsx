// Loaded up front: the screens these tests open are lazy.
import './ApprovalsScreen'

import { act, fireEvent, screen, waitFor, within } from '@testing-library/react'

import { DEMO_ACCOUNTS } from '@/api/demo/accounts'
import { getDb, index, touch } from '@/api/demo/db'
import { cards } from '@/api/demo/db/identity'
import { platformState } from '@/api/demo/db/platform'
import { addDemoGhanaCard } from '@/api/demo/triggers'
import { ADMIN, renderApp, STAFF, staffWith } from '@/test/render'

const QUEUE = '/approvals?queue=cards'
type User = ReturnType<typeof renderApp>['user']

const waiting = () => cards().filter((card) => card.status === 'pending')
const nameOf = (userId: string) => index().users.get(userId)!.full_name
const used = () =>
  waiting().find((card) =>
    cards().some((other) => other.status === 'approved' && other.card_number === card.card_number),
  )!
const looks = (id: string) =>
  platformState().audit.filter(
    (entry) => entry.action === 'view_ghana_card_verification' && entry.entity_id === id,
  ).length

async function openCard(user: User, name: string) {
  const list = await screen.findByRole('list', { name: 'Ghana Cards waiting' })
  await user.click(within(list).getByRole('link', { name: new RegExp(name) }))
  return screen.findByRole('article', { name: `Ghana Card: ${name}` })
}

async function tickEveryCheck(user: User) {
  const group = await screen.findByRole('group', { name: /Checks/ })
  for (const check of within(group).getAllByRole('checkbox')) await user.click(check)
}

describe('The Ghana Card queue', () => {
  it('lists who is waiting, oldest first, with the number masked', async () => {
    renderApp(QUEUE, { as: ADMIN })
    const list = await screen.findByRole('list', { name: 'Ghana Cards waiting' })
    const names = within(list)
      .getAllByRole('link')
      .map((link) => link.querySelector('.font-medium')!.textContent)
    const expected = [...waiting()]
      .sort((a, b) => a.created_at.localeCompare(b.created_at))
      .map((card) => nameOf(card.user_id))
    expect(names).toEqual(expected)
    expect(within(list).getAllByText(/^GHA-•••••\d{4}-\d$/)).toHaveLength(expected.length)
  })

  it('verifies only once every check is ticked, then opens the next one', async () => {
    const { user } = renderApp(QUEUE, { as: ADMIN })
    const card = waiting()[0]!
    const name = nameOf(card.user_id)
    const review = await openCard(user, name)
    expect(within(review).getByRole('img', { name: `Ghana Card sent by ${name}` })).toBeVisible()
    expect(within(review).getByRole('img', { name: `Selfie sent by ${name}` })).toBeVisible()
    expect(within(review).getByText(card.card_number)).toBeInTheDocument()

    const verify = within(review).getByRole('button', { name: 'Verify' })
    expect(verify).toBeDisabled()
    await tickEveryCheck(user)
    await user.click(verify)
    const confirm = await screen.findByRole('alertdialog')
    await user.click(within(confirm).getByRole('button', { name: 'Verify' }))

    expect(await screen.findByText(`${name} is verified.`)).toBeInTheDocument()
    expect(card.status).toBe('approved')
    await waitFor(() =>
      expect(screen.getByRole('heading', { level: 2 })).not.toHaveTextContent(name),
    )
    expect(await screen.findByRole('button', { name: 'Verify' })).toBeDisabled()
  })

  it('rejects only with a reason, and says the photos go', async () => {
    const { user } = renderApp(QUEUE, { as: ADMIN })
    const card = waiting()[0]!
    const name = nameOf(card.user_id)
    const review = await openCard(user, name)
    await user.click(within(review).getByRole('button', { name: 'Reject' }))
    const confirm = await screen.findByRole('alertdialog')
    expect(confirm).toHaveTextContent('Both photos are deleted now')
    const reject = within(confirm).getByRole('button', { name: 'Reject' })
    expect(reject).toBeDisabled()
    await user.type(within(confirm).getByLabelText(/Reason/), 'The card is too blurred to read.')
    await user.click(reject)
    expect(await screen.findByText(`${name}’s card was rejected.`)).toBeInTheDocument()
    expect(card).toMatchObject({
      status: 'rejected',
      rejection_reason: 'The card is too blurred to read.',
      has_photos: false,
    })
  })

  it('never verifies a card that already verifies someone else', async () => {
    const { user } = renderApp(QUEUE, { as: ADMIN })
    const review = await openCard(user, nameOf(used().user_id))
    expect(within(review).getByRole('alert')).toHaveTextContent(
      'This card already verifies another account.',
    )
    await tickEveryCheck(user)
    expect(within(review).getByRole('button', { name: 'Verify' })).toBeDisabled()
    expect(within(review).getByRole('button', { name: 'Reject' })).toBeEnabled()
  })

  it('leaves an admin’s own card to someone else', async () => {
    const card = waiting()[0]!
    const admin = staffWith('identity:verify')
    const person = getDb().users.find((user) => user.id === card.user_id)!
    // The same account on both sides: an admin who also rides.
    getDb().users.push({ ...person, id: admin.id })
    card.user_id = admin.id
    touch()
    renderApp(`${QUEUE}&id=${card.id}`, { as: admin })
    expect(await screen.findByText(/This is your own card/)).toBeInTheDocument()
    expect(screen.queryByRole('button', { name: 'Verify' })).not.toBeInTheDocument()
    expect(screen.queryByRole('button', { name: 'Reject' })).not.toBeInTheDocument()
  })

  it('opens no card until one is chosen, on a wide screen either', async () => {
    const narrow = window.matchMedia.bind(window)
    vi.spyOn(window, 'matchMedia').mockImplementation((query) => ({
      ...narrow(query),
      matches: query.includes('min-width'),
    }))
    renderApp(QUEUE, { as: ADMIN })
    expect(await screen.findByText('Choose a card')).toBeInTheDocument()
    expect(screen.queryByRole('article')).not.toBeInTheDocument()
    expect(waiting().map((card) => looks(card.id))).toEqual(waiting().map(() => 0))
  })

  it('opens each card once: the page re-checking itself is not another look', async () => {
    const card = waiting()[0]!
    const { queryClient } = renderApp(`${QUEUE}&id=${card.id}`, { as: ADMIN })
    await screen.findByRole('article', { name: `Ghana Card: ${nameOf(card.user_id)}` })
    expect(looks(card.id)).toBe(1)
    // What LiveProvider does every minute.
    await act(() => queryClient.invalidateQueries())
    expect(looks(card.id)).toBe(1)
  })

  it('gets a new link for a photo that didn’t load', async () => {
    const card = waiting()[0]!
    const name = nameOf(card.user_id)
    const { user } = renderApp(`${QUEUE}&id=${card.id}`, { as: ADMIN })
    const photo = await screen.findByRole('img', { name: `Selfie sent by ${name}` })
    fireEvent.error(photo)
    await user.click(await screen.findByRole('button', { name: 'Get a new link' }))
    expect(await screen.findByRole('img', { name: `Selfie sent by ${name}` })).toBeVisible()
    expect(looks(card.id)).toBe(2)
  })

  it('turns and enlarges a photo', async () => {
    const card = waiting()[0]!
    const { user } = renderApp(`${QUEUE}&id=${card.id}`, { as: ADMIN })
    const photo = await screen.findByRole('img', { name: /^Ghana Card sent by/ })
    await user.click(screen.getByRole('button', { name: 'Rotate a quarter turn: Card' }))
    expect(photo).toHaveStyle({ transform: 'rotate(90deg)' })
    await user.click(screen.getByRole('button', { name: 'Enlarge: Card' }))
    expect(photo).toHaveStyle({ width: '200%' })
  })

  it('shows a decided card without its photos or the buttons', async () => {
    const card = cards().find((candidate) => candidate.status === 'rejected')!
    renderApp(`${QUEUE}&id=${card.id}`, { as: ADMIN })
    expect(await screen.findByText('The photos have been deleted')).toBeInTheDocument()
    expect(screen.getByText(card.rejection_reason!)).toBeInTheDocument()
    expect(screen.queryByRole('button', { name: 'Reject' })).not.toBeInTheDocument()
  })

  it('puts a card just sent at the back of the queue', async () => {
    const card = addDemoGhanaCard()
    renderApp(QUEUE, { as: ADMIN })
    const list = await screen.findByRole('list', { name: 'Ghana Cards waiting' })
    const last = within(list).getAllByRole('link').at(-1)!
    expect(last).toHaveTextContent(nameOf(card.user_id))
    expect(last).toHaveTextContent('under 1 h')
  })

  it('is only for admins who may see the photos', async () => {
    renderApp('/approvals', { as: staffWith('drivers:approve') })
    expect(await screen.findByRole('list', { name: 'Drivers waiting' })).toBeInTheDocument()
    expect(screen.queryByRole('link', { name: /^Ghana Cards/ })).not.toBeInTheDocument()
    expect(STAFF.permissions).not.toContain('identity:verify')
    expect(DEMO_ACCOUNTS[0]!.permissions).toContain('identity:verify')
  })

  it('is the whole screen for an admin who only checks cards', async () => {
    renderApp('/approvals', { as: staffWith('identity:verify') })
    expect(await screen.findByRole('list', { name: 'Ghana Cards waiting' })).toBeInTheDocument()
    expect(screen.queryByRole('link', { name: /^Drivers/ })).not.toBeInTheDocument()
    // No link to an account they may not open.
    expect(screen.queryByRole('link', { name: 'Open the account' })).not.toBeInTheDocument()
  })
})

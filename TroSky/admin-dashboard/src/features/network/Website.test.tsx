// Loaded up front: the screens these tests open are lazy.
import './NetworkScreen'
import '@/components/map/RouteMap'

import { screen, waitFor, within } from '@testing-library/react'

import { getDb, touch } from '@/api/demo/db'
import { routeSite, websiteState } from '@/api/demo/db/website'
import { ADMIN, renderApp } from '@/test/render'

/** An active route the website doesn't list yet, its city chosen or not. */
function unpublishedRoute({ withCity }: { withCity: boolean }) {
  const route = getDb().routes.find(
    (candidate) => candidate.is_active && !routeSite(candidate).published,
  )
  if (!route) throw new Error('No unpublished route in the demo data')
  const accra = websiteState().cities.find((city) => city.name === 'Accra')!
  routeSite(route).city_id = withCity ? accra.id : null
  touch()
  return route
}

describe('Cities on the website', () => {
  it('are listed with their routes, added hidden, then published', async () => {
    const { user } = renderApp('/network/website', { as: ADMIN })
    const table = await screen.findByRole('table', { name: 'Cities on the website' })
    expect(await within(table).findByText('Accra')).toBeInTheDocument()
    expect(within(table).getByText('Kumasi').closest('tr')).toHaveTextContent('Hidden')

    await user.click(screen.getByRole('button', { name: 'Add city' }))
    const dialog = await screen.findByRole('dialog')
    await user.type(within(dialog).getByLabelText('Name'), 'Tamale')
    await user.type(within(dialog).getByLabelText('Region'), 'Northern')
    await user.click(within(dialog).getByRole('button', { name: 'Add city' }))
    expect(await screen.findByText(/Tamale added/)).toBeInTheDocument()
    const row = (await within(table).findByText('Tamale')).closest('tr')!
    expect(row).toHaveTextContent('/where-we-run/tamale')
    expect(row).toHaveTextContent('Hidden')

    await user.click(within(row).getByRole('button', { name: 'Publish' }))
    const confirm = await screen.findByRole('alertdialog')
    await user.click(within(confirm).getByRole('button', { name: 'Publish city' }))
    expect(await screen.findByText('Tamale is on the website.')).toBeInTheDocument()
    await waitFor(() =>
      expect(within(table).getByText('Tamale').closest('tr')).toHaveTextContent('Published'),
    )
  })

  it('refuse a name another city has', async () => {
    const { user } = renderApp('/network/website', { as: ADMIN })
    await user.click(await screen.findByRole('button', { name: 'Add city' }))
    const dialog = await screen.findByRole('dialog')
    await user.type(within(dialog).getByLabelText('Name'), 'accra')
    await user.type(within(dialog).getByLabelText('Region'), 'Greater Accra')
    await user.click(within(dialog).getByRole('button', { name: 'Add city' }))
    expect(
      await within(dialog).findByText('There is already a city with this name.'),
    ).toBeInTheDocument()
  })
})

describe('A route on the website', () => {
  it('is published under its city', async () => {
    const route = unpublishedRoute({ withCity: true })
    const { user } = renderApp(`/network/routes/${route.id}`, { as: ADMIN })
    const section = await screen.findByRole('region', { name: 'Website' })
    expect(
      await within(section).findByText('Not on the website: it isn’t published'),
    ).toBeInTheDocument()
    expect(section).toHaveTextContent(`/routes/${routeSite(route).slug}`)

    await user.click(within(section).getByRole('switch', { name: 'Published' }))
    await user.click(within(section).getByRole('button', { name: 'Save' }))
    expect(await screen.findByText(/reaches the website/)).toBeInTheDocument()
    expect(await within(section).findByText('On the website')).toBeInTheDocument()
    expect(routeSite(route).published).toBe(true)
  })

  it('needs a city before it can be published', async () => {
    const route = unpublishedRoute({ withCity: false })
    const { user } = renderApp(`/network/routes/${route.id}`, { as: ADMIN })
    const section = await screen.findByRole('region', { name: 'Website' })
    await user.click(await within(section).findByRole('switch', { name: 'Published' }))
    await user.click(within(section).getByRole('button', { name: 'Save' }))
    expect(
      await within(section).findByText('Choose the city to list it under first.'),
    ).toBeInTheDocument()
    expect(routeSite(route).published).toBe(false)
  })
})

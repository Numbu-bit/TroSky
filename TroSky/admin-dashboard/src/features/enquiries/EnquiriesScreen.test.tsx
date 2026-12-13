// Loaded up front: the screens these tests open are lazy.
import './EnquiriesScreen'

import { screen, waitFor, within } from '@testing-library/react'

import { websiteState } from '@/api/demo/db/website'
import { formatPhone } from '@/lib/format'
import { ADMIN, renderApp, staffWith } from '@/test/render'

import { VEHICLE_ACCESS } from './labels'

/** A new enquiry with a phone number. */
function newEnquiry() {
  const enquiry = websiteState().enquiries.find(
    (candidate) => candidate.status === 'new' && candidate.phone_number,
  )
  if (!enquiry) throw new Error('No new enquiry in the demo data')
  return enquiry
}

describe('Enquiries', () => {
  it('list the new ones first, filtered by status and kind', async () => {
    const { user, router } = renderApp('/enquiries', { as: staffWith('complaints:manage') })
    const table = await screen.findByRole('table', { name: 'Enquiries' })
    await waitFor(() => expect(within(table).getAllByRole('row').length).toBeGreaterThan(1))
    for (const row of within(table).getAllByRole('row').slice(1)) {
      expect(row).toHaveTextContent('New')
    }

    await user.click(screen.getByRole('combobox', { name: 'Status' }))
    await user.click(await screen.findByRole('option', { name: 'Closed' }))
    await user.click(screen.getByRole('combobox', { name: 'Kind' }))
    await user.click(await screen.findByRole('option', { name: 'Question' }))
    await waitFor(() => expect(router.state.location.search).toContain('kind=general'))
    await waitFor(() => {
      const rows = within(screen.getByRole('table', { name: 'Enquiries' })).getAllByRole('row')
      expect(rows.length).toBeGreaterThan(1)
      for (const row of rows.slice(1)) {
        expect(row).toHaveTextContent('Closed')
        expect(row).toHaveTextContent('Question')
      }
    })
  })

  it('open with how to reply, and are closed with a note', async () => {
    const enquiry = newEnquiry()
    const { user } = renderApp(`/enquiries/${enquiry.id}`, { as: ADMIN })
    expect(await screen.findByRole('heading', { name: enquiry.full_name })).toBeInTheDocument()
    expect(screen.getByRole('link', { name: formatPhone(enquiry.phone_number) })).toHaveAttribute(
      'href',
      `tel:${enquiry.phone_number}`,
    )

    await user.click(screen.getByRole('combobox', { name: 'Status' }))
    await user.click(await screen.findByRole('option', { name: 'Closed' }))
    await user.type(screen.getByLabelText('Notes'), 'Called back; answered.')
    await user.click(screen.getByRole('button', { name: 'Save' }))

    expect(await screen.findByText('Enquiry closed.')).toBeInTheDocument()
    const saved = websiteState().enquiries.find((candidate) => candidate.id === enquiry.id)!
    expect(saved.status).toBe('closed')
    expect(saved.internal_notes).toBe('Called back; answered.')
    expect(saved.handled_by).toBe(ADMIN.id)
  })

  it('from people who want to drive show where they drive and whether they have a vehicle', async () => {
    const enquiry = websiteState().enquiries.find((candidate) => candidate.kind === 'driver')
    if (!enquiry?.area || !enquiry.vehicle_access) {
      throw new Error('No driver enquiry in the demo data')
    }
    const { user } = renderApp('/enquiries?status=any&kind=driver', { as: ADMIN })
    const table = await screen.findByRole('table', { name: 'Enquiries' })
    await waitFor(() => expect(within(table).getAllByRole('row').length).toBeGreaterThan(1))
    for (const row of within(table).getAllByRole('row').slice(1)) {
      expect(row).toHaveTextContent('Driver')
      expect(row).toHaveTextContent('Drives in')
    }

    await user.click(within(table).getByRole('link', { name: new RegExp(enquiry.full_name) }))
    expect(await screen.findByRole('heading', { name: enquiry.full_name })).toBeInTheDocument()
    expect(screen.getByText('Where they drive')).toBeInTheDocument()
    expect(screen.getByText(enquiry.area)).toBeInTheDocument()
    expect(screen.getByText('Has a vehicle')).toBeInTheDocument()
    expect(screen.getByText(VEHICLE_ACCESS[enquiry.vehicle_access])).toBeInTheDocument()
    expect(screen.getByText('What they drive')).toBeInTheDocument()
  })

  it('aren’t in the menu without complaints:manage', async () => {
    renderApp('/overview', { as: staffWith('routes:manage') })
    expect(await screen.findByRole('link', { name: 'Network' })).toBeInTheDocument()
    expect(screen.queryByRole('link', { name: 'Enquiries' })).not.toBeInTheDocument()
  })
})

import type { Schemas } from '@/api/types'

import { approvalNote, paperProblems } from './documents'

const NOW = Date.parse('2026-10-11T15:20:00Z')
let serial = 0

function paper(
  document_type: Schemas['DocumentType'],
  more: Partial<Schemas['DocumentSummary']> = {},
): Schemas['DocumentSummary'] {
  serial += 1
  return {
    id: String(serial),
    document_type,
    side: null,
    status: 'approved',
    expiry_date: null,
    original_filename: 'paper.jpg',
    rejection_reason: null,
    uploaded_at: new Date(NOW + serial).toISOString(),
    ...more,
  }
}

const photo = paper('profile_photo')
const card = paper('ghana_card')
const why = (...args: Parameters<typeof paperProblems>) =>
  paperProblems(...args).map((p) => [p.type, p.side, p.why])

describe('paperProblems', () => {
  it('has none once every required document is accepted and in date', () => {
    const licence = paper('driver_license', { expiry_date: '2026-10-11' })
    // Good through the day it expires; the police report is optional.
    expect(paperProblems('drivers', [licence, photo, card], {}, NOW)).toEqual([])
  })

  it('says why each document doesn’t count', () => {
    expect(
      why(
        'drivers',
        [
          paper('driver_license', { expiry_date: '2026-10-10' }),
          paper('ghana_card', { status: 'rejected' }),
        ],
        {},
        NOW,
      ),
    ).toEqual([
      ['driver_license', null, 'expired'],
      ['profile_photo', null, 'not uploaded'],
      ['ghana_card', null, 'sent back, not uploaded again'],
    ])
  })

  it('holds a licence without its own date to the one on the application', () => {
    const documents = [paper('driver_license'), photo, card]
    expect(why('drivers', documents, { driver_license: '2026-01-01' }, NOW)).toEqual([
      ['driver_license', null, 'expired'],
    ])
    expect(why('drivers', documents, { driver_license: '2027-01-01' }, NOW)).toEqual([])
  })

  it('needs both sides of a card sent in two', () => {
    const front = paper('ghana_card', { side: 'front' })
    const back = paper('ghana_card', { side: 'back', status: 'pending' })
    const licence = paper('driver_license')
    expect(why('drivers', [licence, photo, front, back], {}, NOW)).toEqual([
      ['ghana_card', 'back', 'not accepted yet'],
    ])
  })

  it('holds vehicles to their three papers', () => {
    expect(why('vehicles', [], {}, NOW).map(([type]) => type)).toEqual([
      'vehicle_registration',
      'vehicle_insurance',
      'roadworthiness_certificate',
    ])
  })
})

describe('approvalNote', () => {
  it('fits the backend’s 1000 characters with the longest note', () => {
    for (const kind of ['drivers', 'vehicles'] as const) {
      expect(approvalNote(kind, 'x'.repeat(500)).length).toBeLessThanOrEqual(1000)
      expect(approvalNote(kind, '')).toMatch(/^Checked before approving/)
    }
  })
})

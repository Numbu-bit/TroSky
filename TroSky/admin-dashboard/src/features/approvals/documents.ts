import type { Schemas } from '@/api/types'
import type { Tone } from '@/components/status/StatusBadge'

import type { DocumentType, QueueKind } from './api'

type Document = Schemas['DocumentSummary']

export const DOCUMENT_LABELS: Record<DocumentType, string> = {
  driver_license: 'Driver’s licence',
  profile_photo: 'Profile photo',
  ghana_card: 'Ghana Card',
  police_report: 'Police report',
  vehicle_registration: 'Vehicle registration',
  vehicle_insurance: 'Insurance certificate',
  roadworthiness_certificate: 'Roadworthiness certificate',
  other: 'Other document',
}

export const DOCUMENT_STATUS: Record<Schemas['DocumentStatus'], { tone: Tone; label: string }> = {
  pending: { tone: 'warning', label: 'To check' },
  under_review: { tone: 'info', label: 'Being checked' },
  approved: { tone: 'success', label: 'Accepted' },
  rejected: { tone: 'danger', label: 'Asked again' },
  expired: { tone: 'danger', label: 'Expired' },
}

/** The documents each kind of application should have (FR-004). */
export const EXPECTED: Record<QueueKind, { type: DocumentType; required: boolean }[]> = {
  drivers: [
    { type: 'driver_license', required: true },
    { type: 'profile_photo', required: true },
    { type: 'ghana_card', required: true },
    { type: 'police_report', required: false },
  ],
  vehicles: [
    { type: 'vehicle_registration', required: true },
    { type: 'vehicle_insurance', required: true },
    { type: 'roadworthiness_certificate', required: true },
  ],
}

/** What the reviewer confirms before approving: kept in the decision's note. */
export const CHECKLISTS: Record<QueueKind, { id: string; label: string }[]> = {
  drivers: [
    {
      id: 'licence-readable',
      label: 'The licence is readable and its name matches the applicant.',
    },
    {
      id: 'licence-valid',
      label: 'The licence is in date and its class allows commercial passenger driving.',
    },
    { id: 'photo', label: 'The profile photo clearly shows the person on the licence.' },
    {
      id: 'identity',
      label: 'The Ghana Card is in date and matches the name and the photo on the licence.',
    },
    { id: 'experience', label: 'The years of experience fit the licence.' },
  ],
  vehicles: [
    { id: 'registration', label: 'The registration matches the plate, make and model.' },
    { id: 'insurance', label: 'The insurance covers commercial passengers and is in date.' },
    { id: 'roadworthy', label: 'The roadworthiness certificate is in date.' },
    { id: 'capacity', label: 'The seat count fits the vehicle type.' },
  ],
}

const TWO_SIDED = new Set<DocumentType>(['driver_license', 'ghana_card'])

export interface PaperProblem {
  type: DocumentType
  side: Document['side']
  /** "not uploaded", "not accepted yet": said after the document's name. */
  why: string
}

function whyNot(uploads: Document[]): string {
  if (uploads.length === 0) return 'not uploaded'
  const latest = uploads.reduce((a, b) => (b.uploaded_at > a.uploaded_at ? b : a))
  if (latest.status === 'rejected') return 'sent back, not uploaded again'
  if (latest.status === 'approved' || latest.status === 'expired') return 'expired'
  return 'not accepted yet'
}

/**
 * What still stands between an application and approval: every required
 * document accepted and in date. For drivers it is the rule the backend
 * applies (driver_papers.py): a licence or card sent in two sides needs both.
 * For vehicles the backend applies none, so this screen is the only check.
 *
 * ``fallbackExpiry`` is the date on the application, for a document accepted
 * without one of its own.
 */
export function paperProblems(
  kind: QueueKind,
  documents: Document[],
  fallbackExpiry: Partial<Record<DocumentType, string | null>>,
  now: number,
): PaperProblem[] {
  const today = new Date(now).toISOString().slice(0, 10)
  const good = (document: Document) => {
    const expiry = document.expiry_date ?? fallbackExpiry[document.document_type] ?? null
    return document.status === 'approved' && (expiry === null || expiry >= today)
  }
  return EXPECTED[kind]
    .filter((expected) => expected.required)
    .flatMap(({ type }): PaperProblem[] => {
      const uploads = documents.filter((document) => document.document_type === type)
      const twoSided = TWO_SIDED.has(type)
      if (uploads.some((document) => good(document) && (!twoSided || !document.side))) return []
      if (!twoSided || !uploads.some((document) => document.side)) {
        return [{ type, side: null, why: whyNot(uploads) }]
      }
      return (['front', 'back'] as const)
        .map((side) => ({ side, uploads: uploads.filter((document) => document.side === side) }))
        .filter((half) => !half.uploads.some(good))
        .map((half) => ({ type, side: half.side, why: whyNot(half.uploads) }))
    })
}

/** The note kept with an approval: the reviewer's own words, then what they checked. */
export function approvalNote(kind: QueueKind, note: string): string {
  const checks = CHECKLISTS[kind].map((check) => `- ${check.label}`).join('\n')
  return [note, `Checked before approving:\n${checks}`].filter(Boolean).join('\n\n')
}

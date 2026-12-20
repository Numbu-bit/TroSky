import type { Schemas } from '@/api/types'

import { teamMembers } from '../accounts'
import { index, touch } from '../db'
import { cards, type CardRec } from '../db/identity'
import { recordAudit } from '../db/platform'
import { conflict, endpoint, errorResponse, notFound, paginate } from '../http'
import { documentImage } from './fleet'

const LINK_MS = 5 * 60_000
const PATH = '/admin/ghana-card-verifications'

const masked = (number: string) => `GHA-•••••${number.slice(9)}`

function row(card: CardRec): Schemas['GhanaCardRequestResponse'] {
  const user = index().users.get(card.user_id)!
  return {
    id: card.id,
    user_id: card.user_id,
    full_name: user.full_name,
    phone_number: user.phone_number,
    card_number: masked(card.card_number),
    status: card.status,
    submitted_at: card.created_at,
    reviewed_at: card.reviewed_at,
    reviewed_by: card.reviewed_by,
    reviewer_name:
      teamMembers().find((member) => member.id === card.reviewed_by)?.full_name ?? null,
    rejection_reason: card.rejection_reason,
  }
}

/** A stand-in selfie: plainly a drawing, never a real person. */
function selfieImage(owner: string): string {
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="600" height="800" viewBox="0 0 600 800">
<rect width="600" height="800" fill="#cfd5dc"/>
<circle cx="300" cy="320" r="130" fill="#9aa3ad"/><rect x="110" y="480" width="380" height="320" rx="150" fill="#9aa3ad"/>
<text x="300" y="60" font-family="Arial" font-size="30" fill="#333333" text-anchor="middle">${owner}</text>
<text x="300" y="640" font-family="Arial" font-size="44" font-weight="700" fill="#d32f2f" opacity="0.45" text-anchor="middle" transform="rotate(-12 300 640)">DEMO SELFIE</text>
</svg>`
  return `data:image/svg+xml;charset=utf-8,${encodeURIComponent(svg)}`
}

const usedElsewhere = (card: CardRec) =>
  cards().some(
    (other) =>
      other.status === 'approved' &&
      other.card_number === card.card_number &&
      other.user_id !== card.user_id,
  )

/** The optional Ghana Card check, as the admin queue sees it. */
export const identityHandlers = [
  endpoint.get(PATH, ['identity:verify'], ({ url }) => {
    const statuses = (url.searchParams.get('status') ?? '').split(',').filter(Boolean)
    const rows = cards()
      .filter((card) => !statuses.length || statuses.includes(card.status))
      .sort((a, b) => a.created_at.localeCompare(b.created_at))
    if (url.searchParams.get('sort') === '-submitted_at') rows.reverse()
    return paginate(rows.map(row), url)
  }),

  endpoint.get(`${PATH}/:requestId`, ['identity:verify'], ({ params, admin }) => {
    const card = cards().find((candidate) => candidate.id === params.requestId)
    if (!card) return notFound('Verification request not found.')
    const user = index().users.get(card.user_id)!
    recordAudit({
      actor_user_id: admin.id,
      action: 'view_ghana_card_verification',
      method: 'GET',
      path: `/api/v1${PATH}/{request_id}`,
      entity_type: 'ghana_card_verifications',
      entity_id: card.id,
      before: null,
      after: null,
      reason: null,
    })
    touch()
    return {
      ...row(card),
      card_number: card.card_number,
      account_created_at: user.created_at,
      tries: cards().filter((other) => other.user_id === card.user_id).length,
      verifies_another_account: usedElsewhere(card),
      photos: card.has_photos
        ? {
            card_front_url: documentImage('Ghana Card', user.full_name, card.card_number),
            selfie_url: selfieImage(user.full_name),
            expires_at: new Date(Date.now() + LINK_MS).toISOString(),
          }
        : null,
    } satisfies Schemas['GhanaCardRequestDetailResponse']
  }),

  endpoint.post(`${PATH}/:requestId/review`, ['identity:verify'], ({ params, body, admin }) => {
    const card = cards().find((candidate) => candidate.id === params.requestId)
    if (!card) return notFound('Verification request not found.')
    if (card.user_id === admin.id) {
      return errorResponse(403, 'OWN_GHANA_CARD', 'You cannot review your own card.')
    }
    if (card.status !== 'pending') {
      return conflict('GHANA_CARD_ALREADY_REVIEWED', 'This card has already been reviewed.', {
        status: card.status,
      })
    }
    const review = body as Schemas['GhanaCardReviewRequest']
    if (review.decision === 'approved') {
      if (usedElsewhere(card)) {
        return conflict(
          'GHANA_CARD_IN_USE',
          'This card already verifies another account, so it can’t be approved here.',
        )
      }
      card.status = 'approved'
    } else {
      if (!review.reason) {
        return errorResponse(422, 'VALIDATION_ERROR', 'Give a reason for rejecting this card.', {
          param: 'reason',
        })
      }
      card.status = 'rejected'
      card.rejection_reason = review.reason
      card.has_photos = false
    }
    card.reviewed_by = admin.id
    card.reviewed_at = new Date().toISOString()
    touch()
    return row(card)
  }),
]

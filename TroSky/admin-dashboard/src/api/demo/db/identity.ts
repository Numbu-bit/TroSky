import type { Schemas } from '@/api/types'

import { Random } from '../random'
import type { DemoDb } from './build'
import { DAY, getDb, HOUR, touch } from './index'

/** A Ghana Card someone sent to be checked. */
export interface CardRec {
  id: string
  user_id: string
  card_number: string
  status: Schemas['GhanaCardRequestStatus']
  created_at: string
  reviewed_at: string | null
  reviewed_by: string | null
  rejection_reason: string | null
  /** Deleted when the card is rejected. */
  has_photos: boolean
}

const states = new WeakMap<DemoDb, CardRec[]>()
const iso = (ms: number) => new Date(ms).toISOString()

function cardNumber(random: Random): string {
  return `GHA-${random.int(700_000_000, 729_999_999)}-${random.int(0, 9)}`
}

/** Cards sent, made on first use: five waiting, one of them already used by someone else. */
export function cards(): CardRec[] {
  const db = getDb()
  const known = states.get(db)
  if (known) return known
  const random = new Random(40_717)
  const passengers = random.sample(
    db.users.filter((user) => user.roles.includes('passenger') && user.is_active),
    7,
  )
  const card = (
    user: (typeof passengers)[number],
    hoursAgo: number,
    values: Partial<CardRec> = {},
  ): CardRec => ({
    id: random.uuid(),
    user_id: user.id,
    card_number: cardNumber(random),
    status: 'pending',
    // Never before the account itself.
    created_at: iso(Math.max(db.builtAt - hoursAgo * HOUR, Date.parse(user.created_at))),
    reviewed_at: null,
    reviewed_by: null,
    rejection_reason: null,
    has_photos: true,
    ...values,
  })
  const [first, second, third, fourth, fifth, verified, rejected] = passengers
  const approved = card(verified!, 300, {
    status: 'approved',
    reviewed_at: iso(db.builtAt - 11 * DAY),
    reviewed_by: '0b6f0f8e-5d0a-4c1e-9a51-6a3b2d000002',
  })
  const made = [
    card(first!, 70),
    card(second!, 41),
    // The same card as the account above: it can only be rejected.
    card(third!, 26, { card_number: approved.card_number }),
    // Sent again after a first try was rejected.
    card(rejected!, 160, {
      status: 'rejected',
      reviewed_at: iso(db.builtAt - 6 * DAY),
      reviewed_by: '0b6f0f8e-5d0a-4c1e-9a51-6a3b2d000002',
      rejection_reason: 'The card is too blurred to read. Take the photo in daylight.',
      has_photos: false,
    }),
    card(rejected!, 9),
    card(fourth!, 3),
    approved,
    card(fifth!, 400, {
      status: 'rejected',
      reviewed_at: iso(db.builtAt - 15 * DAY),
      reviewed_by: '0b6f0f8e-5d0a-4c1e-9a51-6a3b2d000002',
      rejection_reason: 'The selfie isn’t the person on the card.',
      has_photos: false,
    }),
  ]
  states.set(db, made)
  return made
}

/** Someone sends their card now. */
export function addCard(random: Random): CardRec {
  const db = getDb()
  const all = cards()
  const sent = new Set(all.map((card) => card.user_id))
  const user = random.pick(
    db.users.filter(
      (candidate) =>
        candidate.roles.includes('passenger') && candidate.is_active && !sent.has(candidate.id),
    ),
  )
  const card: CardRec = {
    id: random.uuid(),
    user_id: user.id,
    card_number: cardNumber(random),
    status: 'pending',
    created_at: iso(Date.now()),
    reviewed_at: null,
    reviewed_by: null,
    rejection_reason: null,
    has_photos: true,
  }
  all.push(card)
  touch()
  return card
}

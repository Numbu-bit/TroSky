import type { Schemas } from '@/api/types'
import { hasAny } from '@/lib/permissions'

import { DEMO_ACCOUNTS } from '../accounts'
import { DAY, getDb, HOUR, touch } from '../db'
import type { DemoDb } from '../db/build'
import { postToWallet } from '../db/extras'
import { endpoint, errorResponse, notFound, paginate } from '../http'
import { Random } from '../random'

type HeldPay = Schemas['AdminHeldEarningResponse']
type SecondApproval = Schemas['SecondApprovalResponse']

/** Made on first use, with their own seed, so the rest of the demo stays as it was. */
const states = new WeakMap<DemoDb, { held: HeldPay[]; approvals: SecondApproval[] }>()

const iso = (ms: number) => new Date(ms).toISOString()

export function moneyChecks() {
  const db = getDb()
  const known = states.get(db)
  if (known) return known
  const random = new Random(20_261_222)
  const travelled = db.bookings.filter((booking) => booking.status === 'completed')
  const driverOf = (tripId: string) => {
    const trip = db.trips.find((candidate) => candidate.id === tripId)
    return db.drivers.find((driver) => driver.id === trip?.driver_id)?.user_id
  }
  const held: HeldPay[] = []
  for (const [position, booking] of travelled.slice(0, 40).entries()) {
    const driver = driverOf(booking.trip_id)
    if (!driver || held.length === 5) continue
    held.push({
      id: random.uuid(),
      booking_id: booking.id,
      trip_id: booking.trip_id,
      amount: random.int(4, 30).toFixed(2),
      passengers_not_scanned: random.int(1, 3),
      cash_with_other_driver: held.length === 1,
      status: held.length < 4 ? 'held' : 'refused',
      driver_user_id: driver,
      decided_by: held.length < 4 ? null : DEMO_ACCOUNTS[0]!.id,
      decided_at: held.length < 4 ? null : iso(db.builtAt - DAY),
      decision_note: held.length < 4 ? null : 'The trip never left the station.',
      created_at: iso(db.builtAt - (position + 1) * 3 * HOUR),
    })
  }
  const rider = db.users.find((user) => user.roles.includes('passenger'))!
  const base = {
    status: 'pending' as const,
    withdrawal_id: null,
    decided_by: null,
    decided_at: null,
    decision_note: null,
    result: null,
  }
  const approvals: SecondApproval[] = [
    {
      ...base,
      id: random.uuid(),
      kind: 'wallet_adjustment',
      subject_user_id: rider.id,
      amount: '1200.00',
      payload: { direction: 'credit', amount: '1200.00', reason: 'School trip paid twice.' },
      reason: 'School trip paid twice.',
      requested_by: DEMO_ACCOUNTS[0]!.id,
      created_at: iso(db.builtAt - 2 * HOUR),
    },
    {
      ...base,
      id: random.uuid(),
      kind: 'money_settings',
      subject_user_id: null,
      amount: null,
      payload: { changes: { platform_fee_flat_per_seat: '0.60' } },
      reason: 'Agreed at the December meeting.',
      requested_by: DEMO_ACCOUNTS[1]!.id,
      created_at: iso(db.builtAt - 5 * HOUR),
    },
  ]
  const state = { held, approvals }
  states.set(db, state)
  return state
}

const KIND_PERMISSION = {
  wallet_adjustment: 'wallet:adjust',
  withdrawal: 'withdrawals:review',
  money_settings: 'system_settings:manage',
} as const

function decideHeld(release: boolean) {
  return endpoint.post(
    `/admin/held-earnings/:heldId/${release ? 'release' : 'refuse'}`,
    ['withdrawals:review'],
    ({ params, admin, body }) => {
      const pay = moneyChecks().held.find((candidate) => candidate.id === params.heldId)
      if (!pay) return notFound('Held earning not found.')
      if (pay.status !== 'held') {
        return errorResponse(409, 'HELD_EARNING_DECIDED', 'This was already decided.')
      }
      pay.status = release ? 'released' : 'refused'
      pay.decided_by = admin.id
      pay.decided_at = new Date().toISOString()
      pay.decision_note = (body as Schemas['WithdrawalDecisionRequest'] | undefined)?.notes ?? null
      if (release) {
        postToWallet(pay.driver_user_id, {
          entry_type: 'credit',
          amount: Number(pay.amount),
          reference_type: 'trip_earning',
          reference_id: pay.trip_id,
          description: 'Trip earnings released',
        })
      }
      touch()
      return pay
    },
  )
}

function decideApproval(approve: boolean) {
  return endpoint.post(
    `/admin/second-approvals/:approvalId/${approve ? 'approve' : 'reject'}`,
    ['wallet:adjust', 'withdrawals:review', 'system_settings:manage'],
    ({ params, admin, body }) => {
      const approval = moneyChecks().approvals.find(
        (candidate) => candidate.id === params.approvalId,
      )
      if (!approval) return notFound('Request not found.')
      if (approval.status !== 'pending') {
        return errorResponse(409, 'SECOND_APPROVAL_DECIDED', 'This was already decided.')
      }
      const mine = approval.requested_by === admin.id
      if (approve && mine) {
        return errorResponse(403, 'SECOND_ADMIN_REQUIRED', 'Another admin has to approve it.')
      }
      approval.status = approve ? 'approved' : mine ? 'cancelled' : 'rejected'
      approval.decided_by = admin.id
      approval.decided_at = new Date().toISOString()
      approval.decision_note =
        (body as Schemas['SecondApprovalDecisionRequest'] | undefined)?.note ?? null
      if (approve && approval.kind === 'wallet_adjustment') {
        postToWallet(approval.subject_user_id!, {
          entry_type: approval.payload.direction === 'credit' ? 'credit' : 'debit',
          amount: Number(approval.amount),
          reference_type: 'admin_adjustment',
          reference_id: admin.id,
          description: approval.reason ?? 'Adjustment',
        })
      }
      touch()
      return approval
    },
  )
}

export const moneyCheckHandlers = [
  endpoint.get('/admin/held-earnings', ['withdrawals:review'], ({ url }) => {
    const status = url.searchParams.get('earning_status')
    return paginate(
      moneyChecks().held.filter((pay) => !status || pay.status === status),
      url,
    )
  }),
  decideHeld(true),
  decideHeld(false),
  endpoint.get(
    '/admin/second-approvals',
    ['wallet:adjust', 'withdrawals:review', 'system_settings:manage'],
    ({ url, admin }) => {
      const status = url.searchParams.get('status')
      const may = new Set(admin.permissions)
      return paginate(
        moneyChecks().approvals.filter(
          (approval) =>
            (!status || approval.status === status) &&
            hasAny(may, [KIND_PERMISSION[approval.kind]]),
        ),
        url,
      )
    },
  ),
  decideApproval(true),
  decideApproval(false),
]

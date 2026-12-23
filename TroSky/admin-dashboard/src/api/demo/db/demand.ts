import type { Schemas } from '@/api/types'
import { accraDateKey } from '@/lib/format'

import type { DemoDb } from './build'
import { DAY, getDb, HOUR } from './index'

export type RouteRequestRec = Schemas['RouteRequestGroupResponse'] & { notes: string[] }

interface DemandState {
  /** Most seats first. */
  waiting: Schemas['WaitingGroupResponse'][]
  /** Most people first. */
  requests: RouteRequestRec[]
}

const iso = (ms: number) => new Date(ms).toISOString()

const ASKED: [string, string, number, Schemas['RouteRequestStatus'], string[]][] = [
  ['Ashaiman', 'Kasoa', 34, 'open', ['Before 6 in the morning', 'I work nights at the harbour']],
  ['Dodowa', 'Circle', 21, 'open', ['Weekdays, there and back']],
  ['Aburi', 'Madina', 12, 'planned', ['Saturdays for the gardens']],
  ['Teshie', 'Legon', 8, 'open', []],
  ['Prampram', 'Tema', 5, 'added', ['Any time']],
  ['Ada Foah', 'Accra Mall', 1, 'declined', []],
]

function build(db: DemoDb, now: number): DemandState {
  const names = new Map(db.stops.map((stop) => [stop.id, stop.name]))
  const waiting = db.routes
    .filter((route) => route.is_active)
    .slice(0, 4)
    .map(({ stop_ids: stops }) => ({ from: stops.at(0) ?? '', to: stops.at(-1) ?? '' }))
    .map(({ from, to }, position) => ({
      origin_stop_id: from,
      origin_stop_name: names.get(from) ?? '',
      destination_stop_id: to,
      destination_stop_name: names.get(to) ?? '',
      travel_date: accraDateKey(iso(now + (position % 2) * DAY)),
      people: 9 - position * 2,
      seats: 13 - position * 3,
      waiting_since: iso(now - (position + 1) * HOUR),
    }))
  const requests = ASKED.map(([from, to, people, status, notes], position) => ({
    pair_key: `${from}>${to}`.toLowerCase(),
    origin_name: from,
    destination_name: to,
    status,
    people,
    first_asked_at: iso(now - (20 + position) * DAY),
    last_asked_at: iso(now - (position + 1) * 5 * HOUR),
    notes,
  }))
  return { waiting, requests }
}

const states = new WeakMap<DemoDb, DemandState>()

export function demandState(): DemandState {
  const db = getDb()
  let state = states.get(db)
  if (!state) {
    state = build(db, Date.now())
    states.set(db, state)
  }
  return state
}

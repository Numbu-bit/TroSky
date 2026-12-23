import type { Schemas } from '@/api/types'

import { touch } from '../db'
import { demandState, type RouteRequestRec } from '../db/demand'
import { endpoint, notFound, paginate, QueryError } from '../http'

const STATUSES = new Set<string>(['open', 'planned', 'added', 'declined'])

function group({ notes: _, ...shown }: RouteRequestRec): Schemas['RouteRequestGroupResponse'] {
  return shown
}

/** What people want and can't have yet: the waiting list, and rides asked for. */
export const demandHandlers = [
  endpoint.get('/admin/waiting-list', ['routes:manage'], ({ url }) =>
    paginate(demandState().waiting, url),
  ),

  endpoint.get('/admin/route-requests', ['routes:manage'], ({ url }) => {
    const status = url.searchParams.get('status')
    if (status && !STATUSES.has(status)) {
      throw new QueryError('status', "Input should be 'open', 'planned', 'added' or 'declined'")
    }
    const rows = demandState().requests.filter((row) => !status || row.status === status)
    return paginate(rows.map(group), url)
  }),

  endpoint.get('/admin/route-requests/notes', ['routes:manage'], ({ url }) => {
    const key = url.searchParams.get('pair_key')
    return demandState().requests.find((row) => row.pair_key === key)?.notes ?? []
  }),

  endpoint.post('/admin/route-requests/decision', ['routes:manage'], ({ body }) => {
    const request = body as Schemas['RouteRequestDecisionRequest']
    const row = demandState().requests.find((each) => each.pair_key === request.pair_key)
    if (!row) return notFound('Nobody asked for this ride.')
    const changed = row.status === request.status ? 0 : row.people
    row.status = request.status
    touch()
    return { changed }
  }),
]

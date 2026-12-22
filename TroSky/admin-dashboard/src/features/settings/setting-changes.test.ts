import type { Schemas } from '@/api/types'

import { settingChanges } from './setting-changes'

const entry = (
  before: Schemas['AuditLogResponse']['before'],
  after: Schemas['AuditLogResponse']['after'],
) => ({ id: 'x', before, after }) as Schemas['AuditLogResponse']

const fromTo = (...entries: Schemas['AuditLogResponse'][]) =>
  settingChanges(entries).map(({ from, to }) => [from, to])

describe('settingChanges', () => {
  it('reads the rows the backend records: added, changed, removed', () => {
    expect(
      fromTo(
        entry(null, { key: 'approval_target_hours', value: 24, updated_by: 'a' }),
        entry({ value: 24 }, { value: 48 }),
        entry({ key: 'approval_target_hours', value: 48, updated_by: 'a' }, null),
      ),
    ).toEqual([
      [null, 24],
      [24, 48],
      [48, null],
    ])
  })

  it('leaves out the same value saved again', () => {
    expect(fromTo(entry({ updated_by: 'a' }, { updated_by: 'b' }))).toEqual([])
    expect(fromTo(entry({ value: ['Accra'] }, { value: ['Accra'] }))).toEqual([])
  })
})

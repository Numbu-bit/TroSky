import type { Schemas } from '@/api/types'

type Entry = Schemas['AuditLogResponse']

/** One change to a setting; null stands for the default. */
export interface SettingChange {
  entry: Entry
  from: unknown
  to: unknown
}

/** Whether two values say the same: the audit log orders an object's keys its own way. */
export function sameValue(a: unknown, b: unknown): boolean {
  const sorted = (value: unknown) =>
    JSON.stringify(value, (_, part: unknown) =>
      part !== null && typeof part === 'object' && !Array.isArray(part)
        ? Object.fromEntries(Object.entries(part).sort(([x], [y]) => (x < y ? -1 : 1)))
        : part,
    )
  return sorted(a) === sorted(b)
}

/**
 * The changes in the audit log's entries. The backend records the row: none
 * before the first change, none after a reset to the default, and only the
 * columns that changed in between, so an entry without a value (the same
 * value saved again) isn't a change.
 */
export function settingChanges(entries: Entry[]): SettingChange[] {
  const value = (row: Entry['before']) =>
    row === null || row === undefined ? null : (row as { value?: unknown }).value
  return entries
    .map((entry) => ({ entry, from: value(entry.before), to: value(entry.after) }))
    .filter(({ from, to }) => from !== undefined && to !== undefined)
    .filter(({ from, to }) => !sameValue(from, to))
}

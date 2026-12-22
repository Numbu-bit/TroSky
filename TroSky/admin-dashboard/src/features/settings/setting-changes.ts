import type { Schemas } from '@/api/types'

type Entry = Schemas['AuditLogResponse']

/** One change to a setting; null stands for the default. */
export interface SettingChange {
  entry: Entry
  from: unknown
  to: unknown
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
    .filter(({ from, to }) => JSON.stringify(from) !== JSON.stringify(to))
}

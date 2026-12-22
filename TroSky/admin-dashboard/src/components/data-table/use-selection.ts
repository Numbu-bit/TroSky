import { useState } from 'react'
import { toast } from 'sonner'

import { errorMessage } from '@/api/errors'

export interface RowSelection<T> {
  selected: ReadonlySet<string>
  onChange: (next: Set<string>) => void
  /** Names a row's tick box: "Select Accra to Kumasi, 14:30". */
  label: (row: T) => string
  canSelect: (row: T) => boolean
}

/**
 * Rows ticked in a table, and one action over all of them. Only rows on
 * screen count: a tick on another page, or on a row the filters now hide, is
 * never acted on unseen.
 */
export function useSelection<T>({
  rows = [],
  getId,
  label,
  canSelect,
}: {
  rows: T[] | undefined
  getId: (row: T) => string
  label: (row: T) => string
  canSelect: (row: T) => boolean
}) {
  const [selected, setSelected] = useState<Set<string>>(new Set())
  const chosen = rows.filter((row) => canSelect(row) && selected.has(getId(row)))

  /**
   * The API takes one record at a time, so this asks for each in turn. What
   * fails stays ticked, with the first reason shown; the rest is done.
   * Returns how many were done.
   */
  async function actOnEach(run: (row: T) => Promise<unknown>): Promise<number> {
    const failed: { row: T; error: unknown }[] = []
    const done = new Set<string>()
    for (const row of chosen) {
      try {
        await run(row)
        done.add(getId(row))
      } catch (error) {
        failed.push({ row, error })
      }
    }
    // Ticks made meanwhile stay.
    setSelected((now) => new Set([...now].filter((id) => !done.has(id))))
    const first = failed[0]
    if (first) {
      toast.error(
        `${failed.length} of ${chosen.length} could not be done. ${label(first.row)}: ${errorMessage(first.error)}`,
        { duration: 15_000 },
      )
    }
    return chosen.length - failed.length
  }

  return {
    chosen,
    clear: () => setSelected(new Set()),
    actOnEach,
    selection: { selected, onChange: setSelected, label, canSelect } satisfies RowSelection<T>,
  }
}

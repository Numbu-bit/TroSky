import type { ReactNode } from 'react'

import { Button } from '@/components/ui/button'

/** What can be done with the ticked rows: above the table, only while some are ticked. */
export function BulkBar({
  count,
  onClear,
  children,
}: {
  count: number
  onClear: () => void
  children: ReactNode
}) {
  if (count === 0) return null
  return (
    <div
      role="group"
      aria-label="With the selected rows"
      className="mb-3 flex flex-wrap items-center gap-2 rounded-lg border bg-muted/50 px-3 py-2"
    >
      <p className="mr-2 text-sm font-medium" role="status">
        {count} selected
      </p>
      {children}
      <Button size="sm" variant="ghost" onClick={onClear}>
        Clear
      </Button>
    </div>
  )
}

import { useQuery, useQueryClient } from '@tanstack/react-query'
import { History, Undo2 } from 'lucide-react'
import { useState } from 'react'

import { api, unwrap } from '@/api/client'
import { ConfirmDialog } from '@/components/confirm/ConfirmDialog'
import { EmptyState, QueryState } from '@/components/feedback/states'
import { Button } from '@/components/ui/button'
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from '@/components/ui/dialog'
import { formatDateTime } from '@/lib/format'

import { sameValue, settingChanges, type SettingChange } from './setting-changes'

const SHOWN = 20

/** A setting's changes, newest first, each of which can be undone. */
export function SettingHistory({
  settingKey,
  title,
  current,
  format,
  onPutBack,
}: {
  settingKey: string
  title: string
  /** The value now; null while it is the default. */
  current: unknown
  format: (value: unknown) => string
  onPutBack: (value: unknown, reason: string) => Promise<void>
}) {
  const queryClient = useQueryClient()
  const [open, setOpen] = useState(false)
  const [undoing, setUndoing] = useState<SettingChange | null>(null)
  const history = useQuery({
    queryKey: ['settings', 'history', settingKey],
    queryFn: () =>
      unwrap(
        api.GET('/api/v1/admin/audit-logs', {
          params: {
            query: {
              entity_type: 'system_settings',
              entity_id: settingKey,
              limit: SHOWN,
              offset: 0,
            },
          },
        }),
      ),
    enabled: open,
    // Someone else may have changed it since it was last opened.
    staleTime: 0,
  })

  function change(next: boolean) {
    setOpen(next)
    // Someone else may have changed the value meanwhile. Not while it is
    // open: a new value would close it.
    if (!next) void queryClient.invalidateQueries({ queryKey: ['settings'], exact: true })
  }

  return (
    <>
      <Button size="sm" variant="ghost" onClick={() => change(true)}>
        <History aria-hidden /> History
      </Button>
      <Dialog open={open} onOpenChange={change}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>{title}: history</DialogTitle>
            <DialogDescription>
              The latest changes. “Put back” sets the value from before a change.
            </DialogDescription>
          </DialogHeader>
          <QueryState
            query={history}
            isEmpty={(page) => settingChanges(page.items).length === 0}
            empty={<EmptyState icon={History} title="Never changed" />}
          >
            {(page) => (
              <ul className="max-h-96 divide-y overflow-y-auto" aria-label="Changes">
                {settingChanges(page.items).map((change) => (
                  <li
                    key={change.entry.id}
                    className="flex items-start justify-between gap-3 py-3 text-sm"
                  >
                    <div className="min-w-0 space-y-0.5">
                      <p className="font-medium break-words">
                        {format(change.from)} → {format(change.to)}
                      </p>
                      <p className="text-xs text-muted-foreground">
                        {change.entry.actor_name ?? 'An admin'} ·{' '}
                        {formatDateTime(change.entry.created_at)}
                      </p>
                      {change.entry.reason ? (
                        <p className="text-xs text-muted-foreground">“{change.entry.reason}”</p>
                      ) : null}
                    </div>
                    {sameValue(change.from, current) ? (
                      <span className="shrink-0 text-xs text-muted-foreground">In use now</span>
                    ) : (
                      <Button
                        size="sm"
                        variant="outline"
                        className="shrink-0"
                        aria-label={`Put back ${format(change.from)}`}
                        onClick={() => setUndoing(change)}
                      >
                        <Undo2 aria-hidden /> Put back
                      </Button>
                    )}
                  </li>
                ))}
              </ul>
            )}
          </QueryState>
        </DialogContent>
      </Dialog>
      <ConfirmDialog
        open={undoing !== null}
        onOpenChange={(next) => !next && setUndoing(null)}
        title={`Put ${title.toLowerCase()} back to ${undoing ? format(undoing.from) : ''}?`}
        description={`It is ${format(current)} now. It applies across the platform within about 30 seconds.`}
        confirmLabel="Put back"
        reason={{ label: 'Why (for the audit log)', maxLength: 900 }}
        onConfirm={async (reason) => {
          if (!undoing) return
          const since = `Put back from before ${formatDateTime(undoing.entry.created_at)}.`
          await onPutBack(undoing.from, [since, reason].filter(Boolean).join(' '))
          setOpen(false)
        }}
      />
    </>
  )
}

import { type ColumnDef } from '@tanstack/react-table'
import { CalendarClock, CircleAlert, CircleCheck, CircleX, type LucideIcon } from 'lucide-react'
import { useId, useState } from 'react'
import { toast } from 'sonner'

import { errorMessage } from '@/api/errors'
import { DataTable } from '@/components/data-table/DataTable'
import { EmptyState } from '@/components/feedback/states'
import { StatusBadge, type Tone } from '@/components/status/StatusBadge'
import { Button } from '@/components/ui/button'
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from '@/components/ui/dialog'
import { Label } from '@/components/ui/label'
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select'
import { Skeleton } from '@/components/ui/skeleton'
import { formatNumber, formatRelative } from '@/lib/format'
import { usePage, useUrlState } from '@/lib/url-state'
import { useNow } from '@/lib/use-now'

import {
  useDecideRouteRequest,
  useRouteRequestNotes,
  useRouteRequests,
  type RouteRequestGroup,
  type RouteRequestStatus,
} from './api'

const ANY = 'any'

const STATUS: Record<RouteRequestStatus, { tone: Tone; label: string; icon: LucideIcon }> = {
  open: { tone: 'warning', label: 'Open', icon: CircleAlert },
  planned: { tone: 'info', label: 'Planned', icon: CalendarClock },
  added: { tone: 'success', label: 'Added', icon: CircleCheck },
  declined: { tone: 'neutral', label: 'Not now', icon: CircleX },
}
const STATUSES = Object.keys(STATUS) as RouteRequestStatus[]

const people = (count: number) => `${formatNumber(count)} ${count === 1 ? 'person' : 'people'}`

function RequestDialog({ request, onDone }: { request: RouteRequestGroup; onDone: () => void }) {
  const id = useId()
  const notes = useRouteRequestNotes(request.pair_key)
  const decide = useDecideRouteRequest()
  const [status, setStatus] = useState<RouteRequestStatus>(request.status)

  const save = async () => {
    try {
      await decide.mutateAsync({ pair_key: request.pair_key, status })
      toast.success(
        status === 'added'
          ? `Marked as added. ${people(request.people)} told.`
          : `Marked as ${STATUS[status].label.toLowerCase()}.`,
      )
      onDone()
    } catch (error) {
      toast.error(errorMessage(error))
    }
  }

  return (
    <>
      <DialogHeader>
        <DialogTitle>
          {request.origin_name} → {request.destination_name}
        </DialogTitle>
        <DialogDescription>
          {people(request.people)} asked for this ride. What you choose applies to all of them.
        </DialogDescription>
      </DialogHeader>
      <div className="grid gap-4">
        <div>
          <h3 className="mb-1.5 text-sm font-medium">What they wrote</h3>
          {notes.isPending ? (
            <Skeleton className="h-10" />
          ) : notes.isError ? (
            <p className="text-sm text-danger-text">{errorMessage(notes.error)}</p>
          ) : notes.data.length ? (
            <ul className="max-h-48 space-y-1.5 overflow-y-auto text-sm">
              {notes.data.map((note, position) => (
                <li key={position} className="break-words">
                  “{note}”
                </li>
              ))}
            </ul>
          ) : (
            <p className="text-sm text-muted-foreground">Nobody left a note.</p>
          )}
        </div>
        <div className="grid gap-1.5">
          <Label htmlFor={id}>Status</Label>
          <Select value={status} onValueChange={(value) => setStatus(value as RouteRequestStatus)}>
            <SelectTrigger id={id}>
              <SelectValue />
            </SelectTrigger>
            <SelectContent>
              {STATUSES.map((value) => (
                <SelectItem key={value} value={value}>
                  {STATUS[value].label}
                </SelectItem>
              ))}
            </SelectContent>
          </Select>
          {status === 'added' && request.status !== 'added' ? (
            <p className="text-sm text-muted-foreground">
              Everyone who asked gets a message that TroSky runs it now, so create the route and its
              trips first.
            </p>
          ) : null}
        </div>
      </div>
      <DialogFooter>
        <Button
          onClick={() => void save()}
          disabled={status === request.status || decide.isPending}
        >
          Save
        </Button>
      </DialogFooter>
    </>
  )
}

/** Rides people asked for that TroSky doesn't run, counted, without who asked. */
export function RouteRequestsPanel() {
  const filterId = useId()
  const [filters, update] = useUrlState({ status: 'open' })
  const { page, limit, setPage } = usePage()
  const requests = useRouteRequests(filters.status === ANY ? '' : filters.status, page, limit)
  const [opened, setOpened] = useState<RouteRequestGroup | null>(null)
  const now = useNow(30_000)

  const columns: ColumnDef<RouteRequestGroup, unknown>[] = [
    {
      header: 'Ride',
      cell: ({ row }) => (
        <button
          type="button"
          className="text-left font-medium hover:underline"
          onClick={(event) => {
            event.stopPropagation()
            setOpened(row.original)
          }}
        >
          {row.original.origin_name} → {row.original.destination_name}
        </button>
      ),
    },
    {
      header: 'People',
      meta: { align: 'right' },
      cell: ({ row }) => formatNumber(row.original.people),
    },
    {
      header: 'Last asked',
      cell: ({ row }) => (
        <span className="whitespace-nowrap">{formatRelative(row.original.last_asked_at, now)}</span>
      ),
    },
    {
      header: 'Status',
      cell: ({ row }) => {
        const style = STATUS[row.original.status]
        return <StatusBadge tone={style.tone} label={style.label} icon={style.icon} />
      },
    },
  ]

  return (
    <>
      <div className="mb-4 flex flex-wrap items-end justify-between gap-3">
        <p className="max-w-2xl text-sm text-muted-foreground">
          Rides passengers asked for in the app that TroSky doesn’t run, the most wanted first.
        </p>
        <div className="grid w-48 gap-1.5">
          <Label htmlFor={filterId}>Status</Label>
          <Select value={filters.status} onValueChange={(status) => update({ status })}>
            <SelectTrigger id={filterId}>
              <SelectValue />
            </SelectTrigger>
            <SelectContent>
              {STATUSES.map((value) => (
                <SelectItem key={value} value={value}>
                  {STATUS[value].label}
                </SelectItem>
              ))}
              <SelectItem value={ANY}>Any status</SelectItem>
            </SelectContent>
          </Select>
        </div>
      </div>
      <DataTable
        columns={columns}
        rows={requests.data?.items}
        total={requests.data?.total}
        getRowId={(row) => `${row.pair_key}:${row.status}`}
        caption="Route requests"
        isPending={requests.isPending}
        isError={requests.isError}
        error={requests.error}
        onRetry={() => void requests.refetch()}
        isFetching={requests.isFetching && !requests.isPending}
        page={page}
        pageSize={limit}
        onPageChange={setPage}
        onRowClick={setOpened}
        empty={
          <EmptyState
            icon={CircleCheck}
            title={filters.status === 'open' ? 'No open requests' : 'No requests match'}
            description={
              filters.status === 'open'
                ? 'Every ride passengers asked for has been decided.'
                : 'Try another status.'
            }
          />
        }
      />
      <Dialog open={opened !== null} onOpenChange={(open) => !open && setOpened(null)}>
        <DialogContent>
          {opened ? <RequestDialog request={opened} onDone={() => setOpened(null)} /> : null}
        </DialogContent>
      </Dialog>
    </>
  )
}

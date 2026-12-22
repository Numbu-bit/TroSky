import { type ColumnDef } from '@tanstack/react-table'
import { Hourglass } from 'lucide-react'

import { DataTable } from '@/components/data-table/DataTable'
import { EmptyState } from '@/components/feedback/states'
import { formatDate, formatNumber, formatRelative } from '@/lib/format'
import { usePage } from '@/lib/url-state'
import { useNow } from '@/lib/use-now'

import { useWaitingList, type WaitingGroup } from './api'

/** Where every vehicle is full and people wait for a seat. */
export function WaitingListPanel() {
  const { page, limit, setPage } = usePage()
  const waiting = useWaitingList(page, limit)
  const now = useNow(30_000)

  const columns: ColumnDef<WaitingGroup, unknown>[] = [
    {
      header: 'Ride',
      cell: ({ row }) => (
        <span className="font-medium">
          {row.original.origin_stop_name} → {row.original.destination_stop_name}
        </span>
      ),
    },
    {
      header: 'Day',
      cell: ({ row }) => (
        <span className="whitespace-nowrap">{formatDate(row.original.travel_date)}</span>
      ),
    },
    {
      header: 'People',
      meta: { align: 'right' },
      cell: ({ row }) => formatNumber(row.original.people),
    },
    {
      header: 'Seats wanted',
      meta: { align: 'right' },
      cell: ({ row }) => formatNumber(row.original.seats),
    },
    {
      header: 'First joined',
      cell: ({ row }) => (
        <span className="whitespace-nowrap">{formatRelative(row.original.waiting_since, now)}</span>
      ),
    },
  ]

  return (
    <>
      <p className="mb-4 max-w-2xl text-sm text-muted-foreground">
        Rides whose vehicles are all full, with the most seats wanted first: where another trip
        would fill. When a seat comes free, or you add a trip, the people waiting are told in turn.
      </p>
      <DataTable
        columns={columns}
        rows={waiting.data?.items}
        total={waiting.data?.total}
        getRowId={(row) => `${row.origin_stop_id}:${row.destination_stop_id}:${row.travel_date}`}
        caption="Waiting list"
        isPending={waiting.isPending}
        isError={waiting.isError}
        error={waiting.error}
        onRetry={() => void waiting.refetch()}
        isFetching={waiting.isFetching && !waiting.isPending}
        page={page}
        pageSize={limit}
        onPageChange={setPage}
        empty={
          <EmptyState
            icon={Hourglass}
            title="Nobody is waiting"
            description="People join from the app when every vehicle on their ride is full."
          />
        }
      />
    </>
  )
}

import { type ColumnDef } from '@tanstack/react-table'
import { Check, ScanLine, X } from 'lucide-react'
import { useId } from 'react'
import { Link } from 'react-router'
import { toast } from 'sonner'

import { useSession } from '@/app/auth/auth-context'
import { ConfirmButton } from '@/components/confirm/ConfirmButton'
import { ConfirmFacts } from '@/components/confirm/ConfirmDialog'
import { DataTable } from '@/components/data-table/DataTable'
import { EmptyState } from '@/components/feedback/states'
import { PageHeader } from '@/components/layout/PageHeader'
import { StatusBadge, type Tone } from '@/components/status/StatusBadge'
import { Label } from '@/components/ui/label'
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select'
import { usePayoutOwners } from '@/features/payouts/api'
import { formatDateTime, formatMoney, formatRelative } from '@/lib/format'
import { usePage, useUrlState } from '@/lib/url-state'
import { useNow } from '@/lib/use-now'

import { useDecideHeldPay, useHeldPay, type HeldPay, type HeldPayStatus } from './api'

const STATUS: Record<HeldPayStatus, { tone: Tone; label: string }> = {
  held: { tone: 'warning', label: 'Waiting for a decision' },
  released: { tone: 'success', label: 'Paid to the driver' },
  refused: { tone: 'neutral', label: 'Refused' },
}
const FILTERS = [...(Object.keys(STATUS) as HeldPayStatus[]), 'all'] as const

const passengers = (count: number) => `${count} passenger${count === 1 ? '' : 's'}`

const whyHeld = (pay: HeldPay) =>
  [
    pay.cash_with_other_driver ? 'Another driver took the cash' : null,
    pay.passengers_not_scanned > 0 ? `${passengers(pay.passengers_not_scanned)} not scanned` : null,
  ]
    .filter(Boolean)
    .join(' · ')

function Decide({ pay, driver }: { pay: HeldPay; driver: string }) {
  const decide = useDecideHeldPay()
  const { me } = useSession()
  if (pay.driver_user_id === me.id) {
    return <span className="text-sm text-muted-foreground">Another admin has to decide.</span>
  }
  const facts = (
    <ConfirmFacts
      rows={[
        ['Driver', driver],
        ['Amount', formatMoney(pay.amount)],
        ['Held because', whyHeld(pay)],
      ]}
    />
  )
  return (
    <div className="flex flex-wrap justify-end gap-2">
      <ConfirmButton
        label="Pay"
        icon={Check}
        size="sm"
        title={`Pay ${formatMoney(pay.amount)} to ${driver}?`}
        description="It goes into their wallet now. Look at the trip first: did it run, and did these passengers travel?"
        details={facts}
        confirmLabel="Pay the driver"
        reason={{ label: 'Note for the record', maxLength: 1000 }}
        onConfirm={async (notes) => {
          await decide.mutateAsync({ id: pay.id, release: true, notes })
          toast.success(`${formatMoney(pay.amount)} is in the driver’s wallet.`)
        }}
      />
      <ConfirmButton
        label="Refuse"
        icon={X}
        size="sm"
        variant="outline"
        title="Refuse this pay?"
        description="The driver isn’t paid for these passengers. Their fares are not refunded by this."
        details={facts}
        confirmLabel="Refuse"
        destructive
        reason={{
          label: 'Reason',
          required: true,
          maxLength: 1000,
          placeholder: 'e.g. The trip never left the station.',
        }}
        onConfirm={async (notes) => {
          await decide.mutateAsync({ id: pay.id, release: false, notes })
          toast.success('Refused. The driver isn’t paid for these passengers.')
        }}
      />
    </div>
  )
}

/** Drivers' pay for passengers whose ticket was never scanned: pay or refuse. */
export default function HeldPayPage() {
  const [{ status }, update] = useUrlState({ status: 'held' })
  const { page, limit, setPage } = usePage()
  const { can } = useSession()
  const filter = FILTERS.find((option) => option === status) ?? 'held'
  const pay = useHeldPay(filter === 'all' ? '' : filter, page, limit)
  const drivers = usePayoutOwners((pay.data?.items ?? []).map((row) => row.driver_user_id))
  const now = useNow(30_000)
  const statusId = useId()
  const driverName = (row: HeldPay) => drivers.get(row.driver_user_id)?.full_name ?? 'Driver'

  const columns: ColumnDef<HeldPay, unknown>[] = [
    {
      header: 'Trip ended',
      cell: ({ row }) => (
        <div className="whitespace-nowrap">
          <p>{formatRelative(row.original.created_at, now)}</p>
          <p className="text-xs text-muted-foreground">{formatDateTime(row.original.created_at)}</p>
        </div>
      ),
    },
    {
      header: 'Driver',
      cell: ({ row }) => (
        <div>
          <p>{driverName(row.original)}</p>
          {can('trips:manage', 'trips:monitor_live') ? (
            <Link className="link-inline text-xs" to={`/trips/${row.original.trip_id}`}>
              See the trip
            </Link>
          ) : null}
        </div>
      ),
    },
    {
      header: 'Held because',
      cell: ({ row }) => whyHeld(row.original),
    },
    {
      header: 'Amount',
      meta: { align: 'right' },
      cell: ({ row }) => <span className="font-medium">{formatMoney(row.original.amount)}</span>,
    },
    {
      header: 'Status',
      cell: ({ row }) => (
        <div>
          <StatusBadge
            tone={STATUS[row.original.status].tone}
            label={STATUS[row.original.status].label}
          />
          {row.original.decision_note ? (
            <p className="text-xs text-muted-foreground">“{row.original.decision_note}”</p>
          ) : null}
        </div>
      ),
    },
    {
      header: 'Decision',
      meta: { align: 'right' },
      cell: ({ row }) =>
        row.original.status === 'held' ? (
          <Decide pay={row.original} driver={driverName(row.original)} />
        ) : row.original.decided_at ? (
          formatDateTime(row.original.decided_at)
        ) : null,
    },
  ]

  return (
    <>
      <PageHeader
        title="Driver pay on hold"
        description="A driver is paid at once for passengers whose ticket was scanned. The rest waits here until someone has looked at the trip."
      />
      <div className="mb-4 grid w-full max-w-xs gap-1.5">
        <Label htmlFor={statusId}>Status</Label>
        <Select value={filter} onValueChange={(next) => update({ status: next })}>
          <SelectTrigger id={statusId}>
            <SelectValue />
          </SelectTrigger>
          <SelectContent>
            {FILTERS.map((option) => (
              <SelectItem key={option} value={option}>
                {option === 'all' ? 'All' : STATUS[option].label}
              </SelectItem>
            ))}
          </SelectContent>
        </Select>
      </div>
      <DataTable
        columns={columns}
        rows={pay.data?.items}
        total={pay.data?.total}
        getRowId={(row) => row.id}
        caption="Driver pay on hold"
        isPending={pay.isPending}
        isError={pay.isError}
        error={pay.error}
        onRetry={() => void pay.refetch()}
        isFetching={pay.isFetching && !pay.isPending}
        page={page}
        pageSize={limit}
        onPageChange={setPage}
        empty={
          <EmptyState
            icon={ScanLine}
            title={filter === 'held' ? 'No pay is on hold' : 'Nothing here'}
            description="Pay is held when a trip ends and a passenger’s ticket was never scanned."
          />
        }
      />
    </>
  )
}

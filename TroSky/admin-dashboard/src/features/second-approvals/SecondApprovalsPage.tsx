import { type ColumnDef } from '@tanstack/react-table'
import { Check, UserCheck, X } from 'lucide-react'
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
import { largeAmountCheck } from '@/lib/large-amount'
import { usePage, useUrlState } from '@/lib/url-state'
import { useNow } from '@/lib/use-now'

import {
  useDecideSecondApproval,
  useSecondApprovals,
  type SecondApproval,
  type SecondApprovalStatus,
} from './api'

const STATUS: Record<SecondApprovalStatus, { tone: Tone; label: string }> = {
  pending: { tone: 'warning', label: 'Waiting for a second admin' },
  approved: { tone: 'success', label: 'Approved and done' },
  rejected: { tone: 'neutral', label: 'Rejected' },
  cancelled: { tone: 'neutral', label: 'Withdrawn' },
}
const FILTERS = [...(Object.keys(STATUS) as SecondApprovalStatus[]), 'all'] as const

const SETTING_NAMES: Record<string, string> = {
  platform_fee_flat_per_seat: 'Extra charge per seat (GH₵)',
  platform_fee_percent: 'Platform fee, inside TroSky’s share (%)',
  driver_earnings_share_percent: 'Driver share of the fare (%)',
  digital_discount_percent: 'Discount for MoMo, card and wallet (%)',
  cash_driver_debt_limit: 'Cash debt limit for drivers (GH₵)',
}

/** What will be done, in one line. */
function what(approval: SecondApproval): string {
  const amount = formatMoney(approval.amount ?? 0)
  switch (approval.kind) {
    case 'withdrawal':
      return `Payout of ${amount}`
    case 'wallet_adjustment':
      return approval.payload.direction === 'credit'
        ? `Add ${amount} to a wallet`
        : `Take ${amount} from a wallet`
    case 'money_settings': {
      const changes = Object.entries((approval.payload.changes ?? {}) as Record<string, unknown>)
      return changes
        .map(([key, value]) => {
          const name = SETTING_NAMES[key] ?? key.replaceAll('_', ' ')
          if (value === null) return `${name}: back to the default`
          return `${name}: ${typeof value === 'object' ? JSON.stringify(value) : String(value)}`
        })
        .join('; ')
    }
  }
}

function Decide({ approval, whose }: { approval: SecondApproval; whose: string | null }) {
  const decide = useDecideSecondApproval()
  const { me } = useSession()
  const facts = (
    <ConfirmFacts
      rows={[
        ['What', what(approval)],
        ...(whose ? [['Whose', whose] as [string, string]] : []),
        ...(approval.reason ? [['Why', approval.reason] as [string, string]] : []),
      ]}
    />
  )
  const mine = approval.requested_by === me.id
  const aboutMe = approval.subject_user_id === me.id
  return (
    <div className="flex flex-wrap items-center justify-end gap-2">
      {mine || aboutMe ? (
        <span className="text-sm text-muted-foreground">
          {mine ? 'You asked for this. Another admin has to approve it.' : 'This is about you.'}
        </span>
      ) : (
        <ConfirmButton
          label="Approve"
          icon={Check}
          size="sm"
          title="Approve and do it now?"
          description="It is carried out as soon as you approve."
          details={facts}
          confirmLabel="Approve"
          typedAmount={approval.amount ? largeAmountCheck(approval.amount) : undefined}
          reason={{ label: 'Note for the record', maxLength: 1000 }}
          onConfirm={async (note) => {
            await decide.mutateAsync({ id: approval.id, approve: true, note })
            toast.success('Approved and done.')
          }}
        />
      )}
      <ConfirmButton
        label={mine ? 'Withdraw' : 'Reject'}
        icon={X}
        size="sm"
        variant="outline"
        title={mine ? 'Withdraw your request?' : 'Reject this request?'}
        description="Nothing is changed."
        details={facts}
        confirmLabel={mine ? 'Withdraw it' : 'Reject it'}
        destructive
        reason={{ label: 'Reason', required: !mine, maxLength: 1000 }}
        onConfirm={async (note) => {
          await decide.mutateAsync({ id: approval.id, approve: false, note })
          toast.success(mine ? 'Request withdrawn.' : 'Request rejected.')
        }}
      />
    </div>
  )
}

/** Large money actions and fee changes one admin asked for, for another to approve. */
export default function SecondApprovalsPage() {
  const [{ status }, update] = useUrlState({ status: 'pending' })
  const { page, limit, setPage } = usePage()
  const { me } = useSession()
  const filter = FILTERS.find((option) => option === status) ?? 'pending'
  const approvals = useSecondApprovals(filter === 'all' ? '' : filter, page, limit)
  const people = usePayoutOwners(
    (approvals.data?.items ?? []).flatMap((row) =>
      row.subject_user_id ? [row.subject_user_id] : [],
    ),
  )
  const now = useNow(30_000)
  const statusId = useId()
  const whose = (row: SecondApproval) =>
    row.subject_user_id
      ? (people.get(row.subject_user_id)?.full_name ?? 'Name not shown to you')
      : null

  const columns: ColumnDef<SecondApproval, unknown>[] = [
    {
      header: 'Asked',
      cell: ({ row }) => (
        <div className="whitespace-nowrap">
          <p>{formatRelative(row.original.created_at, now)}</p>
          <p className="text-xs text-muted-foreground">
            {row.original.requested_by === me.id ? 'by you' : 'by another admin'},{' '}
            {formatDateTime(row.original.created_at)}
          </p>
        </div>
      ),
    },
    {
      header: 'What',
      cell: ({ row }) => (
        <div>
          <p className="font-medium">{what(row.original)}</p>
          {row.original.reason ? (
            <p className="text-xs text-muted-foreground">“{row.original.reason}”</p>
          ) : null}
          {row.original.withdrawal_id ? (
            <Link
              className="link-inline text-xs"
              to={`/payouts?status=all&payout=${row.original.withdrawal_id}`}
            >
              See the payout
            </Link>
          ) : null}
        </div>
      ),
    },
    { header: 'Whose', cell: ({ row }) => whose(row.original) ?? 'The platform' },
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
        row.original.status === 'pending' ? (
          <Decide approval={row.original} whose={whose(row.original)} />
        ) : row.original.decided_at ? (
          formatDateTime(row.original.decided_at)
        ) : null,
    },
  ]

  return (
    <>
      <PageHeader
        title="Second approvals"
        description="Payouts and wallet changes of GH₵1,000 or more, and changes to the fees, need two admins. One asks; a different one approves here."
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
        rows={approvals.data?.items}
        total={approvals.data?.total}
        getRowId={(row) => row.id}
        caption="Second approvals"
        isPending={approvals.isPending}
        isError={approvals.isError}
        error={approvals.error}
        onRetry={() => void approvals.refetch()}
        isFetching={approvals.isFetching && !approvals.isPending}
        page={page}
        pageSize={limit}
        onPageChange={setPage}
        empty={
          <EmptyState
            icon={UserCheck}
            title={filter === 'pending' ? 'Nothing waits for a second admin' : 'Nothing here'}
            description="Large money actions and fee changes wait here until another admin agrees."
          />
        }
      />
    </>
  )
}

import { type ColumnDef } from '@tanstack/react-table'
import { Inbox } from 'lucide-react'
import { useId } from 'react'
import { Link, useNavigate } from 'react-router'

import { DataTable } from '@/components/data-table/DataTable'
import { EmptyState } from '@/components/feedback/states'
import { PageHeader } from '@/components/layout/PageHeader'
import { StatusBadge } from '@/components/status/StatusBadge'
import { Label } from '@/components/ui/label'
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select'
import { formatDateTime, formatRelative, maskEmail, maskPhone } from '@/lib/format'
import { usePage, useUrlState } from '@/lib/url-state'
import { useNow } from '@/lib/use-now'

import { useEnquiries, type Enquiry, type EnquiryKind } from './api'
import { ENQUIRY_KIND, ENQUIRY_STATUS, ENQUIRY_STATUSES, gist } from './labels'

const ANY = 'any'

function FilterSelect({
  label,
  value,
  onChange,
  options,
}: {
  label: string
  value: string
  onChange: (value: string) => void
  options: { value: string; label: string }[]
}) {
  const id = useId()
  return (
    <div className="grid gap-1.5">
      <Label htmlFor={id}>{label}</Label>
      <Select value={value} onValueChange={onChange}>
        <SelectTrigger id={id}>
          <SelectValue />
        </SelectTrigger>
        <SelectContent>
          {options.map((option) => (
            <SelectItem key={option.value} value={option.value}>
              {option.label}
            </SelectItem>
          ))}
        </SelectContent>
      </Select>
    </div>
  )
}

/** What people sent from the public website's forms, newest first. */
export function EnquiriesList() {
  const navigate = useNavigate()
  const [filters, update] = useUrlState({ status: 'new', kind: '' })
  const { page, limit, setPage } = usePage()
  const query = { kind: filters.kind, status: filters.status === ANY ? '' : filters.status }
  const enquiries = useEnquiries(query, page, limit)
  const now = useNow(30_000)

  const columns: ColumnDef<Enquiry, unknown>[] = [
    {
      header: 'Received',
      cell: ({ row }) => (
        <div className="whitespace-nowrap">
          <p>{formatRelative(row.original.created_at, now)}</p>
          <p className="text-xs text-muted-foreground">{formatDateTime(row.original.created_at)}</p>
        </div>
      ),
    },
    {
      header: 'From',
      cell: ({ row }) => (
        <div className="min-w-36">
          <Link
            to={`/enquiries/${row.original.id}`}
            className="font-medium hover:underline"
            onClick={(event) => event.stopPropagation()}
          >
            {row.original.full_name}
          </Link>
          <p className="figure text-xs text-muted-foreground">
            {row.original.phone_number
              ? maskPhone(row.original.phone_number)
              : maskEmail(row.original.email)}
          </p>
        </div>
      ),
    },
    {
      header: 'About',
      cell: ({ row }) => (
        <div className="max-w-md min-w-48">
          <p className="text-xs font-medium text-muted-foreground">
            {ENQUIRY_KIND[row.original.kind]}
          </p>
          <p className="truncate">{gist(row.original)}</p>
        </div>
      ),
    },
    {
      header: 'Status',
      cell: ({ row }) => {
        const style = ENQUIRY_STATUS[row.original.status]
        return <StatusBadge tone={style.tone} label={style.label} icon={style.icon} />
      },
    },
  ]

  return (
    <>
      <PageHeader
        title="Enquiries"
        description="Questions, vehicle owners and city requests from the public website’s forms. Reply by phone or email, then close them."
      />
      <div
        className="mb-4 grid gap-3 sm:grid-cols-2 lg:grid-cols-4"
        role="group"
        aria-label="Filters"
      >
        <FilterSelect
          label="Status"
          value={filters.status}
          onChange={(status) => update({ status })}
          options={[
            ...ENQUIRY_STATUSES.map((value) => ({ value, label: ENQUIRY_STATUS[value].label })),
            { value: ANY, label: 'Any status' },
          ]}
        />
        <FilterSelect
          label="Kind"
          value={filters.kind || ANY}
          onChange={(kind) => update({ kind: kind === ANY ? null : kind })}
          options={[
            { value: ANY, label: 'Any kind' },
            ...(Object.keys(ENQUIRY_KIND) as EnquiryKind[]).map((value) => ({
              value,
              label: ENQUIRY_KIND[value],
            })),
          ]}
        />
      </div>
      <DataTable
        columns={columns}
        rows={enquiries.data?.items}
        total={enquiries.data?.total}
        getRowId={(row) => row.id}
        caption="Enquiries"
        isPending={enquiries.isPending}
        isError={enquiries.isError}
        error={enquiries.error}
        onRetry={() => void enquiries.refetch()}
        isFetching={enquiries.isFetching && !enquiries.isPending}
        page={page}
        pageSize={limit}
        onPageChange={setPage}
        onRowClick={(row) => navigate(`/enquiries/${row.id}`)}
        empty={
          <EmptyState
            icon={Inbox}
            title={filters.status === 'new' ? 'Nothing new' : 'No enquiries match'}
            description={
              filters.status === 'new'
                ? 'Every enquiry has been picked up.'
                : 'Try another status or kind.'
            }
          />
        }
      />
    </>
  )
}

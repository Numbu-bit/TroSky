import { ArrowLeft, Mail, Phone } from 'lucide-react'
import { useId, useState, type ReactNode } from 'react'
import { Link, useParams } from 'react-router'
import { toast } from 'sonner'

import { errorMessage, fieldErrors, isApiError } from '@/api/errors'
import { EmptyState, ErrorState, PageSkeleton } from '@/components/feedback/states'
import { PageHeader, Section } from '@/components/layout/PageHeader'
import { StatusBadge } from '@/components/status/StatusBadge'
import { Button } from '@/components/ui/button'
import { Label } from '@/components/ui/label'
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select'
import { Textarea } from '@/components/ui/textarea'
import { formatDateTime, formatPhone } from '@/lib/format'

import { useEnquiry, useUpdateEnquiry, type Enquiry, type EnquiryStatus } from './api'
import {
  ENQUIRY_KIND,
  ENQUIRY_STATUS,
  ENQUIRY_STATUSES,
  VEHICLE_ACCESS,
  VEHICLE_TYPE,
  vehicles,
} from './labels'

function Fact({ label, children }: { label: string; children: ReactNode }) {
  return (
    <div className="flex justify-between gap-3 py-1.5 text-sm">
      <dt className="text-muted-foreground">{label}</dt>
      <dd className="text-right">{children}</dd>
    </div>
  )
}

function Handling({ enquiry }: { enquiry: Enquiry }) {
  const update = useUpdateEnquiry(enquiry.id)
  const id = useId()
  const [status, setStatus] = useState<EnquiryStatus>(enquiry.status)
  const [notes, setNotes] = useState(enquiry.internal_notes ?? '')
  const [notesError, setNotesError] = useState<string | null>(null)
  const changed = status !== enquiry.status || notes !== (enquiry.internal_notes ?? '')

  async function save() {
    setNotesError(null)
    try {
      await update.mutateAsync({
        ...(status !== enquiry.status ? { status } : {}),
        ...(notes !== (enquiry.internal_notes ?? '') ? { internal_notes: notes } : {}),
      })
      toast.success(status === 'closed' ? 'Enquiry closed.' : 'Enquiry saved.')
    } catch (error) {
      const fields = fieldErrors(error)
      if (fields.internal_notes) setNotesError(fields.internal_notes)
      else toast.error(errorMessage(error))
    }
  }

  return (
    <Section title="Handling" description="For the team only. The person who wrote doesn’t see it.">
      <div className="space-y-4 rounded-lg border bg-card p-4">
        <div className="grid gap-1.5">
          <Label htmlFor={`${id}-status`}>Status</Label>
          <Select value={status} onValueChange={(value) => setStatus(value as EnquiryStatus)}>
            <SelectTrigger id={`${id}-status`} className="w-full">
              <SelectValue />
            </SelectTrigger>
            <SelectContent>
              {ENQUIRY_STATUSES.map((value) => (
                <SelectItem key={value} value={value}>
                  {ENQUIRY_STATUS[value].label}
                </SelectItem>
              ))}
            </SelectContent>
          </Select>
        </div>
        <div className="grid gap-1.5">
          <Label htmlFor={`${id}-notes`}>Notes</Label>
          <Textarea
            id={`${id}-notes`}
            rows={5}
            maxLength={4000}
            value={notes}
            placeholder="Who called back, what was agreed."
            aria-invalid={notesError ? true : undefined}
            aria-describedby={notesError ? `${id}-notes-error` : undefined}
            onChange={(event) => setNotes(event.target.value)}
          />
          {notesError ? (
            <p id={`${id}-notes-error`} className="text-sm text-danger-text">
              {notesError}
            </p>
          ) : null}
        </div>
        <Button onClick={() => void save()} disabled={!changed || update.isPending}>
          Save
        </Button>
        {enquiry.handled_at ? (
          <p className="text-xs text-muted-foreground">
            Last updated {formatDateTime(enquiry.handled_at)}.
          </p>
        ) : null}
      </div>
    </Section>
  )
}

/** One enquiry: who wrote, how to reach them, what they want, and where it stands. */
export function EnquiryPage() {
  const { enquiryId = '' } = useParams()
  const enquiry = useEnquiry(enquiryId)

  if (enquiry.isPending) return <PageSkeleton />
  if (enquiry.isError || !enquiry.data) {
    return (
      <>
        <BackLink />
        {isApiError(enquiry.error, 404) ? (
          <EmptyState title="Enquiry not found" description="Check the link." />
        ) : (
          <ErrorState error={enquiry.error} onRetry={() => void enquiry.refetch()} />
        )}
      </>
    )
  }

  const data = enquiry.data
  const style = ENQUIRY_STATUS[data.status]

  return (
    <>
      <BackLink />
      <PageHeader
        title={data.full_name}
        description={`${ENQUIRY_KIND[data.kind]} · ${data.reference} · received ${formatDateTime(data.created_at)}`}
        actions={<StatusBadge tone={style.tone} label={style.label} icon={style.icon} />}
      />
      <div className="grid gap-6 lg:grid-cols-5">
        <div className="space-y-6 lg:col-span-3">
          <Section title="How to reply">
            <div className="flex flex-wrap gap-2">
              {data.phone_number ? (
                <Button asChild variant="outline">
                  <a href={`tel:${data.phone_number}`}>
                    <Phone aria-hidden /> {formatPhone(data.phone_number)}
                  </a>
                </Button>
              ) : null}
              {data.email ? (
                <Button asChild variant="outline">
                  <a
                    href={`mailto:${data.email}?subject=${encodeURIComponent(`TroSky ${data.reference}`)}`}
                  >
                    <Mail aria-hidden /> {data.email}
                  </a>
                </Button>
              ) : null}
            </div>
          </Section>
          {data.message ? (
            <Section title="Message">
              <p className="rounded-lg border bg-card p-4 text-sm whitespace-pre-wrap">
                {data.message}
              </p>
            </Section>
          ) : null}
          <Section title="Details">
            <dl className="divide-y rounded-lg border bg-card px-4">
              <Fact label="Kind">{ENQUIRY_KIND[data.kind]}</Fact>
              {data.kind === 'city_request' ? <Fact label="City">{data.city}</Fact> : null}
              {data.kind === 'partner' ? (
                <>
                  <Fact label="Vehicles">{vehicles(data)}</Fact>
                  <Fact label="Area">{data.area}</Fact>
                </>
              ) : null}
              {data.kind === 'driver' ? (
                <>
                  <Fact label="Where they drive">{data.area}</Fact>
                  <Fact label="Has a vehicle">
                    {data.vehicle_access ? VEHICLE_ACCESS[data.vehicle_access] : 'Not asked'}
                  </Fact>
                  <Fact label="What they drive">
                    {data.vehicle_types.length
                      ? data.vehicle_types.map((type) => VEHICLE_TYPE[type] ?? type).join(', ')
                      : 'Not given'}
                  </Fact>
                </>
              ) : null}
              <Fact label="Reference">
                <span className="font-mono text-xs">{data.reference}</span>
              </Fact>
              {data.source_page ? (
                <Fact label="Sent from">
                  <span className="font-mono text-xs">{data.source_page}</span>
                </Fact>
              ) : null}
              <Fact label="Agreed to be contacted">{formatDateTime(data.consented_at)}</Fact>
            </dl>
          </Section>
        </div>
        <div className="lg:col-span-2">
          <Handling
            // A fresh form when the saved enquiry changes.
            key={`${data.status}-${data.handled_at ?? ''}`}
            enquiry={data}
          />
        </div>
      </div>
    </>
  )
}

function BackLink() {
  return (
    <Button asChild variant="ghost" size="sm" className="mb-2 -ml-2">
      <Link to="/enquiries">
        <ArrowLeft aria-hidden /> Enquiries
      </Link>
    </Button>
  )
}

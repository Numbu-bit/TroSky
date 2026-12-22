import { Check, ImageOff, RotateCw, TriangleAlert, X } from 'lucide-react'
import { useState, type ReactNode } from 'react'
import { Link } from 'react-router'
import { toast } from 'sonner'

import type { Schemas } from '@/api/types'
import { useSession } from '@/app/auth/auth-context'
import { ConfirmButton } from '@/components/confirm/ConfirmButton'
import { ConfirmFacts } from '@/components/confirm/ConfirmDialog'
import { EmptyState, ErrorState } from '@/components/feedback/states'
import { StatusBadge, type Tone } from '@/components/status/StatusBadge'
import { PhoneReveal } from '@/components/PhoneReveal'
import { Button } from '@/components/ui/button'
import { Skeleton } from '@/components/ui/skeleton'
import { formatAge, formatDate, formatDateTime } from '@/lib/format'
import { useNow } from '@/lib/use-now'
import { cn } from '@/lib/utils'

import { useCardRequest, useReviewCard } from './api'
import { Checklist } from './Checklist'
import { Facts } from './DocumentList'

type Request = Schemas['GhanaCardRequestDetailResponse']

/** What the reviewer confirms before verifying. Kept on this screen only. */
const CHECKS = [
  { id: 'genuine', label: 'The photo shows a real Ghana Card, and it is readable and in date.' },
  { id: 'number', label: 'The number on the card is the card number shown here.' },
  { id: 'name', label: 'The name on the card is the name on the account.' },
  { id: 'face', label: 'The selfie is the person on the card.' },
]

const STATUS: Record<Request['status'], { tone: Tone; label: string }> = {
  pending: { tone: 'warning', label: 'To check' },
  approved: { tone: 'success', label: 'Verified' },
  rejected: { tone: 'danger', label: 'Rejected' },
}

/**
 * One photo, as large as its column and turned if it was taken sideways.
 * There is no "open in a new tab": the link would stay in the browser's
 * history, and anyone can open it while it lasts.
 */
function Photo({
  url,
  label,
  alt,
  reloading,
  onReload,
}: {
  url: string | null
  label: string
  alt: string
  reloading: boolean
  onReload: () => Promise<unknown>
}) {
  const [turns, setTurns] = useState(0)
  const [large, setLarge] = useState(false)
  const [broken, setBroken] = useState<string | null>(null)
  const failed = url !== null && broken === url
  return (
    <figure className="space-y-2">
      <figcaption className="flex items-center gap-1 text-sm font-medium">
        <span className="mr-auto">{label}</span>
        <Button
          size="sm"
          variant="ghost"
          onClick={() => setLarge((value) => !value)}
          aria-pressed={large}
          aria-label={`Enlarge: ${label}`}
          disabled={!url || failed}
        >
          {large ? 'Fit' : 'Enlarge'}
        </Button>
        <Button
          size="icon"
          variant="outline"
          className="size-8"
          onClick={() => setTurns((value) => (value + 1) % 4)}
          aria-label={`Rotate a quarter turn: ${label}`}
          disabled={!url || failed}
        >
          <RotateCw aria-hidden />
        </Button>
      </figcaption>
      <div className="h-80 overflow-auto rounded-lg border bg-muted/40">
        {url && !failed ? (
          <div
            className={cn(
              'flex items-center justify-center p-2',
              large ? 'min-h-full min-w-full' : 'size-full',
            )}
          >
            <img
              src={url}
              alt={alt}
              className={cn(
                'transition-transform duration-150',
                large ? 'max-w-none' : 'max-h-full max-w-full object-contain',
              )}
              style={{
                transform: `rotate(${turns * 90}deg)`,
                width: large ? '200%' : undefined,
              }}
              draggable={false}
              referrerPolicy="no-referrer"
              onError={() => setBroken(url)}
            />
          </div>
        ) : (
          <div className="flex h-full flex-col items-center justify-center gap-3 p-4 text-center text-sm text-muted-foreground">
            <ImageOff className="size-5" aria-hidden />
            {failed ? (
              <>
                <p>This photo didn’t load. Its link works for 5 minutes.</p>
                <Button
                  size="sm"
                  variant="outline"
                  disabled={reloading}
                  onClick={() => void onReload().then(() => setBroken(null))}
                >
                  Get a new link
                </Button>
              </>
            ) : (
              <p>This photo has been deleted.</p>
            )}
          </div>
        )}
      </div>
    </figure>
  )
}

function Decisions({
  request,
  name,
  onDecided,
}: {
  request: Request
  name: string
  onDecided: () => void
}) {
  const { me } = useSession()
  const [checked, setChecked] = useState<Set<string>>(new Set())
  const review = useReviewCard()
  const facts: [string, ReactNode][] = [
    ['Card', request.card_number],
    ['Phone', <PhoneReveal phone={request.phone_number} />],
  ]

  if (request.user_id === me.id) {
    return (
      <p className="rounded-md bg-warning-soft p-3 text-sm text-warning-text">
        This is your own card. Someone else on the team has to check it.
      </p>
    )
  }

  const ready = checked.size === CHECKS.length && !request.verifies_another_account
  return (
    <div className="space-y-4">
      <Checklist items={CHECKS} checked={checked} onChange={setChecked} />
      <div className="flex flex-wrap gap-2">
        <ConfirmButton
          label="Verify"
          icon={Check}
          disabled={!ready}
          title={`Verify ${name}?`}
          description="Their profile shows the verified badge, and they are told."
          details={<ConfirmFacts rows={facts} />}
          confirmLabel="Verify"
          onConfirm={async () => {
            await review.mutateAsync({ id: request.id, decision: 'approved' })
            toast.success(`${name} is verified.`)
            onDecided()
          }}
        />
        <ConfirmButton
          label="Reject"
          icon={X}
          variant="outline"
          title={`Reject ${name}’s card?`}
          description="Both photos are deleted now and can’t be brought back. They are told why, and can send the card again."
          details={<ConfirmFacts rows={facts} />}
          confirmLabel="Reject"
          destructive
          reason={{
            label: 'Reason (they see it)',
            required: true,
            minLength: 5,
            maxLength: 500,
            placeholder: 'e.g. The card is too blurred to read. Take the photo in daylight.',
          }}
          onConfirm={async (reason) => {
            await review.mutateAsync({ id: request.id, decision: 'rejected', reason })
            toast.success(`${name}’s card was rejected.`)
            onDecided()
          }}
        />
      </div>
      {ready ? null : (
        <p className="text-xs text-muted-foreground">
          {request.verifies_another_account
            ? 'A card can verify only one account, so this one can only be rejected.'
            : 'Tick every check to verify.'}
        </p>
      )}
    </div>
  )
}

/** One Ghana Card: its photos side by side, what to compare, and the decision. */
export function CardReview({ id, onDecided }: { id: string; onDecided: () => void }) {
  const { can } = useSession()
  const card = useCardRequest(id)
  const now = useNow(60_000)
  if (card.isPending) {
    return (
      <div className="space-y-4">
        <Skeleton className="h-8 w-64" />
        <Skeleton className="h-96" />
      </div>
    )
  }
  if (card.isError) return <ErrorState error={card.error} onRetry={() => void card.refetch()} />

  const data = card.data
  const name = data.full_name ?? 'Unnamed account'
  const waiting = data.status === 'pending'
  const facts: [string, ReactNode][] = [
    ['Name', name],
    ['Card number', <span className="figure">{data.card_number}</span>],
    ['Phone', <PhoneReveal phone={data.phone_number} />],
    ['Account since', formatDate(data.account_created_at)],
    ['Times sent', data.tries],
    ...(data.reviewed_at
      ? ([
          ['Decided', formatDateTime(data.reviewed_at)],
          ['By', data.reviewer_name ?? 'Someone no longer on the team'],
        ] as [string, ReactNode][])
      : []),
    ...(data.rejection_reason
      ? ([['Reason', data.rejection_reason]] as [string, ReactNode][])
      : []),
  ]

  return (
    <article className="space-y-5" aria-label={`Ghana Card: ${name}`}>
      <header className="space-y-1">
        <h2 className="text-xl font-semibold">{name}</h2>
        <div className="text-sm text-muted-foreground">
          Sent {formatDate(data.submitted_at)}
          {waiting ? ` · waiting ${formatAge(data.submitted_at, now)}` : ''} ·{' '}
          <StatusBadge {...STATUS[data.status]} />
        </div>
      </header>
      {waiting && data.verifies_another_account ? (
        <p
          role="alert"
          className="flex items-start gap-2 rounded-md bg-danger-soft p-3 text-sm text-danger-text"
        >
          <TriangleAlert className="mt-0.5 size-4 shrink-0" aria-hidden />
          This card already verifies another account. Someone may be using a card that isn’t theirs,
          or opening a second account.
        </p>
      ) : null}
      <div className="grid gap-6 xl:grid-cols-5">
        <div className="xl:col-span-3">
          {data.photos ? (
            <div className="grid gap-4 sm:grid-cols-2">
              <Photo
                url={data.photos.card_front_url}
                label="Card"
                alt={`Ghana Card sent by ${name}`}
                reloading={card.isFetching}
                onReload={() => card.refetch()}
              />
              <Photo
                url={data.photos.selfie_url}
                label="Selfie"
                alt={`Selfie sent by ${name}`}
                reloading={card.isFetching}
                onReload={() => card.refetch()}
              />
            </div>
          ) : (
            <EmptyState
              icon={ImageOff}
              title="The photos have been deleted"
              description="Photos are deleted when a card is rejected, and when an account is closed."
            />
          )}
        </div>
        <div className="space-y-6 xl:col-span-2">
          <div className="space-y-2">
            <Facts rows={facts} />
            {can('users:manage', 'users:suspend') ? (
              <Link className="link-inline text-sm" to={`/accounts/${data.user_id}`}>
                Open the account
              </Link>
            ) : null}
          </div>
          {waiting ? (
            <Decisions request={data} name={name} onDecided={onDecided} />
          ) : (
            <p className="text-sm text-muted-foreground">
              This card has been decided: nothing to do.
            </p>
          )}
        </div>
      </div>
    </article>
  )
}

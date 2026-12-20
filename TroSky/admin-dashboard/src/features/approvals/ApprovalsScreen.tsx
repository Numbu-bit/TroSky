import { ArrowLeft, BadgeCheck, Bus, IdCard, UserRound, type LucideIcon } from 'lucide-react'
import { Link } from 'react-router'

import { useSession } from '@/app/auth/auth-context'
import { EmptyState, QueryState, TableSkeleton } from '@/components/feedback/states'
import { PageHeader } from '@/components/layout/PageHeader'
import { ScreenTabs } from '@/components/layout/ScreenTabs'
import { Button } from '@/components/ui/button'
import { formatAge, humanize } from '@/lib/format'
import { useUrlState } from '@/lib/url-state'
import type { Permission } from '@/lib/permissions'
import { useMediaQuery } from '@/lib/use-media-query'
import { useNow } from '@/lib/use-now'
import { cn } from '@/lib/utils'

import { usePendingCards, usePendingDrivers, usePendingVehicles, type ApprovalQueue } from './api'
import { CardReview } from './CardReview'
import { Review } from './Review'

interface QueueItem {
  id: string
  title: string
  detail: string
  createdAt: string
}

const DAY = 86_400_000

const QUEUES: Record<
  ApprovalQueue,
  {
    permission: Permission
    tab: string
    list: string
    icon: LucideIcon
    purpose: string
    empty: string
  }
> = {
  drivers: {
    permission: 'drivers:approve',
    tab: 'Drivers',
    list: 'Drivers waiting',
    icon: UserRound,
    purpose: 'Only approved drivers can be put on trips.',
    empty: 'Every driver application has been decided.',
  },
  vehicles: {
    permission: 'vehicles:approve',
    tab: 'Vehicles',
    list: 'Vehicles waiting',
    icon: Bus,
    purpose: 'Only approved vehicles can be put on trips.',
    empty: 'Every vehicle application has been decided.',
  },
  cards: {
    permission: 'identity:verify',
    tab: 'Ghana Cards',
    list: 'Ghana Cards waiting',
    icon: IdCard,
    purpose:
      'People can send their Ghana Card for a verified badge. It’s optional. Opening one is recorded.',
    empty: 'Every Ghana Card sent has been checked.',
  },
}
const ORDER = ['drivers', 'vehicles', 'cards'] as const

function ageTone(createdAt: string, now: number) {
  const days = (now - Date.parse(createdAt)) / DAY
  return days >= 5 ? 'text-danger-text' : days >= 2 ? 'text-warning-text' : 'text-muted-foreground'
}

function Queue({
  kind,
  items,
  selected,
}: {
  kind: ApprovalQueue
  items: QueueItem[]
  selected: string
}) {
  const now = useNow(60_000)
  const { icon: Icon, list } = QUEUES[kind]
  return (
    <ol className="space-y-1" aria-label={list}>
      {items.map((item, position) => {
        const active = item.id === selected
        return (
          <li key={item.id}>
            <Link
              to={`?queue=${kind}&id=${item.id}`}
              aria-current={active ? 'true' : undefined}
              className={cn(
                'flex items-center gap-3 rounded-lg border bg-card px-3 py-2 text-sm transition-colors hover:bg-muted',
                active && 'border-brand ring-2 ring-brand/30',
              )}
            >
              <span className="figure w-5 shrink-0 text-xs text-muted-foreground">
                {position + 1}
              </span>
              <Icon className="size-4 shrink-0 text-muted-foreground" aria-hidden />
              <span className="min-w-0 flex-1">
                <span className="block truncate font-medium">{item.title}</span>
                <span className="block truncate text-xs text-muted-foreground">{item.detail}</span>
              </span>
              <span className={cn('figure shrink-0 text-xs', ageTone(item.createdAt, now))}>
                {formatAge(item.createdAt, now)}
              </span>
            </Link>
          </li>
        )
      })}
    </ol>
  )
}

/**
 * Drivers, vehicles and Ghana Cards waiting for a decision, oldest first.
 * Each review shows the documents beside a checklist; after a decision the
 * next one opens. On narrow screens the queue and the review take turns.
 */
export default function ApprovalsScreen() {
  const { can } = useSession()
  const kinds = ORDER.filter((kind) => can(QUEUES[kind].permission))
  const [{ queue, id }, update] = useUrlState({ queue: kinds[0] ?? 'drivers', id: '' })
  const kind: ApprovalQueue = (kinds as readonly string[]).includes(queue)
    ? (queue as ApprovalQueue)
    : (kinds[0] ?? 'drivers')
  const wide = useMediaQuery('(min-width: 1024px)')
  const drivers = usePendingDrivers(kinds.includes('drivers'))
  const vehicles = usePendingVehicles(kinds.includes('vehicles'))
  const cards = usePendingCards(kinds.includes('cards'))
  const lists = { drivers, vehicles, cards }

  const rows: Record<ApprovalQueue, QueueItem[]> = {
    drivers: (drivers.data?.items ?? []).map((driver) => ({
      id: driver.id,
      title: driver.full_name ?? 'Unnamed applicant',
      detail: `Licence ${driver.license_number}`,
      createdAt: driver.created_at,
    })),
    vehicles: (vehicles.data?.items ?? []).map((vehicle) => ({
      id: vehicle.id,
      title: vehicle.registration_number,
      detail: [
        [vehicle.make, vehicle.model].filter(Boolean).join(' ') || humanize(vehicle.vehicle_type),
        `${vehicle.capacity} seats`,
      ].join(' · '),
      createdAt: vehicle.created_at,
    })),
    cards: (cards.data?.items ?? []).map((card) => ({
      id: card.id,
      title: card.full_name ?? 'Unnamed account',
      detail: card.card_number,
      createdAt: card.submitted_at,
    })),
  }
  const items = rows[kind]
  const list = lists[kind]
  const queueState = {
    data: list.data ? { total: list.data.total, shown: list.data.items.length } : undefined,
    isPending: list.isPending,
    isError: list.isError,
    error: list.error,
    refetch: list.refetch,
  }
  // On a wide screen the oldest opens by itself; on a phone the queue shows
  // first. A Ghana Card waits to be chosen: opening one shows someone's ID and
  // is recorded as a look at it.
  const selected = id || (wide && kind !== 'cards' ? (items[0]?.id ?? '') : '')

  function next() {
    const position = items.findIndex((item) => item.id === selected)
    const following = items[position + 1] ?? items[position - 1]
    update({ queue: kind, id: following && following.id !== selected ? following.id : null })
  }

  const review =
    kind === 'cards' ? (
      <CardReview key={selected} id={selected} onDecided={next} />
    ) : (
      <Review kind={kind} id={selected} onDecided={next} />
    )

  const queuePane = (
    <QueryState
      query={queueState}
      skeleton={<TableSkeleton rows={5} columns={2} />}
      isEmpty={(page) => page.shown === 0}
      empty={
        <EmptyState icon={BadgeCheck} title="Nothing waiting" description={QUEUES[kind].empty} />
      }
    >
      {(page) => (
        <>
          <Queue kind={kind} items={items} selected={selected} />
          {page.total > page.shown ? (
            <p className="mt-2 text-xs text-muted-foreground">
              Showing the oldest {page.shown} of {page.total}.
            </p>
          ) : null}
        </>
      )}
    </QueryState>
  )

  return (
    <>
      <PageHeader title="Approvals" description={`${QUEUES[kind].purpose} Oldest first.`} />
      <ScreenTabs
        label="Queues"
        tabs={kinds.map((option) => ({
          to: `?queue=${option}`,
          label: QUEUES[option].tab,
          count: lists[option].data?.total,
          active: option === kind,
        }))}
      />
      {wide ? (
        <div className="grid grid-cols-[18rem_1fr] gap-6">
          <div>{queuePane}</div>
          <div>
            {selected ? (
              review
            ) : queueState.data?.shown === 0 ? null : (
              <EmptyState title={kind === 'cards' ? 'Choose a card' : 'Choose an application'} />
            )}
          </div>
        </div>
      ) : selected ? (
        <div className="space-y-3">
          <Button variant="ghost" size="sm" className="-ml-2" onClick={() => update({ id: null })}>
            <ArrowLeft aria-hidden /> Back to the queue
          </Button>
          {review}
        </div>
      ) : (
        queuePane
      )}
    </>
  )
}

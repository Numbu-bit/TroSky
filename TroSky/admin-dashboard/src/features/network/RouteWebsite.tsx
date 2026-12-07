import { useId, useState } from 'react'
import { Link } from 'react-router'
import { toast } from 'sonner'

import { errorMessage } from '@/api/errors'
import type { Schemas } from '@/api/types'
import { ErrorState } from '@/components/feedback/states'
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
import { Skeleton } from '@/components/ui/skeleton'
import { Switch } from '@/components/ui/switch'

import { useCities, useRouteWebsite, useSetRouteWebsite } from './api'

const NO_CITY = 'none'

type Listing = Schemas['RouteWebsiteResponse']
type City = Schemas['CityResponse']

/** Why a route isn't on the website, or that it is. */
function standing(listing: Listing, city: City | undefined, active: boolean) {
  if (listing.is_public) return { tone: 'success' as const, label: 'On the website' }
  const reason = !active
    ? 'the route is retired'
    : !listing.published
      ? 'it isn’t published'
      : !city
        ? 'it has no city'
        : `${city.name} isn’t published yet`
  return { tone: 'neutral' as const, label: `Not on the website: ${reason}` }
}

function ListingForm({
  routeId,
  listing,
  cities,
  active,
}: {
  routeId: string
  listing: Listing
  cities: City[]
  active: boolean
}) {
  const save = useSetRouteWebsite(routeId)
  const id = useId()
  const [cityId, setCityId] = useState(listing.city_id ?? NO_CITY)
  const [published, setPublished] = useState(listing.published)
  const [problem, setProblem] = useState<string | null>(null)
  const changed = cityId !== (listing.city_id ?? NO_CITY) || published !== listing.published

  async function submit() {
    if (published && cityId === NO_CITY) {
      setProblem('Choose the city to list it under first.')
      return
    }
    setProblem(null)
    try {
      const saved = await save.mutateAsync({
        city_id: cityId === NO_CITY ? null : cityId,
        published,
      })
      toast.success(
        saved.is_public
          ? 'Saved. The route reaches the website within about five minutes.'
          : 'Saved. The route isn’t on the website.',
      )
    } catch (error) {
      toast.error(errorMessage(error))
    }
  }

  return (
    <div className="space-y-4">
      <div className="grid gap-1.5">
        <Label htmlFor={`${id}-city`}>Listed under</Label>
        <Select
          value={cityId}
          onValueChange={(value) => {
            setCityId(value)
            setProblem(null)
          }}
        >
          <SelectTrigger id={`${id}-city`} className="w-full">
            <SelectValue />
          </SelectTrigger>
          <SelectContent>
            <SelectItem value={NO_CITY}>No city</SelectItem>
            {cities.map((city) => (
              <SelectItem key={city.id} value={city.id}>
                {city.name}
                {city.published ? '' : ' (hidden)'}
              </SelectItem>
            ))}
          </SelectContent>
        </Select>
      </div>
      <div className="flex items-center justify-between gap-3">
        <Label htmlFor={`${id}-published`}>Published</Label>
        <Switch
          id={`${id}-published`}
          checked={published}
          disabled={!active && !published}
          aria-describedby={problem ? `${id}-problem` : undefined}
          onCheckedChange={(checked) => {
            setPublished(checked)
            setProblem(null)
          }}
        />
      </div>
      {problem ? (
        <p id={`${id}-problem`} className="text-sm text-danger-text">
          {problem}
        </p>
      ) : null}
      <Button onClick={() => void submit()} disabled={!changed || save.isPending}>
        Save
      </Button>
    </div>
  )
}

/** Whether the public website shows this route, under which city, and at what address. */
export function RouteWebsite({
  routeId,
  active,
  manages,
}: {
  routeId: string
  active: boolean
  manages: boolean
}) {
  const listing = useRouteWebsite(routeId)
  const cities = useCities()

  if (listing.isPending || cities.isPending) return <Skeleton className="h-40" />
  if (listing.isError || cities.isError) {
    const failed = listing.isError ? listing : cities
    return <ErrorState error={failed.error} onRetry={() => void failed.refetch()} />
  }

  const data = listing.data
  const city = cities.data.find((candidate) => candidate.id === data.city_id)
  const { tone, label } = standing(data, city, active)

  return (
    <div className="space-y-4 rounded-lg border bg-card p-4">
      <StatusBadge tone={tone} label={label} />
      {data.url_path ? (
        <p className="text-sm">
          Page: <span className="font-mono text-xs">{data.url_path}</span>
        </p>
      ) : null}
      {manages ? (
        <ListingForm
          // A fresh form when the saved listing changes (another tab, a refetch).
          key={`${data.city_id ?? NO_CITY}-${String(data.published)}`}
          routeId={routeId}
          listing={data}
          cities={cities.data}
          active={active}
        />
      ) : null}
      {cities.data.length === 0 ? (
        <p className="text-xs text-muted-foreground">
          No cities yet. Add one under{' '}
          <Link to="/network/website" className="underline">
            Network, Website
          </Link>
          .
        </p>
      ) : null}
    </div>
  )
}

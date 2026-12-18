import { zodResolver } from '@hookform/resolvers/zod'
import { type ColumnDef } from '@tanstack/react-table'
import { Eye, EyeOff, Globe, Pencil, Plus } from 'lucide-react'
import { useId, useState } from 'react'
import { useForm } from 'react-hook-form'
import { toast } from 'sonner'
import { z } from 'zod'

import { errorMessage, fieldErrors, isApiError } from '@/api/errors'
import type { Schemas } from '@/api/types'
import { ConfirmButton } from '@/components/confirm/ConfirmButton'
import { DataTable } from '@/components/data-table/DataTable'
import { EmptyState } from '@/components/feedback/states'
import { StatusBadge } from '@/components/status/StatusBadge'
import { Button } from '@/components/ui/button'
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from '@/components/ui/dialog'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { formatNumber } from '@/lib/format'

import { useCities, useCreateCity, useUpdateCity } from './api'

type City = Schemas['CityResponse']

const citySchema = z.object({
  name: z.string().trim().min(2, 'At least 2 characters.').max(80, 'At most 80 characters.'),
  region: z.string().trim().min(2, 'At least 2 characters.').max(80, 'At most 80 characters.'),
})

type CityInput = z.input<typeof citySchema>

function CityForm({ city, onDone }: { city: City | null; onDone: () => void }) {
  const create = useCreateCity()
  const update = useUpdateCity()
  const id = useId()
  const form = useForm<CityInput>({
    resolver: zodResolver(citySchema),
    defaultValues: { name: city?.name ?? '', region: city?.region ?? '' },
  })
  const { errors, isSubmitting } = form.formState

  const submit = form.handleSubmit(async (values) => {
    try {
      if (city) {
        await update.mutateAsync({ id: city.id, name: values.name, region: values.region })
        toast.success(`${values.name} saved.`)
      } else {
        await create.mutateAsync({ name: values.name, region: values.region, published: false })
        toast.success(`${values.name} added. It stays off the website until you publish it.`)
      }
      onDone()
    } catch (error) {
      if (isApiError(error, 409)) {
        form.setError('name', { message: errorMessage(error) })
        return
      }
      const fields = fieldErrors(error)
      if (fields.name) form.setError('name', { message: fields.name })
      else if (fields.region) form.setError('region', { message: fields.region })
      else toast.error(errorMessage(error))
    }
  })

  const input = (name: keyof CityInput, label: string, hint?: string) => (
    <div className="grid gap-1.5">
      <Label htmlFor={`${id}-${name}`}>{label}</Label>
      <Input
        id={`${id}-${name}`}
        aria-invalid={errors[name] ? true : undefined}
        aria-describedby={errors[name] ? `${id}-${name}-error` : undefined}
        placeholder={hint}
        {...form.register(name)}
      />
      {errors[name] ? (
        <p id={`${id}-${name}-error`} className="text-sm text-danger-text">
          {errors[name].message}
        </p>
      ) : null}
    </div>
  )

  return (
    <>
      <form id={`${id}-form`} className="space-y-4" onSubmit={submit} noValidate>
        {input('name', 'Name', 'Kumasi')}
        {input('region', 'Region', 'Ashanti')}
      </form>
      <DialogFooter>
        <Button type="submit" form={`${id}-form`} disabled={isSubmitting}>
          {city ? 'Save city' : 'Add city'}
        </Button>
      </DialogFooter>
    </>
  )
}

function PublishButton({ city }: { city: City }) {
  const update = useUpdateCity()
  const routes = `${formatNumber(city.route_count)} route${city.route_count === 1 ? '' : 's'}`
  return city.published ? (
    <ConfirmButton
      label="Hide"
      icon={EyeOff}
      variant="outline"
      size="sm"
      title={`Take ${city.name} off the website?`}
      description={`Its page and its ${routes} leave the website within about five minutes. Nothing is deleted: publish it again to bring them back.`}
      confirmLabel="Hide city"
      onConfirm={async () => {
        await update.mutateAsync({ id: city.id, published: false })
        toast.success(`${city.name} is off the website.`)
      }}
    />
  ) : (
    <ConfirmButton
      label="Publish"
      icon={Eye}
      variant="outline"
      size="sm"
      title={`Publish ${city.name}?`}
      description={`Its page goes on the website within about five minutes, with the published routes of the ${routes} listed under it.`}
      confirmLabel="Publish city"
      onConfirm={async () => {
        await update.mutateAsync({ id: city.id, published: true })
        toast.success(`${city.name} is on the website.`)
      }}
    />
  )
}

/** The cities the public website lists routes under: add, rename, publish and hide. */
export function CitiesPanel() {
  const cities = useCities()
  const [editing, setEditing] = useState<City | 'new' | null>(null)

  const columns: ColumnDef<City, unknown>[] = [
    {
      header: 'City',
      cell: ({ row }) => (
        <div className="min-w-36">
          <p className="font-medium">{row.original.name}</p>
          <p className="text-xs text-muted-foreground">{row.original.region}</p>
        </div>
      ),
    },
    {
      header: 'Page',
      cell: ({ row }) => (
        <span className="font-mono text-xs">/where-we-run/{row.original.slug}</span>
      ),
    },
    {
      header: 'Routes on the website',
      meta: { align: 'right' },
      cell: ({ row }) => (
        <span className="whitespace-nowrap">
          {formatNumber(row.original.public_route_count)} of{' '}
          {formatNumber(row.original.route_count)}
        </span>
      ),
    },
    {
      header: 'Status',
      cell: ({ row }) =>
        row.original.published ? (
          <StatusBadge tone="success" label="Published" />
        ) : (
          <StatusBadge tone="neutral" label="Hidden" />
        ),
    },
    {
      header: 'Actions',
      meta: { align: 'right' },
      cell: ({ row }) => (
        <div className="flex justify-end gap-2">
          <Button
            variant="ghost"
            size="sm"
            onClick={() => setEditing(row.original)}
            aria-label={`Edit ${row.original.name}`}
          >
            <Pencil aria-hidden />
          </Button>
          <PublishButton city={row.original} />
        </div>
      ),
    },
  ]

  return (
    <>
      <div className="mb-4 flex flex-wrap items-end justify-between gap-3">
        <p className="max-w-2xl text-sm text-muted-foreground">
          The public website shows a city once it’s published, with the routes listed under it that
          are published too. Choose a route’s city and publish it on the route’s page. Changes reach
          the website within about five minutes.
        </p>
        <Button onClick={() => setEditing('new')}>
          <Plus aria-hidden /> Add city
        </Button>
      </div>
      <DataTable
        columns={columns}
        rows={cities.data}
        getRowId={(row) => row.id}
        caption="Cities on the website"
        isPending={cities.isPending}
        isError={cities.isError}
        error={cities.error}
        onRetry={() => void cities.refetch()}
        empty={
          <EmptyState
            icon={Globe}
            title="No cities yet"
            description="Add the first city, list routes under it, then publish it."
          />
        }
      />
      <Dialog open={editing !== null} onOpenChange={(open) => !open && setEditing(null)}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>
              {editing === 'new' ? 'Add a city' : `Edit ${editing?.name ?? ''}`}
            </DialogTitle>
            <DialogDescription>
              {editing === 'new'
                ? 'A new city stays off the website until you publish it. Its page address is made from the name.'
                : 'Its page address stays the same, so links to it keep working.'}
            </DialogDescription>
          </DialogHeader>
          {editing !== null ? (
            <CityForm city={editing === 'new' ? null : editing} onDone={() => setEditing(null)} />
          ) : null}
        </DialogContent>
      </Dialog>
    </>
  )
}

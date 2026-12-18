import { HttpResponse } from 'msw'

import type { Schemas } from '@/api/types'

import { index, touch } from '../db'
import { routeSite, slugify, websiteState, type CityRec } from '../db/website'
import { conflict, endpoint, errorResponse, notFound, paginate, QueryError } from '../http'
import { Random } from '../random'

const ids = new Random(1207)

const KINDS = new Set<string>(['general', 'partner', 'city_request', 'driver'])
const STATUSES = new Set<string>(['new', 'in_progress', 'closed'])

/** As the backend: routes listed under it, and of those the ones the website shows. */
function cityResponse(city: CityRec): Schemas['CityResponse'] {
  let listed = 0
  let shown = 0
  for (const [routeId, site] of websiteState().routes) {
    if (site.city_id !== city.id) continue
    listed += 1
    if (site.published && index().routes.get(routeId)?.is_active) shown += 1
  }
  return {
    id: city.id,
    slug: city.slug,
    name: city.name,
    region: city.region,
    published: city.published,
    route_count: listed,
    public_route_count: city.published ? shown : 0,
    created_at: city.created_at,
  }
}

function nameTaken(name: string, otherThan?: string) {
  return websiteState().cities.some(
    (city) => city.id !== otherThan && city.name.toLowerCase() === name.toLowerCase(),
  )
}

const nameConflict = () => conflict('CITY_NAME_TAKEN', 'There is already a city with this name.')

function invalid(field: string, message: string) {
  return errorResponse(422, 'VALIDATION_ERROR', 'The submitted data is invalid.', {
    errors: [{ loc: ['body', field], msg: message, type: 'value_error' }],
  })
}

function routeWebsite(routeId: string): Schemas['RouteWebsiteResponse'] | null {
  const route = index().routes.get(routeId)
  if (!route) return null
  const site = routeSite(route)
  const city = websiteState().cities.find((candidate) => candidate.id === site.city_id)
  return {
    route_id: route.id,
    slug: site.slug,
    city_id: site.city_id,
    published: site.published,
    is_public: Boolean(site.published && route.is_active && city?.published),
    url_path: `/routes/${site.slug}`,
  }
}

export const websiteHandlers = [
  // ---------------------------------------------------------------- cities
  endpoint.get('/admin/website/cities', ['routes:manage'], () =>
    [...websiteState().cities].sort((a, b) => a.name.localeCompare(b.name)).map(cityResponse),
  ),

  endpoint.post('/admin/website/cities', ['routes:manage'], ({ body }) => {
    const request = body as Schemas['CityCreateRequest']
    const name = request.name.trim()
    const region = request.region.trim()
    if (name.length < 2) return invalid('name', 'String should have at least 2 characters')
    if (region.length < 2) return invalid('region', 'String should have at least 2 characters')
    if (nameTaken(name)) return nameConflict()
    const state = websiteState()
    const taken = new Set(state.cities.map((city) => city.slug))
    let slug = request.slug ?? slugify(name, 80)
    if (request.slug && taken.has(request.slug)) {
      return conflict('CITY_SLUG_TAKEN', 'Another city already uses this page address.')
    }
    if (taken.has(slug)) slug = slugify(`${name} ${region}`, 80)
    for (let number = 2; taken.has(slug); number += 1) slug = `${slugify(name, 76)}-${number}`
    const city: CityRec = {
      id: ids.uuid(),
      slug,
      name,
      region,
      published: request.published ?? false,
      created_at: new Date().toISOString(),
    }
    state.cities.push(city)
    touch()
    return HttpResponse.json(cityResponse(city), { status: 201 })
  }),

  endpoint.patch('/admin/website/cities/:cityId', ['routes:manage'], ({ params, body }) => {
    const request = body as Schemas['CityUpdateRequest']
    const city = websiteState().cities.find((candidate) => candidate.id === params.cityId)
    if (!city) return notFound('City not found.')
    if (request.name != null) {
      if (nameTaken(request.name.trim(), city.id)) return nameConflict()
      city.name = request.name.trim()
    }
    if (request.region != null) city.region = request.region.trim()
    if (request.published != null) city.published = request.published
    touch()
    return cityResponse(city)
  }),

  // ------------------------------------------------------- route listings
  endpoint.get('/admin/routes/:routeId/website', ['routes:manage'], ({ params }) => {
    return routeWebsite(params.routeId!) ?? notFound('Route not found.')
  }),

  endpoint.put('/admin/routes/:routeId/website', ['routes:manage'], ({ params, body }) => {
    const request = body as Schemas['RouteWebsiteRequest']
    const route = index().routes.get(params.routeId!)
    if (!route) return notFound('Route not found.')
    const city = request.city_id
      ? websiteState().cities.find((candidate) => candidate.id === request.city_id)
      : null
    if (request.city_id && !city) return notFound('City not found.')
    if (request.published && !city) {
      return errorResponse(
        422,
        'ROUTE_NEEDS_CITY',
        'Choose the city to list this route under before publishing it.',
      )
    }
    if (request.published && !route.is_active) {
      return conflict(
        'ROUTE_INACTIVE',
        'This route has been retired, so it cannot go on the website.',
      )
    }
    const site = routeSite(route)
    site.city_id = city?.id ?? null
    site.published = request.published
    touch()
    return routeWebsite(route.id)
  }),

  // ------------------------------------------------------------ enquiries
  endpoint.get('/admin/website/enquiries', ['complaints:manage'], ({ url }) => {
    const kind = url.searchParams.get('kind')
    const status = url.searchParams.get('status')
    if (kind && !KINDS.has(kind)) {
      throw new QueryError(
        'kind',
        "Input should be 'general', 'partner', 'city_request' or 'driver'",
      )
    }
    if (status && !STATUSES.has(status)) {
      throw new QueryError('status', "Input should be 'new', 'in_progress' or 'closed'")
    }
    const rows = websiteState().enquiries.filter(
      (enquiry) => (!kind || enquiry.kind === kind) && (!status || enquiry.status === status),
    )
    return paginate(rows, url)
  }),

  endpoint.get('/admin/website/enquiries/:enquiryId', ['complaints:manage'], ({ params }) => {
    const enquiry = websiteState().enquiries.find((row) => row.id === params.enquiryId)
    return enquiry ?? notFound('Enquiry not found.')
  }),

  endpoint.patch(
    '/admin/website/enquiries/:enquiryId',
    ['complaints:manage'],
    ({ params, body, admin }) => {
      const request = body as Schemas['EnquiryUpdateRequest']
      const enquiry = websiteState().enquiries.find((row) => row.id === params.enquiryId)
      if (!enquiry) return notFound('Enquiry not found.')
      if (request.internal_notes != null && request.internal_notes.length > 4000) {
        return invalid('internal_notes', 'String should have at most 4000 characters')
      }
      if (request.status != null) enquiry.status = request.status
      if (request.internal_notes != null) enquiry.internal_notes = request.internal_notes
      enquiry.handled_by = admin.id
      enquiry.handled_at = new Date().toISOString()
      touch()
      return enquiry
    },
  ),
]

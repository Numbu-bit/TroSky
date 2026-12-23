import type { Schemas } from '@/api/types'

import { demoEmail, demoPhone, personName } from '../ghana'
import { Random } from '../random'
import type { DemoDb } from './build'
import { DAY, getDb, HOUR } from './index'
import type { RouteRec, StopRec } from './model'

/**
 * The public website's side of the demo platform: its cities, which routes
 * it lists, page addresses (slugs) for stops and routes, and the messages
 * people send from its forms. Made on first use from the platform as built,
 * with its own seed, so the rest of the demo data stays as it was.
 */
export interface CityRec {
  id: string
  slug: string
  name: string
  region: string
  published: boolean
  created_at: string
}

export interface RouteSiteRec {
  slug: string
  city_id: string | null
  published: boolean
}

export type EnquiryRec = Schemas['WebsiteEnquiryResponse']

interface WebsiteState {
  cities: CityRec[]
  routes: Map<string, RouteSiteRec>
  stops: Map<string, string>
  /** Newest first. */
  enquiries: EnquiryRec[]
}

/** As the backend's ``slugify``: lower-case letters and digits joined by hyphens. */
export function slugify(text: string, maxLength = 120): string {
  const plain = text.toLowerCase().normalize('NFKD').replace(/\p{M}/gu, '')
  const slug = plain
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .slice(0, maxLength)
    .replace(/-+$/, '')
  return slug || 'place'
}

/** The first of ``texts``' slugs not taken, else the first one numbered. */
function uniqueSlug(texts: string[], taken: Set<string>): string {
  const candidates = [...new Set(texts.filter((text) => text.trim()).map((text) => slugify(text)))]
  if (!candidates.length) candidates.push('place')
  let found = candidates.find((candidate) => !taken.has(candidate))
  for (let number = 2; !found; number += 1) {
    const candidate = `${candidates[0]}-${number}`
    if (!taken.has(candidate)) found = candidate
  }
  taken.add(found)
  return found
}

const states = new WeakMap<DemoDb, WebsiteState>()
const iso = (ms: number) => new Date(ms).toISOString()

const MESSAGES = [
  'Do your buses run on Sundays, and from what time?',
  'I left my umbrella on the Circle bus this morning. Who should I call?',
  'Can a school book seats for 30 pupils on one trip?',
  'How do I pay with MTN MoMo if my wallet is empty?',
  'Is there a route from Kasoa to the airport yet?',
  'My church would like to hire a bus for a Saturday event.',
  'Your driver on the Madina route was very kind to my mother. Thank you.',
  'Can I change the name on a ticket I bought for my brother?',
]
const CITY_WISHES = ['Cape Coast', 'Takoradi', 'Tamale', 'Ho', 'Koforidua', 'Sunyani']
const SOURCE_PAGE: Record<Schemas['EnquiryKind'], string> = {
  general: '/contact',
  partner: '/fleet-owners',
  city_request: '/where-we-run',
  driver: '/drive/sign-up',
  account_deletion: '/delete-account',
}
const AREAS = ['Kasoa', 'Tema', 'Madina', 'Adenta', 'Ashaiman', 'Kumasi Central']
const VEHICLE_TYPES = ['bus', 'minibus', 'shuttle', 'sedan'] as const

function build(db: DemoDb, now: number): WebsiteState {
  const random = new Random(20_261_207)
  const created = iso(now - 60 * DAY)
  const accra: CityRec = {
    id: random.uuid(),
    slug: 'accra',
    name: 'Accra',
    region: 'Greater Accra',
    published: true,
    created_at: created,
  }
  const kumasi: CityRec = {
    id: random.uuid(),
    slug: 'kumasi',
    name: 'Kumasi',
    region: 'Ashanti',
    published: false,
    created_at: created,
  }

  const stopSlugs = new Set<string>()
  const stops = new Map<string, string>()
  for (const stop of db.stops) {
    stops.set(stop.id, uniqueSlug([stop.name, `${stop.name} ${stop.city}`], stopSlugs))
  }
  // Accra's routes are listed and most are published; Kumasi's are ready,
  // waiting for the city to be published.
  const routeSlugs = new Set<string>()
  const routes = new Map<string, RouteSiteRec>()
  for (const route of [...db.routes].sort((a, b) => a.created_at.localeCompare(b.created_at))) {
    const city = route.city === 'Kumasi' ? kumasi : accra
    routes.set(route.id, {
      slug: uniqueSlug([route.name], routeSlugs),
      city_id: city.id,
      published: city === kumasi || random.chance(0.75),
    })
  }

  const enquiries: EnquiryRec[] = []
  for (let serial = 0; serial < 16; serial += 1) {
    const kind = random.weighted<Schemas['EnquiryKind']>([
      ['general', 6],
      ['partner', 3],
      ['city_request', 2],
      ['driver', 2],
    ])
    const name = personName(random)
    const at = now - serial * random.int(10, 30) * HOUR - random.int(5, 50) * 60_000
    const status: Schemas['EnquiryStatus'] =
      serial < 5 ? 'new' : serial < 8 ? random.pick(['new', 'in_progress']) : 'closed'
    const handled = status !== 'new'
    // Partners give both; drivers always give a phone number.
    const hasPhone = kind === 'partner' || kind === 'driver' || random.chance(0.8)
    const hasEmail = kind === 'partner' || !hasPhone || random.chance(0.4)
    enquiries.push({
      id: random.uuid(),
      reference: `ENQ-${random
        .uuid()
        .replace(/[^0-9A-F]/gi, '')
        .slice(0, 8)
        .toUpperCase()}`,
      kind,
      status,
      full_name: name,
      phone_number: hasPhone ? demoPhone(900 + serial) : null,
      email: hasEmail ? demoEmail(name, 900 + serial) : null,
      message:
        kind === 'general'
          ? random.pick(MESSAGES)
          : kind === 'partner' && random.chance(0.5)
            ? 'We run the vehicles ourselves and can start next month.'
            : kind === 'driver' && random.chance(0.5)
              ? 'I have driven trotro on this route for six years.'
              : null,
      city: kind === 'city_request' ? random.pick(CITY_WISHES) : null,
      vehicle_count: kind === 'partner' ? random.int(1, 12) : null,
      vehicle_types:
        kind === 'partner'
          ? random.sample(VEHICLE_TYPES, random.int(1, 2)).sort()
          : kind === 'driver'
            ? random.sample(VEHICLE_TYPES, random.int(0, 1))
            : [],
      area: kind === 'partner' || kind === 'driver' ? random.pick(AREAS) : null,
      vehicle_access:
        kind === 'driver'
          ? random.pick(['owns_vehicle', 'drives_for_owner', 'needs_vehicle'] as const)
          : null,
      source_page: SOURCE_PAGE[kind],
      consented_at: iso(at),
      internal_notes:
        status === 'closed'
          ? random.pick(['Called back; answered.', 'Replied by email.', 'Passed to operations.'])
          : status === 'in_progress'
            ? 'Calling back tomorrow morning.'
            : null,
      handled_by: null,
      handled_at: handled ? iso(at + random.int(1, 20) * HOUR) : null,
      created_at: iso(at),
    })
  }
  return { cities: [accra, kumasi], routes, stops, enquiries }
}

export function websiteState(): WebsiteState {
  const db = getDb()
  let state = states.get(db)
  if (!state) {
    state = build(db, Date.now())
    states.set(db, state)
  }
  return state
}

/** A route's listing; a route made since gets its slug now, unlisted. */
export function routeSite(route: RouteRec): RouteSiteRec {
  const { routes } = websiteState()
  let site = routes.get(route.id)
  if (!site) {
    const taken = new Set([...routes.values()].map((entry) => entry.slug))
    site = { slug: uniqueSlug([route.name], taken), city_id: null, published: false }
    routes.set(route.id, site)
  }
  return site
}

/** A stop's slug; a stop made since gets one now. */
export function stopSlug(stop: StopRec): string {
  const { stops } = websiteState()
  let slug = stops.get(stop.id)
  if (!slug) {
    slug = uniqueSlug([stop.name, `${stop.name} ${stop.city}`], new Set(stops.values()))
    stops.set(stop.id, slug)
  }
  return slug
}

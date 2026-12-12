import { CircleAlert, CircleCheck, Clock, type LucideIcon } from 'lucide-react'

import type { Tone } from '@/components/status/StatusBadge'
import { formatNumber } from '@/lib/format'

import type { Enquiry, EnquiryKind, EnquiryStatus } from './api'

export const ENQUIRY_KIND: Record<EnquiryKind, string> = {
  general: 'Question',
  partner: 'Vehicle owner',
  city_request: 'City request',
  driver: 'Driver',
}

export const ENQUIRY_STATUS: Record<
  EnquiryStatus,
  { tone: Tone; label: string; icon: LucideIcon }
> = {
  new: { tone: 'warning', label: 'New', icon: CircleAlert },
  in_progress: { tone: 'info', label: 'In progress', icon: Clock },
  closed: { tone: 'neutral', label: 'Closed', icon: CircleCheck },
}

export const ENQUIRY_STATUSES: EnquiryStatus[] = ['new', 'in_progress', 'closed']

export const VEHICLE_TYPE: Record<string, string> = {
  bus: 'Bus',
  minibus: 'Minibus',
  shuttle: 'Shuttle',
  sedan: 'Sedan',
}

/** "3 vehicles (bus, minibus)". */
export function vehicles(enquiry: Enquiry): string {
  const count = enquiry.vehicle_count ?? 0
  const types = enquiry.vehicle_types.map((type) => (VEHICLE_TYPE[type] ?? type).toLowerCase())
  return `${formatNumber(count)} vehicle${count === 1 ? '' : 's'}${types.length ? ` (${types.join(', ')})` : ''}`
}

/** "Drives in Madina (minibus)": a driver's area and what they drive. */
export function drives(enquiry: Enquiry): string {
  const types = enquiry.vehicle_types.map((type) => (VEHICLE_TYPE[type] ?? type).toLowerCase())
  return `Drives in ${enquiry.area ?? 'an area they didn’t give'}${types.length ? ` (${types.join(', ')})` : ''}`
}

/** One line on what they want, for the list. */
export function gist(enquiry: Enquiry): string {
  if (enquiry.kind === 'city_request') return `Wants TroSky in ${enquiry.city ?? 'their city'}`
  if (enquiry.kind === 'driver') return drives(enquiry)
  if (enquiry.kind === 'partner') {
    return `${vehicles(enquiry)}${enquiry.area ? ` in ${enquiry.area}` : ''}`
  }
  return enquiry.message ?? ''
}

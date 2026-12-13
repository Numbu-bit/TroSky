import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query'

import { api, unwrap } from '@/api/client'
import type { Schemas } from '@/api/types'

export type Enquiry = Schemas['WebsiteEnquiryResponse']
export type EnquiryKind = Schemas['EnquiryKind']
export type EnquiryStatus = Schemas['EnquiryStatus']
export type VehicleAccess = Schemas['VehicleAccess']

export interface EnquiryFilters {
  kind: string
  status: string
}

export const enquiryKeys = {
  all: ['enquiries'] as const,
  list: (filters: EnquiryFilters, page: number) => ['enquiries', 'list', filters, page] as const,
  detail: (id: string) => ['enquiries', 'detail', id] as const,
}

/** Messages from the public website's forms, newest first. */
export function useEnquiries(filters: EnquiryFilters, page: number, limit: number) {
  return useQuery({
    queryKey: enquiryKeys.list(filters, page),
    queryFn: () =>
      unwrap(
        api.GET('/api/v1/admin/website/enquiries', {
          params: {
            query: {
              kind: (filters.kind || undefined) as EnquiryKind | undefined,
              status: (filters.status || undefined) as EnquiryStatus | undefined,
              limit,
              offset: (page - 1) * limit,
            },
          },
        }),
      ),
    placeholderData: keepPreviousData,
  })
}

export function useEnquiry(id: string) {
  return useQuery({
    queryKey: enquiryKeys.detail(id),
    queryFn: () =>
      unwrap(
        api.GET('/api/v1/admin/website/enquiries/{enquiry_id}', {
          params: { path: { enquiry_id: id } },
        }),
      ),
  })
}

/** Move it along (new, in progress, closed) or change the team's notes. */
export function useUpdateEnquiry(id: string) {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: (body: Schemas['EnquiryUpdateRequest']) =>
      unwrap(
        api.PATCH('/api/v1/admin/website/enquiries/{enquiry_id}', {
          params: { path: { enquiry_id: id } },
          body,
        }),
      ),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: enquiryKeys.all })
    },
  })
}

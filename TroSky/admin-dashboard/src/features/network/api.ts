import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query'

import { api, unwrap } from '@/api/client'
import type { Schemas } from '@/api/types'

type Stop = Schemas['StopResponse']

export const networkKeys = {
  all: ['network'] as const,
  allStops: ['network', 'all-stops'] as const,
}

/**
 * Every active stop (100 at a time, the API's page cap), for naming the
 * ends of routes. Networks have hundreds of stops, not tens of thousands.
 */
export function useAllStops() {
  return useQuery({
    queryKey: networkKeys.allStops,
    queryFn: async () => {
      const items: Stop[] = []
      for (;;) {
        const page = await unwrap(
          api.GET('/api/v1/stops', { params: { query: { limit: 100, offset: items.length } } }),
        )
        items.push(...page.items)
        if (!page.items.length || items.length >= page.total || items.length >= 5000) break
      }
      return { items, byId: new Map(items.map((stop) => [stop.id, stop])) }
    },
    staleTime: 5 * 60_000,
  })
}

function useNetworkMutation<V, R>(run: (variables: V) => Promise<R>) {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: run,
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: networkKeys.all })
    },
  })
}

export function useCreateStop() {
  return useNetworkMutation((body: Schemas['StopCreateRequest']) =>
    unwrap(api.POST('/api/v1/admin/stops', { body })),
  )
}

export function useUpdateStop() {
  return useNetworkMutation(({ id, ...body }: { id: string } & Schemas['StopUpdateRequest']) =>
    unwrap(api.PATCH('/api/v1/admin/stops/{stop_id}', { params: { path: { stop_id: id } }, body })),
  )
}

export function useRetireStop() {
  return useNetworkMutation((id: string) =>
    unwrap(api.DELETE('/api/v1/admin/stops/{stop_id}', { params: { path: { stop_id: id } } })),
  )
}

export function useCreateRoute() {
  return useNetworkMutation((body: Schemas['RouteCreateRequest']) =>
    unwrap(api.POST('/api/v1/admin/routes', { body })),
  )
}

export function useUpdateRoute(id: string) {
  return useNetworkMutation((body: Schemas['RouteUpdateRequest']) =>
    unwrap(
      api.PATCH('/api/v1/admin/routes/{route_id}', { params: { path: { route_id: id } }, body }),
    ),
  )
}

export function useRetireRoute(id: string) {
  return useNetworkMutation(() =>
    unwrap(api.DELETE('/api/v1/admin/routes/{route_id}', { params: { path: { route_id: id } } })),
  )
}

export function useAddSchedule(routeId: string) {
  return useNetworkMutation((body: Schemas['RouteScheduleCreateRequest']) =>
    unwrap(
      api.POST('/api/v1/admin/routes/{route_id}/schedules', {
        params: { path: { route_id: routeId } },
        body,
      }),
    ),
  )
}

// ------------------------------------------------------------ the website
export const websiteKeys = {
  cities: ['network', 'cities'] as const,
  route: (routeId: string) => ['network', 'route-website', routeId] as const,
}

/** Every city the public website can list routes under, A to Z. */
export function useCities() {
  return useQuery({
    queryKey: websiteKeys.cities,
    queryFn: () => unwrap(api.GET('/api/v1/admin/website/cities')),
  })
}

export function useCreateCity() {
  return useNetworkMutation((body: Schemas['CityCreateRequest']) =>
    unwrap(api.POST('/api/v1/admin/website/cities', { body })),
  )
}

export function useUpdateCity() {
  return useNetworkMutation(({ id, ...body }: { id: string } & Schemas['CityUpdateRequest']) =>
    unwrap(
      api.PATCH('/api/v1/admin/website/cities/{city_id}', {
        params: { path: { city_id: id } },
        body,
      }),
    ),
  )
}

/** Where the website lists a route, whether it's published, and whether it shows. */
export function useRouteWebsite(routeId: string) {
  return useQuery({
    queryKey: websiteKeys.route(routeId),
    queryFn: () =>
      unwrap(
        api.GET('/api/v1/admin/routes/{route_id}/website', {
          params: { path: { route_id: routeId } },
        }),
      ),
  })
}

export function useSetRouteWebsite(routeId: string) {
  return useNetworkMutation((body: Schemas['RouteWebsiteRequest']) =>
    unwrap(
      api.PUT('/api/v1/admin/routes/{route_id}/website', {
        params: { path: { route_id: routeId } },
        body,
      }),
    ),
  )
}

export type WaitingGroup = Schemas['WaitingGroupResponse']
export type RouteRequestGroup = Schemas['RouteRequestGroupResponse']
export type RouteRequestStatus = Schemas['RouteRequestStatus']

const wantedKeys = {
  waiting: (page: number) => ['network', 'waiting-list', page] as const,
  requests: (status: string, page: number) => ['network', 'route-requests', status, page] as const,
  notes: (pairKey: string) => ['network', 'route-request-notes', pairKey] as const,
}

/** People waiting for seats on full vehicles, per stretch and day; most seats first. */
export function useWaitingList(page: number, limit: number) {
  return useQuery({
    queryKey: wantedKeys.waiting(page),
    queryFn: () =>
      unwrap(
        api.GET('/api/v1/admin/waiting-list', {
          params: { query: { limit, offset: (page - 1) * limit } },
        }),
      ),
    placeholderData: keepPreviousData,
    refetchInterval: 60_000,
  })
}

/** Rides passengers asked for that TroSky doesn't run, by how many want each. */
export function useRouteRequests(status: string, page: number, limit: number) {
  return useQuery({
    queryKey: wantedKeys.requests(status, page),
    queryFn: () =>
      unwrap(
        api.GET('/api/v1/admin/route-requests', {
          params: {
            query: {
              status: (status || undefined) as RouteRequestStatus | undefined,
              limit,
              offset: (page - 1) * limit,
            },
          },
        }),
      ),
    placeholderData: keepPreviousData,
  })
}

export function useRouteRequestNotes(pairKey: string) {
  return useQuery({
    queryKey: wantedKeys.notes(pairKey),
    queryFn: () =>
      unwrap(
        api.GET('/api/v1/admin/route-requests/notes', {
          params: { query: { pair_key: pairKey } },
        }),
      ),
  })
}

/** Decide for everyone who asked for the ride. */
export function useDecideRouteRequest() {
  return useNetworkMutation((body: Schemas['RouteRequestDecisionRequest']) =>
    unwrap(api.POST('/api/v1/admin/route-requests/decision', { body })),
  )
}

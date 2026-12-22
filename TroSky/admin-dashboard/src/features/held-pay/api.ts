import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query'

import { api, unwrap } from '@/api/client'
import type { Schemas } from '@/api/types'

export type HeldPay = Schemas['AdminHeldEarningResponse']
export type HeldPayStatus = Schemas['HeldEarningStatus']

export function useHeldPay(status: HeldPayStatus | '', page: number, limit: number) {
  return useQuery({
    queryKey: ['held-pay', status, page],
    queryFn: () =>
      unwrap(
        api.GET('/api/v1/admin/held-earnings', {
          params: {
            query: { earning_status: status || undefined, limit, offset: (page - 1) * limit },
          },
        }),
      ),
    placeholderData: keepPreviousData,
  })
}

/** Release it to the driver's wallet, or refuse it. */
export function useDecideHeldPay() {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: ({ id, release, notes }: { id: string; release: boolean; notes: string }) => {
      const request = { params: { path: { held_id: id } }, body: { notes: notes || null } }
      return unwrap(
        release
          ? api.POST('/api/v1/admin/held-earnings/{held_id}/release', request)
          : api.POST('/api/v1/admin/held-earnings/{held_id}/refuse', request),
      )
    },
    onSettled: () => {
      void queryClient.invalidateQueries({ queryKey: ['held-pay'] })
      void queryClient.invalidateQueries({ queryKey: ['notifications'] })
      void queryClient.invalidateQueries({ queryKey: ['wallets'] })
    },
  })
}

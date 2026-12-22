import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query'

import { api, unwrap } from '@/api/client'
import type { Schemas } from '@/api/types'

export type SecondApproval = Schemas['SecondApprovalResponse']
export type SecondApprovalStatus = Schemas['SecondApprovalStatus']

export function useSecondApprovals(status: SecondApprovalStatus | '', page: number, limit: number) {
  return useQuery({
    queryKey: ['second-approvals', status, page],
    queryFn: () =>
      unwrap(
        api.GET('/api/v1/admin/second-approvals', {
          params: { query: { status: status || undefined, limit, offset: (page - 1) * limit } },
        }),
      ),
    placeholderData: keepPreviousData,
  })
}

/** Approve, which carries the action out, or stop it. */
export function useDecideSecondApproval() {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: ({ id, approve, note }: { id: string; approve: boolean; note: string }) => {
      const request = { params: { path: { approval_id: id } }, body: { note: note || null } }
      return unwrap(
        approve
          ? api.POST('/api/v1/admin/second-approvals/{approval_id}/approve', request)
          : api.POST('/api/v1/admin/second-approvals/{approval_id}/reject', request),
      )
    },
    // The payout, wallet or settings it was about may have changed.
    onSettled: () => {
      for (const key of ['second-approvals', 'notifications', 'payouts', 'wallets', 'settings']) {
        void queryClient.invalidateQueries({ queryKey: [key] })
      }
    },
  })
}

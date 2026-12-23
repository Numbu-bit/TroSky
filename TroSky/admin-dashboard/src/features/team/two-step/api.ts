import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'

import { api, unwrap } from '@/api/client'
import type { Schemas } from '@/api/types'

export type TwoStepStatus = Schemas['MfaStatusResponse']

export const TWO_STEP_KEY = ['me', 'two-step'] as const

/** Whether two-step sign-in is on for the signed-in admin, and must be. */
export function useTwoStepStatus() {
  return useQuery({
    queryKey: TWO_STEP_KEY,
    queryFn: () => unwrap(api.GET('/api/v1/auth/mfa')),
  })
}

/** Read the status again (after set-up, once the codes are saved). */
export function useRefreshTwoStep() {
  const queryClient = useQueryClient()
  return () => queryClient.invalidateQueries({ queryKey: TWO_STEP_KEY })
}

export function useStartSetup() {
  return useMutation({ mutationFn: () => unwrap(api.POST('/api/v1/auth/mfa/totp/setup')) })
}

/** Switches it on with a first code; answers the recovery codes. */
export function useConfirmSetup() {
  return useMutation({
    mutationFn: (code: string) =>
      unwrap(api.POST('/api/v1/auth/mfa/totp/confirm', { body: { code: code.trim() } })),
  })
}

export function useNewRecoveryCodes() {
  const refresh = useRefreshTwoStep()
  return useMutation({
    mutationFn: (code: string) =>
      unwrap(api.POST('/api/v1/auth/mfa/recovery-codes', { body: { code: code.trim() } })),
    onSuccess: () => void refresh(),
  })
}

export function useSwitchOff() {
  const refresh = useRefreshTwoStep()
  return useMutation({
    mutationFn: (code: string) =>
      unwrap(api.POST('/api/v1/auth/mfa/disable', { body: { code: code.trim() } })),
    onSuccess: () => void refresh(),
  })
}

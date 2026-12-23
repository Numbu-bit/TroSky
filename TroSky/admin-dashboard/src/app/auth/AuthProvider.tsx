import { useQueryClient } from '@tanstack/react-query'
import { useCallback, useEffect, useMemo, useState, type ReactNode } from 'react'
import { toast } from 'sonner'

import { api, onSessionEnded, refreshSession, unwrap } from '@/api/client'
import { isApiError } from '@/api/errors'
import { tokenStore, type TokenPair } from '@/api/tokens'

import {
  AuthContext,
  NotOnTeamError,
  type AdminMe,
  type AuthState,
  type SignInResult,
  type SignOutReason,
} from './auth-context'
import { idleTimeLeft, markActive } from './idle'

/** Signing out here doesn't wait longer than this for the server's answer. */
const LOGOUT_WAIT_MS = 3_000

async function fetchMe(): Promise<AdminMe> {
  return unwrap(api.GET('/api/v1/admin/me'))
}

/** End the session on the server too, so its tokens stop working. */
async function revokeSession(): Promise<void> {
  await Promise.race([
    api.POST('/api/v1/auth/logout').catch(() => undefined),
    new Promise((resolve) => setTimeout(resolve, LOGOUT_WAIT_MS)),
  ])
}

export function AuthProvider({ children }: { children: ReactNode }) {
  const queryClient = useQueryClient()
  const [state, setState] = useState<AuthState>({ status: 'loading' })

  const signIn = useCallback((me: AdminMe) => {
    setState({ status: 'signed-in', me, permissions: new Set(me.permissions) })
  }, [])

  const endSession = useCallback(
    (reason: SignOutReason) => {
      tokenStore.clear()
      queryClient.clear()
      setState({ status: 'signed-out', reason })
    },
    [queryClient],
  )

  // A reload of this tab: the refresh token (sessionStorage) buys a new
  // access token, which says who is signed in.
  useEffect(() => {
    let cancelled = false
    async function restore() {
      // Left alone too long, then reloaded or reopened: not signed back in.
      const left = idleTimeLeft()
      if (tokenStore.refresh && left !== null && left <= 0) {
        await revokeSession()
        tokenStore.clear()
        if (!cancelled) setState({ status: 'signed-out', reason: 'idle' })
        return
      }
      if (!tokenStore.access && (await refreshSession()) !== 'renewed') {
        if (!cancelled) setState({ status: 'signed-out' })
        return
      }
      try {
        const me = await fetchMe()
        if (!cancelled) signIn(me)
      } catch {
        tokenStore.clear()
        if (!cancelled) setState({ status: 'signed-out' })
      }
    }
    void restore()
    return () => {
      cancelled = true
    }
  }, [signIn])

  useEffect(() => {
    onSessionEnded(() => {
      toast.error('Your session has ended. Sign in again to carry on.')
      endSession('expired')
    })
    return () => onSessionEnded(() => {})
  }, [endSession])

  const start = useCallback(
    async (pair: TokenPair) => {
      tokenStore.set(pair)
      markActive()
      try {
        signIn(await fetchMe())
      } catch (error) {
        // Right password, wrong kind of account: leave nothing signed in.
        await api.POST('/api/v1/auth/logout').catch(() => undefined)
        tokenStore.clear()
        if (isApiError(error, 403)) throw new NotOnTeamError()
        throw error
      }
    },
    [signIn],
  )

  const login = useCallback(
    async (identifier: string, password: string): Promise<SignInResult> => {
      let pair: TokenPair
      try {
        pair = await unwrap(
          api.POST('/api/v1/auth/login', { body: { identifier: identifier.trim(), password } }),
        )
      } catch (error) {
        // Two-step sign-in is on: the password was right, a code is next.
        if (isApiError(error, 403) && error.code === 'MFA_REQUIRED') {
          const mfaToken = error.details.mfa_token
          if (typeof mfaToken === 'string') return { done: false, mfaToken }
        }
        throw error
      }
      await start(pair)
      return { done: true }
    },
    [start],
  )

  const finishSignIn = useCallback(
    async (mfaToken: string, code: string) => {
      await start(
        await unwrap(
          api.POST('/api/v1/auth/login/mfa', { body: { mfa_token: mfaToken, code: code.trim() } }),
        ),
      )
    },
    [start],
  )

  const logout = useCallback(
    async (reason: 'signed-out' | 'idle' = 'signed-out') => {
      await revokeSession()
      endSession(reason)
    },
    [endSession],
  )

  const value = useMemo(
    () => ({ state, login, finishSignIn, logout }),
    [state, login, finishSignIn, logout],
  )
  return <AuthContext value={value}>{children}</AuthContext>
}

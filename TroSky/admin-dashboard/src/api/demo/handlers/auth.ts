import type { Schemas } from '@/api/types'

import {
  accountById,
  accountByIdentifier,
  DEMO_PASSWORD,
  onTeam,
  recordSignIn,
  type DemoAccount,
} from '../accounts'
import { endpoint, errorResponse, issueTokens, notFound, readRefreshToken } from '../http'
import {
  CHALLENGE_TTL_SECONDS,
  challengeOwner,
  checkCode,
  confirm,
  isOn,
  markVerified,
  newChallenge,
  recoveryCodesLeft,
  replaceRecoveryCodes,
  resetDemoTwoStep,
  spendChallenge,
  startSetup,
  switchOff,
  twoStepOf,
  verifiedUntil,
  wrongCode,
} from '../twoStep'

interface DemoSession {
  id: string
  accountId: string
  device: string
  userAgent: string
  ip: string
  createdAt: string
  lastSeenAt: string
}

let sessions: DemoSession[] = []
let sessionSerial = 0
/** Passwords changed since the page loaded; a reload puts the demo one back. */
const passwords = new Map<string, string>()
const passwordOf = (accountId: string) => passwords.get(accountId) ?? DEMO_PASSWORD

/** Earlier devices, so "Where I'm signed in" has something to show. */
function seedSessions(account: DemoAccount): void {
  if (sessions.some((session) => session.accountId === account.id)) return
  const day = 86_400_000
  sessions.push({
    id: `5e55a000-0000-4000-8000-${account.id.slice(-6)}000001`,
    accountId: account.id,
    device: 'Samsung Galaxy A54',
    userAgent: 'Mozilla/5.0 (Linux; Android 14; SM-A546E) Chrome/129.0 Mobile',
    ip: '102.176.65.14',
    createdAt: new Date(Date.now() - 6 * day).toISOString(),
    lastSeenAt: new Date(Date.now() - 2 * day).toISOString(),
  })
}

function newSession(account: DemoAccount, userAgent: string): DemoSession {
  sessionSerial += 1
  const now = new Date().toISOString()
  const session: DemoSession = {
    id: `5e55a000-0000-4000-8000-${String(sessionSerial).padStart(12, '0')}`,
    accountId: account.id,
    device: /Mobile/.test(userAgent) ? 'Mobile browser' : 'Desktop browser',
    userAgent,
    ip: '41.215.162.8',
    createdAt: now,
    lastSeenAt: now,
  }
  sessions.push(session)
  return session
}

/** Tests start from a clean slate. */
export function resetDemoSessions(): void {
  sessions = []
  sessionSerial = 0
  passwords.clear()
  resetDemoTwoStep()
}

const codeOf = (body: unknown) => String((body as { code?: unknown } | undefined)?.code ?? '')

const wrongCodeError = (details: Record<string, unknown> = {}) =>
  errorResponse(
    400,
    'MFA_CODE_INVALID',
    'That code is not right. Check your authenticator app and try again.',
    details,
  )

/** Refused unless ``code`` is right; a recovery code counts too. */
async function refuseWrongCode(accountId: string, body: unknown): Promise<Response | null> {
  if (!isOn(accountId)) {
    return errorResponse(409, 'MFA_NOT_ON', 'Two-step sign-in is off for this account.')
  }
  return (await checkCode(accountId, codeOf(body))) ? null : wrongCodeError()
}

function signInWith(account: DemoAccount, request: Request) {
  seedSessions(account)
  const session = newSession(account, request.headers.get('User-Agent') ?? 'Browser')
  recordSignIn(account.id)
  return {
    session,
    tokens: issueTokens(account, session.id) satisfies Schemas['TokenPairResponse'],
  }
}

export const authHandlers = [
  endpoint.post('/auth/login', 'public', ({ body, request }) => {
    const { identifier = '', password = '' } = (body ?? {}) as {
      identifier?: string
      password?: string
    }
    const account = accountByIdentifier(identifier)
    if (!account || password !== passwordOf(account.id)) {
      return errorResponse(401, 'INVALID_CREDENTIALS', 'The provided credentials are incorrect.')
    }
    if (isOn(account.id)) {
      return errorResponse(403, 'MFA_REQUIRED', 'Enter the code from your authenticator app.', {
        mfa_token: newChallenge(account.id),
        expires_in: CHALLENGE_TTL_SECONDS,
        methods: ['totp', 'recovery_code'],
      })
    }
    return signInWith(account, request).tokens
  }),

  endpoint.post('/auth/login/mfa', 'public', async ({ body, request }) => {
    const token = String((body as { mfa_token?: unknown } | undefined)?.mfa_token ?? '')
    const accountId = challengeOwner(token)
    const account = accountId ? accountById(accountId) : undefined
    if (!account) {
      return errorResponse(401, 'MFA_CHALLENGE_EXPIRED', 'Sign in again: this sign-in has expired.')
    }
    if (!(await checkCode(account.id, codeOf(body)))) {
      return wrongCodeError({ attempts_left: wrongCode(token) })
    }
    spendChallenge(token)
    const { session, tokens } = signInWith(account, request)
    markVerified(session.id)
    return tokens
  }),

  endpoint.get('/auth/mfa', 'team', ({ admin, sessionId }): Schemas['MfaStatusResponse'] => ({
    enabled: isOn(admin.id),
    enabled_at: twoStepOf(admin.id)?.enabledAt ?? null,
    setup_pending: Boolean(twoStepOf(admin.id)) && !isOn(admin.id),
    recovery_codes_left: recoveryCodesLeft(admin.id),
    required: true,
    enforced: false,
    verified_until: verifiedUntil(admin.id, sessionId),
  })),

  endpoint.post('/auth/mfa/totp/setup', 'team', ({ admin }) => {
    if (isOn(admin.id)) {
      return errorResponse(409, 'MFA_ALREADY_ON', 'Two-step sign-in is already on.')
    }
    const secret = startSetup(admin.id)
    const label = encodeURIComponent(`TroSky:${admin.email}`)
    return {
      secret,
      otpauth_uri: `otpauth://totp/${label}?secret=${secret}&issuer=TroSky&algorithm=SHA1&digits=6&period=30`,
    } satisfies Schemas['MfaSetupResponse']
  }),

  endpoint.post('/auth/mfa/totp/confirm', 'team', async ({ admin, sessionId, body }) => {
    if (!twoStepOf(admin.id)) {
      return errorResponse(409, 'MFA_NOT_SET_UP', 'Start setting up two-step sign-in first.')
    }
    if (isOn(admin.id)) {
      return errorResponse(409, 'MFA_ALREADY_ON', 'Two-step sign-in is already on.')
    }
    if (!(await checkCode(admin.id, codeOf(body), { recovery: false }))) return wrongCodeError()
    const codes = confirm(admin.id)
    markVerified(sessionId)
    return { recovery_codes: codes } satisfies Schemas['RecoveryCodesResponse']
  }),

  endpoint.post('/auth/mfa/step-up', 'team', async ({ admin, sessionId, body }) => {
    const refused = await refuseWrongCode(admin.id, body)
    if (refused) return refused
    markVerified(sessionId)
    return {
      verified_until: verifiedUntil(admin.id, sessionId) ?? new Date().toISOString(),
    } satisfies Schemas['StepUpResponse']
  }),

  endpoint.post('/auth/mfa/recovery-codes', 'team', async ({ admin, body }) => {
    const refused = await refuseWrongCode(admin.id, body)
    if (refused) return refused
    return {
      recovery_codes: replaceRecoveryCodes(admin.id),
    } satisfies Schemas['RecoveryCodesResponse']
  }),

  endpoint.post('/auth/mfa/disable', 'team', async ({ admin, body }) => {
    const refused = await refuseWrongCode(admin.id, body)
    if (refused) return refused
    switchOff(admin.id)
  }),

  endpoint.post('/auth/refresh', 'public', ({ body, request }) => {
    const token = (body as { refresh_token?: string } | undefined)?.refresh_token
    const parsed = readRefreshToken(token)
    if (!parsed) {
      return errorResponse(401, 'TOKEN_INVALID', 'Your session has expired. Sign in again.')
    }
    // The demo server lives in the page, so a reload forgets its sessions:
    // a valid token for a known account picks its session up again.
    let session = sessions.find((candidate) => candidate.id === parsed.sessionId)
    if (!session) {
      session = newSession(parsed.account, request.headers.get('User-Agent') ?? 'Browser')
      session.id = parsed.sessionId
    }
    session.lastSeenAt = new Date().toISOString()
    return issueTokens(parsed.account, session.id) satisfies Schemas['TokenPairResponse']
  }),

  endpoint.post('/auth/logout', 'team', ({ sessionId }) => {
    sessions = sessions.filter((session) => session.id !== sessionId)
  }),

  endpoint.post('/users/me/change-password', 'team', ({ admin, sessionId, body }) => {
    const { current_password: current, new_password: next = '' } = (body ?? {}) as Partial<
      Schemas['ChangePasswordRequest']
    >
    if (current !== passwordOf(admin.id)) {
      return errorResponse(401, 'INVALID_CREDENTIALS', 'The current password is incorrect.')
    }
    if (next === current) {
      return errorResponse(
        409,
        'PASSWORD_UNCHANGED',
        'The new password must be different from the current one.',
      )
    }
    if (next.length < 8 || !/[A-Z]/.test(next) || !/[a-z]/.test(next) || !/\d/.test(next)) {
      return errorResponse(
        409,
        'PASSWORD_POLICY_VIOLATION',
        'Password must be at least 8 characters with upper and lower case letters and a digit.',
      )
    }
    passwords.set(admin.id, next)
    sessions = sessions.filter(
      (session) => session.accountId !== admin.id || session.id === sessionId,
    )
    return { message: 'Password changed.' } satisfies Schemas['MessageResponse']
  }),

  endpoint.get('/admin/me', 'team', ({ admin }) =>
    onTeam(admin.id)
      ? ({
          id: admin.id,
          full_name: admin.full_name,
          phone_number: admin.phone_number,
          email: admin.email,
          role: admin.role,
          permissions: [...admin.permissions].sort(),
        } satisfies Schemas['AdminMeResponse'])
      : errorResponse(403, 'FORBIDDEN', 'You are not on the admin team.'),
  ),

  endpoint.get('/admin/me/sessions', 'team', ({ admin, sessionId }): Schemas['SessionResponse'][] =>
    sessions
      .filter((session) => session.accountId === admin.id)
      .sort((a, b) => b.lastSeenAt.localeCompare(a.lastSeenAt))
      .map((session) => ({
        id: session.id,
        device_name: session.device,
        ip_address: session.ip,
        user_agent: session.userAgent,
        created_at: session.createdAt,
        last_seen_at: session.lastSeenAt,
        is_current: session.id === sessionId,
      })),
  ),

  endpoint.delete('/admin/me/sessions/:sessionId', 'team', ({ admin, params }) => {
    const found = sessions.find(
      (session) => session.id === params.sessionId && session.accountId === admin.id,
    )
    if (!found) return notFound('Session not found.')
    sessions = sessions.filter((session) => session !== found)
  }),
]

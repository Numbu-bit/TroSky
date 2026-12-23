/**
 * Two-step sign-in in the demo API: who has it on, the sign-ins waiting for
 * a code, and when each session last entered one. Mirrors the backend's
 * rules (app/services/mfa_service.py) closely enough to try every screen.
 */

import { codeAt, newSecret, stepAt } from './totp'

const RECOVERY_ALPHABET = '23456789ABCDEFGHJKMNPQRSTUVWXYZ'
export const STEP_UP_SECONDS = 900
const CHALLENGE_SECONDS = 300
const CHALLENGE_TRIES = 5

interface TwoStep {
  secret: string
  enabledAt: string | null
  lastStep: number
  /** Normalised code → used. */
  recoveryCodes: Map<string, boolean>
}

interface Challenge {
  accountId: string
  expiresAt: number
  tries: number
}

let byAccount = new Map<string, TwoStep>()
let verifiedAt = new Map<string, number>()
let challenges = new Map<string, Challenge>()
/** Demo customers whose seeded two-step sign-in an admin has reset. */
let resetCustomers = new Set<string>()

export function resetDemoTwoStep(): void {
  byAccount = new Map()
  verifiedAt = new Map()
  challenges = new Map()
  resetCustomers = new Set()
}

const normalise = (code: string) => code.replace(/[\s-]/g, '').toUpperCase()

function newRecoveryCodes(): string[] {
  return Array.from({ length: 10 }, () => {
    const letters = Array.from(
      crypto.getRandomValues(new Uint8Array(8)),
      (byte) => RECOVERY_ALPHABET[byte % RECOVERY_ALPHABET.length],
    ).join('')
    return `${letters.slice(0, 4)}-${letters.slice(4)}`
  })
}

export function twoStepOf(accountId: string): TwoStep | undefined {
  return byAccount.get(accountId)
}

export function isOn(accountId: string): boolean {
  return Boolean(byAccount.get(accountId)?.enabledAt)
}

/** Demo customers: about one in four has it on, until an admin resets it. */
export function customerHasTwoStep(userId: string): boolean {
  if (isOn(userId)) return true
  return !resetCustomers.has(userId) && parseInt(userId.slice(-1), 16) % 4 === 0
}

export function resetCustomer(userId: string): void {
  byAccount.delete(userId)
  resetCustomers.add(userId)
}

/** A new, unconfirmed secret (replacing any unconfirmed one). */
export function startSetup(accountId: string): string {
  const secret = newSecret()
  byAccount.set(accountId, { secret, enabledAt: null, lastStep: -1, recoveryCodes: new Map() })
  return secret
}

export function replaceRecoveryCodes(accountId: string): string[] {
  const codes = newRecoveryCodes()
  const found = byAccount.get(accountId)
  if (found) found.recoveryCodes = new Map(codes.map((code) => [normalise(code), false]))
  return codes
}

/** Whether ``code`` is a current authenticator code (each works once) or an
 * unused recovery code (used up here). */
export async function checkCode(
  accountId: string,
  code: string,
  { recovery = true } = {},
): Promise<boolean> {
  const found = byAccount.get(accountId)
  if (!found) return false
  const typed = normalise(code)
  if (recovery && typed.length === 8 && found.recoveryCodes.get(typed) === false) {
    found.recoveryCodes.set(typed, true)
    return true
  }
  if (!/^\d{6}$/.test(typed)) return false
  const now = stepAt()
  for (const step of [now - 1, now, now + 1]) {
    if (step > found.lastStep && (await codeAt(found.secret, step)) === typed) {
      found.lastStep = step
      return true
    }
  }
  return false
}

export function confirm(accountId: string): string[] {
  const found = byAccount.get(accountId)
  if (found) found.enabledAt = new Date().toISOString()
  return replaceRecoveryCodes(accountId)
}

export function switchOff(accountId: string): void {
  byAccount.delete(accountId)
}

export function recoveryCodesLeft(accountId: string): number {
  const found = byAccount.get(accountId)
  return found ? [...found.recoveryCodes.values()].filter((used) => !used).length : 0
}

export function markVerified(sessionId: string): void {
  verifiedAt.set(sessionId, Date.now())
}

export function verifiedUntil(accountId: string, sessionId: string): string | null {
  const at = verifiedAt.get(sessionId)
  if (!isOn(accountId) || at === undefined) return null
  const until = at + STEP_UP_SECONDS * 1000
  return until > Date.now() ? new Date(until).toISOString() : null
}

/** Money and team changes need a code from the last 15 minutes. */
export function needsStepUp(accountId: string, sessionId: string): boolean {
  return isOn(accountId) && verifiedUntil(accountId, sessionId) === null
}

/** For tests and the demo menu: as though that much time had passed. */
export function forgetStepUp(sessionId: string): void {
  verifiedAt.delete(sessionId)
}

export function newChallenge(accountId: string): string {
  const token = `mfa-${crypto.getRandomValues(new Uint32Array(4)).join('')}`
  challenges.set(token, { accountId, expiresAt: Date.now() + CHALLENGE_SECONDS * 1000, tries: 0 })
  return token
}

export const CHALLENGE_TTL_SECONDS = CHALLENGE_SECONDS

/** The account a live sign-in belongs to, or null when it has run out. */
export function challengeOwner(token: string): string | null {
  const found = challenges.get(token)
  if (!found || found.expiresAt < Date.now() || found.tries >= CHALLENGE_TRIES) return null
  return found.accountId
}

/** One wrong code: how many tries are left. */
export function wrongCode(token: string): number {
  const found = challenges.get(token)
  if (!found) return 0
  found.tries += 1
  return Math.max(0, CHALLENGE_TRIES - found.tries)
}

export function spendChallenge(token: string): void {
  challenges.delete(token)
}

/** For tests: switch two-step sign-in on for ``accountId`` at once. */
export function turnOnForTest(accountId: string): { secret: string; codes: string[] } {
  const secret = startSetup(accountId)
  return { secret, codes: confirm(accountId) }
}

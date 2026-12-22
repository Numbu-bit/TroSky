import { idleMinutes } from './env'

describe('the idle sign-out setting', () => {
  it('is 30 minutes unless it is a number, and off only at 0', () => {
    expect(idleMinutes(undefined)).toBe(30)
    expect(idleMinutes('')).toBe(30)
    expect(idleMinutes('30m')).toBe(30)
    expect(idleMinutes('-1')).toBe(30)
    expect(idleMinutes('0')).toBe(0)
    expect(idleMinutes('1')).toBe(5)
    expect(idleMinutes('15')).toBe(15)
  })
})

import type { Schemas } from './types'

export type SecondApproval = Schemas['SecondApprovalResponse']

/**
 * Large money actions (GH₵1,000 and more, and the fee and driver-share
 * settings) aren't done when an admin asks: the API answers 202 with a second
 * approval, and nothing changes until a different admin approves it.
 */
export function isSecondApproval(answer: unknown): answer is SecondApproval {
  return (
    typeof answer === 'object' &&
    answer !== null &&
    'kind' in answer &&
    'status' in answer &&
    'requested_by' in answer
  )
}

export const SENT_FOR_APPROVAL =
  'Not done yet: another admin has to approve it, under Second approvals.'

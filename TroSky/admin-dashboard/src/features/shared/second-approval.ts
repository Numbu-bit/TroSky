import type { Schemas } from '@/api/types'

/** Said when a money action waits for another admin instead of being done. */
export const SENT_FOR_SECOND_APPROVAL =
  'Not done yet: another admin has to approve it, under Second approvals.'

/**
 * The backend answers 202 with a request, not the result, when a second
 * admin has to agree: GH₵1,000 or more, or a change to the fees.
 */
export function needsSecondAdmin(answer: unknown): answer is Schemas['SecondApprovalResponse'] {
  return typeof answer === 'object' && answer !== null && 'payload' in answer && 'kind' in answer
}

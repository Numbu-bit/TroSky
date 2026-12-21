import type { Schemas } from '@/api/types'

import { DOCUMENT_LABELS } from './documents'

/** "Ghana Card (front)", or just the document when the upload didn't say which side. */
export function documentName(
  document: Pick<Schemas['DocumentSummary'], 'document_type' | 'side'>,
): string {
  const label = DOCUMENT_LABELS[document.document_type]
  return document.side ? `${label} (${document.side})` : label
}

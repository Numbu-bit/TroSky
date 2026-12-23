import { toast } from 'sonner'

/** Copy ``text``, saying so; some browsers refuse, so say that too. */
export async function copyText(text: string, done: string): Promise<void> {
  try {
    await navigator.clipboard.writeText(text)
    toast.success(done)
  } catch {
    toast.error('Your browser didn’t let the page copy. Select the text and copy it yourself.')
  }
}

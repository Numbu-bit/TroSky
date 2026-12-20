/**
 * Tells components that the visitor is moving to another page on the site.
 * Next.js reports it to src/instrumentation-client.ts, which passes it on here.
 */
export type NavigationType = "push" | "replace" | "traverse";
type Listener = (url: string, type: NavigationType) => void;

const listeners = new Set<Listener>();

export function navigationStarted(url: string, type: NavigationType) {
  listeners.forEach((listener) => listener(url, type));
}

/** Calls `listener` each time a move to another page starts; returns a function that stops it. */
export function onNavigationStart(listener: Listener): () => void {
  listeners.add(listener);
  return () => void listeners.delete(listener);
}

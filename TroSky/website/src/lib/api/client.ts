/**
 * Typed access to the TroSky FastAPI backend (/api/v1).
 *
 * Types come from the backend's OpenAPI schema (`npm run api:types`), so a
 * change in the API shows up here as a type error. The browser only ever talks
 * to this API; it never sees database or provider keys.
 */
import type { components } from "./schema";

export type Schemas = components["schemas"];
export type GeneralEnquiry = Schemas["GeneralEnquiry"];
export type PartnerEnquiry = Schemas["PartnerEnquiry"];
export type CityRequestEnquiry = Schemas["CityRequestEnquiry"];
export type DriverEnquiry = Schemas["DriverEnquiry"];
export type EnquiryCreate = GeneralEnquiry | PartnerEnquiry | CityRequestEnquiry | DriverEnquiry;
export type EnquiryReceipt = Schemas["EnquiryReceipt"];
export type CityListItem = Schemas["CityListItem"];
export type CityDetail = Schemas["CityDetail"];
export type NetworkRoute = Schemas["NetworkRoute"];
export type NetworkRouteDetail = Schemas["NetworkRouteDetail"];
export type NetworkStop = Schemas["NetworkStop"];
export type StopRoutes = Schemas["StopRoutes"];
export type Page<T> = { items: T[]; total: number; limit: number; offset: number };

export const API_URL = (process.env.NEXT_PUBLIC_API_URL ?? "http://localhost:8000").replace(/\/$/, "");

export type ApiErrorBody = {
  error: { code: string; message: string; details?: Record<string, unknown>; request_id?: string | null };
};

export class ApiError extends Error {
  constructor(
    public status: number,
    public code: string,
    message: string,
    public details?: Record<string, unknown>,
  ) {
    super(message);
  }
}

type Query = Record<string, string | number | boolean | undefined | null>;

function url(path: string, query?: Query): string {
  const u = new URL(`${API_URL}/api/v1${path}`);
  for (const [k, v] of Object.entries(query ?? {})) {
    if (v !== undefined && v !== null && v !== "") u.searchParams.set(k, String(v));
  }
  return u.toString();
}

async function request<T>(path: string, init: RequestInit & { query?: Query; revalidate?: number } = {}): Promise<T> {
  const { query, revalidate, ...rest } = init;
  const res = await fetch(url(path, query), {
    ...rest,
    headers: {
      Accept: "application/json",
      ...(rest.body ? { "Content-Type": "application/json" } : {}),
      ...rest.headers,
    },
    ...(revalidate !== undefined ? { next: { revalidate } } : {}),
  });
  if (!res.ok) {
    let body: ApiErrorBody | null = null;
    try {
      body = (await res.json()) as ApiErrorBody;
    } catch {
      /* not JSON */
    }
    throw new ApiError(
      res.status,
      body?.error.code ?? "http_error",
      body?.error.message ?? `Request failed (${res.status})`,
      body?.error.details,
    );
  }
  return (await res.json()) as T;
}

/** Seconds a published-network page is cached before Next.js fetches it again. */
export const NETWORK_REVALIDATE = 300;

const seg = (s: string) => encodeURIComponent(s);

export const api = {
  submitEnquiry: (body: EnquiryCreate) =>
    request<EnquiryReceipt>("/enquiries", { method: "POST", body: JSON.stringify(body) }),

  /** The published network: only what TroSky has published, and no fare figures. */
  cities: () => request<CityListItem[]>("/network/cities", { revalidate: NETWORK_REVALIDATE }),
  city: (slug: string) => request<CityDetail>(`/network/cities/${seg(slug)}`, { revalidate: NETWORK_REVALIDATE }),
  route: (slug: string) =>
    request<NetworkRouteDetail>(`/network/routes/${seg(slug)}`, { revalidate: NETWORK_REVALIDATE }),
  stopRoutes: (slug: string) => request<StopRoutes>(`/network/stops/${seg(slug)}`, { revalidate: NETWORK_REVALIDATE }),
};

/** Null for a 404 (not published), so the page can call notFound(); other errors are thrown. */
export async function orNotFound<T>(p: Promise<T>): Promise<T | null> {
  try {
    return await p;
  } catch (err) {
    if (err instanceof ApiError && err.status === 404) return null;
    throw err;
  }
}

/** Run a server-side fetch; return null instead of failing the page when the API is down. */
export async function safe<T>(p: Promise<T>): Promise<T | null> {
  try {
    return await p;
  } catch {
    return null;
  }
}

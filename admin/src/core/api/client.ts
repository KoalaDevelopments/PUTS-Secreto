import { ApiError } from "./errors";

/** Same-origin prefix; vite.config.ts proxies it to API_BASE_URL and adds the admin key. */
export const API_PREFIX = "/api";

export type HttpMethod = "GET" | "POST" | "PATCH" | "DELETE";

export interface RequestOptions {
  body?: unknown;
  signal?: AbortSignal;
}

export type Fetcher = typeof fetch;

/**
 * Low-level JSON request. Resolves with the parsed body (undefined for 204),
 * rejects with ApiError for any non-2xx or network failure.
 */
export async function request<T>(
  method: HttpMethod,
  path: string,
  { body, signal }: RequestOptions = {},
  fetcher: Fetcher = (...args) => fetch(...args),
): Promise<T> {
  let res: Response;
  try {
    res = await fetcher(`${API_PREFIX}${path}`, {
      method,
      signal,
      headers: body === undefined ? { Accept: "application/json" } : { Accept: "application/json", "Content-Type": "application/json" },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
  } catch (e) {
    if (e instanceof DOMException && e.name === "AbortError") throw e;
    throw new ApiError("network_error", 0);
  }

  if (res.status === 204) return undefined as T;

  const text = await res.text();
  let parsed: unknown = undefined;
  if (text) {
    try {
      parsed = JSON.parse(text);
    } catch {
      if (res.ok) throw new ApiError("unknown", res.status, "Resposta inválida do servidor.");
    }
  }

  if (!res.ok) throw ApiError.fromBody(res.status, parsed);
  return parsed as T;
}

/** Encodes a path segment (ids are opaque). */
export const seg = (s: string) => encodeURIComponent(s);

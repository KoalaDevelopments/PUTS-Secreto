import { useState, type ReactNode } from "react";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { ApiError } from "./api/errors";
import type { AdminApi } from "./api/admin";
import { AdminApiProvider } from "./hooks/AdminApiContext";
import { adminApi } from "./api/admin";

declare module "@tanstack/react-query" {
  interface Register {
    // Every query/mutation error is typed as ApiError (request() only throws ApiError or AbortError).
    defaultError: ApiError;
  }
}

export function createQueryClient() {
  return new QueryClient({
    defaultOptions: {
      queries: {
        staleTime: 10_000,
        refetchOnWindowFocus: true,
        // Never retry 4xx (bad key, not found...); retry network/5xx twice.
        retry: (count, error) => !(error instanceof ApiError && error.isClientError) && count < 2,
      },
      mutations: { retry: false },
    },
  });
}

/** Wrap the app once (main.tsx). `api` and `client` are injectable for tests. */
export function CoreProvider({ children, api = adminApi, client }: { children: ReactNode; api?: AdminApi; client?: QueryClient }) {
  const [qc] = useState(() => client ?? createQueryClient());
  return (
    <QueryClientProvider client={qc}>
      <AdminApiProvider api={api}>{children}</AdminApiProvider>
    </QueryClientProvider>
  );
}

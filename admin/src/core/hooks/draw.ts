import { useMemo } from "react";
import { useMutation, useQueryClient } from "@tanstack/react-query";
import type { AdminEventDetailResponse } from "../api/contract";
import { checkDrawReadiness } from "../utils/draw";
import { useAdminApi } from "./AdminApiContext";
import { patchEventInCache } from "./events";
import { queryKeys } from "./queryKeys";

/**
 * Runs the server-side draw. Errors to handle in the UI (error.code):
 * "draw_impossible" (422: < 3 people or exclusions block every solution) and "already_drawn" (409).
 */
export function useDraw(eventId: string) {
  const api = useAdminApi();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: () => api.draw(eventId),
    onSuccess: (event) => patchEventInCache(qc, event),
    onError: (e) => {
      if (e.code === "already_drawn") return qc.invalidateQueries({ queryKey: queryKeys.event(eventId) });
    },
  });
}

/** Deletes the draw and reopens the event (alpha safety valve). Confirm before calling. */
export function useResetDraw(eventId: string) {
  const api = useAdminApi();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: () => api.resetDraw(eventId),
    onSuccess: (event) => patchEventInCache(qc, event),
  });
}

/** Memoized client-side pre-check for the "Sortear" button (server stays authoritative). */
export function useDrawReadiness(detail: AdminEventDetailResponse | undefined) {
  return useMemo(
    () => (detail ? checkDrawReadiness(detail.participants, detail.exclusions) : undefined),
    [detail],
  );
}

import { useMutation, useQueryClient } from "@tanstack/react-query";
import type { AdminEventDetailResponse, CreateExclusionRequest } from "../api/contract";
import { useAdminApi } from "./AdminApiContext";
import { queryKeys } from "./queryKeys";

/** Adds "giver can't draw receiver" (mutual by default). Idempotent on the server. */
export function useAddExclusion(eventId: string) {
  const api = useAdminApi();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (body: CreateExclusionRequest) => api.addExclusion(eventId, body),
    onSuccess: (exclusions) =>
      qc.setQueryData<AdminEventDetailResponse>(queryKeys.event(eventId), (d) => (d ? { ...d, exclusions } : d)),
  });
}

/** Deletes one or more exclusion rows (pass ExclusionPair.exclusionIds to remove a mutual pair). */
export function useDeleteExclusion(eventId: string) {
  const api = useAdminApi();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (exclusionIds: string | string[]) => {
      const ids = Array.isArray(exclusionIds) ? exclusionIds : [exclusionIds];
      await Promise.all(ids.map((id) => api.deleteExclusion(eventId, id)));
      return ids;
    },
    onSuccess: (ids) =>
      qc.setQueryData<AdminEventDetailResponse>(queryKeys.event(eventId), (d) =>
        d ? { ...d, exclusions: d.exclusions.filter((x) => !ids.includes(x.id)) } : d,
      ),
    // Partial failure leaves the cache unknown: refetch.
    onError: () => qc.invalidateQueries({ queryKey: queryKeys.event(eventId) }),
  });
}

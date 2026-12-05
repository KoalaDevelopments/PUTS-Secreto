import { useMutation, useQueryClient } from "@tanstack/react-query";
import { useAdminApi } from "./AdminApiContext";
import { queryKeys } from "./queryKeys";

/** Removes a participant (only while the event is open; else ApiError code "event_closed"). */
export function useRemoveParticipant(eventId: string) {
  const api = useAdminApi();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (participantId: string) => api.removeParticipant(eventId, participantId),
    // Server also deletes their exclusions and changes participantCount: refetch.
    onSettled: () =>
      Promise.all([
        qc.invalidateQueries({ queryKey: queryKeys.event(eventId) }),
        qc.invalidateQueries({ queryKey: queryKeys.events, exact: true }),
      ]),
  });
}

/**
 * Issues a new device token for a participant and invalidates the old one.
 * `data` is the new token: show it once (or a share link with it) and don't persist it.
 */
export function useReissueToken(eventId: string) {
  const api = useAdminApi();
  return useMutation({
    mutationFn: (participantId: string) => api.reissueToken(eventId, participantId),
    gcTime: 0,
  });
}

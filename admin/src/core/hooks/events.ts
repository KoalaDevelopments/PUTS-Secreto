import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import type { AdminEventDetailResponse, CreateEventRequest, Event, UpdateEventRequest } from "../api/contract";
import { useAdminApi } from "./AdminApiContext";
import { queryKeys } from "./queryKeys";

/** Replaces one event inside the cached list and detail. */
export function patchEventInCache(qc: ReturnType<typeof useQueryClient>, event: Event) {
  qc.setQueryData<Event[]>(queryKeys.events, (list) => list?.map((e) => (e.id === event.id ? event : e)));
  qc.setQueryData<AdminEventDetailResponse>(queryKeys.event(event.id), (d) => (d ? { ...d, event } : d));
}

/** All events, newest first. */
export function useEvents() {
  const api = useAdminApi();
  return useQuery({ queryKey: queryKeys.events, queryFn: ({ signal }) => api.listEvents(signal) });
}

/** Event + participants + exclusions. Pass undefined to keep it idle. */
export function useEvent(eventId: string | undefined) {
  const api = useAdminApi();
  return useQuery({
    queryKey: queryKeys.event(eventId ?? ""),
    queryFn: ({ signal }) => api.getEvent(eventId!, signal),
    enabled: !!eventId,
  });
}

export function useCreateEvent() {
  const api = useAdminApi();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (body: CreateEventRequest) => api.createEvent(body),
    onSuccess: (event) => {
      qc.setQueryData<Event[]>(queryKeys.events, (list) => (list ? [event, ...list] : list));
      return qc.invalidateQueries({ queryKey: queryKeys.events, exact: true });
    },
  });
}

export function useUpdateEvent(eventId: string) {
  const api = useAdminApi();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (body: UpdateEventRequest) => api.updateEvent(eventId, body),
    onSuccess: (event) => patchEventInCache(qc, event),
  });
}

export function useDeleteEvent() {
  const api = useAdminApi();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (eventId: string) => api.deleteEvent(eventId),
    onSuccess: (_v, eventId) => {
      qc.setQueryData<Event[]>(queryKeys.events, (list) => list?.filter((e) => e.id !== eventId));
      qc.removeQueries({ queryKey: queryKeys.event(eventId) });
    },
  });
}

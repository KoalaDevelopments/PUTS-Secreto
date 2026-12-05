import { request, seg, type Fetcher, type HttpMethod, type RequestOptions } from "./client";
import type {
  AdminEventDetailResponse,
  CreateEventRequest,
  CreateExclusionRequest,
  Event,
  EventResponse,
  Exclusion,
  ExclusionsResponse,
  ListEventsResponse,
  TokenResponse,
  UpdateEventRequest,
} from "./contract";

/** Typed wrappers for every /admin route of contract v1. */
export function createAdminApi(fetcher?: Fetcher) {
  const r = <T>(method: HttpMethod, path: string, opts?: RequestOptions) => request<T>(method, path, opts, fetcher);
  const ev = (eventId: string) => `/admin/events/${seg(eventId)}`;

  return {
    listEvents: async (signal?: AbortSignal): Promise<Event[]> =>
      (await r<ListEventsResponse>("GET", "/admin/events", { signal })).events,

    getEvent: (eventId: string, signal?: AbortSignal) =>
      r<AdminEventDetailResponse>("GET", ev(eventId), { signal }),

    createEvent: async (body: CreateEventRequest): Promise<Event> =>
      (await r<EventResponse>("POST", "/admin/events", { body })).event,

    updateEvent: async (eventId: string, body: UpdateEventRequest): Promise<Event> =>
      (await r<EventResponse>("PATCH", ev(eventId), { body })).event,

    deleteEvent: (eventId: string) => r<void>("DELETE", ev(eventId)),

    removeParticipant: (eventId: string, participantId: string) =>
      r<void>("DELETE", `${ev(eventId)}/participants/${seg(participantId)}`),

    reissueToken: async (eventId: string, participantId: string): Promise<string> =>
      (await r<TokenResponse>("POST", `${ev(eventId)}/participants/${seg(participantId)}/token`)).token,

    addExclusion: async (eventId: string, body: CreateExclusionRequest): Promise<Exclusion[]> =>
      (await r<ExclusionsResponse>("POST", `${ev(eventId)}/exclusions`, { body })).exclusions,

    deleteExclusion: (eventId: string, exclusionId: string) =>
      r<void>("DELETE", `${ev(eventId)}/exclusions/${seg(exclusionId)}`),

    draw: async (eventId: string): Promise<Event> =>
      (await r<EventResponse>("POST", `${ev(eventId)}/draw`)).event,

    resetDraw: async (eventId: string): Promise<Event> =>
      (await r<EventResponse>("POST", `${ev(eventId)}/reset-draw`)).event,
  };
}

export type AdminApi = ReturnType<typeof createAdminApi>;

export const adminApi: AdminApi = createAdminApi();

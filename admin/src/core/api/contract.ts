// PUTS Secreto API contract v1. COPY of api/src/contract.ts: do not edit here, re-copy when the contract changes (contract.test.ts checks drift).

export type EventStatus = "open" | "drawn";

export interface Event {
  id: string;
  name: string;
  code: string;
  eventDate: string | null;
  suggestedValueCents: number | null;
  currency: "BRL";
  status: EventStatus;
  participantCount: number;
  createdAt: string;
  drawnAt: string | null;
  joinUrl: string;
}

export interface Participant {
  id: string;
  name: string;
  joinedAt: string;
}

export interface AdminParticipant extends Participant {
  wishlistCount: number;
}

export interface Exclusion {
  id: string;
  giverId: string;
  receiverId: string;
}

export interface WishlistItem {
  id: string;
  title: string;
  url: string | null;
  createdAt: string;
  updatedAt: string;
}

export type ErrorCode =
  | "validation_error"
  | "unauthorized"
  | "not_found"
  | "name_taken"
  | "event_closed"
  | "already_drawn"
  | "not_drawn"
  | "draw_impossible"
  | "internal_error";

export interface ErrorBody {
  error: { code: ErrorCode; message: string; details?: unknown[] };
}

// Admin
export interface ListEventsResponse { events: Event[] }
export interface CreateEventRequest { name: string; eventDate?: string | null; suggestedValueCents?: number | null }
export interface EventResponse { event: Event }
export interface AdminEventDetailResponse { event: Event; participants: AdminParticipant[]; exclusions: Exclusion[] }
export type UpdateEventRequest = Partial<{ name: string; eventDate: string | null; suggestedValueCents: number | null }>;
export interface TokenResponse { token: string }
export interface CreateExclusionRequest { giverId: string; receiverId: string; mutual?: boolean }
export interface ExclusionsResponse { exclusions: Exclusion[] }

// Public
export interface JoinRequest { name: string }
export interface JoinResponse { token: string; participant: Participant; event: Event }

// Participant
export interface MeResponse { participant: Participant; event: Event; participants: Participant[] }
export interface WishlistResponse { items: WishlistItem[] }
export interface CreateWishlistItemRequest { title: string; url?: string | null }
export type UpdateWishlistItemRequest = Partial<{ title: string; url: string | null }>;
export interface WishlistItemResponse { item: WishlistItem }
export interface MatchResponse { receiver: Participant; wishlist: WishlistItem[] }

import type { AdminParticipant, Event, Exclusion, Participant, WishlistItem } from "./contract";

export interface EventRow {
  id: string;
  name: string;
  code: string;
  event_date: string | null;
  suggested_value_cents: number | null;
  currency: "BRL";
  status: "open" | "drawn";
  created_at: string;
  drawn_at: string | null;
  participant_count: number;
}

export interface ParticipantRow {
  id: string;
  event_id: string;
  name: string;
  joined_at: string;
}

interface WishlistRow {
  id: string;
  title: string;
  url: string | null;
  created_at: string;
  updated_at: string;
}

export const now = () => new Date().toISOString();
export const newId = () => crypto.randomUUID();

const EVENT_SELECT = `
  SELECT e.*, (SELECT COUNT(*) FROM participants p WHERE p.event_id = e.id) AS participant_count
  FROM events e`;

export function toEvent(row: EventRow, baseUrl: string): Event {
  return {
    id: row.id,
    name: row.name,
    code: row.code,
    eventDate: row.event_date,
    suggestedValueCents: row.suggested_value_cents,
    currency: row.currency,
    status: row.status,
    participantCount: row.participant_count,
    createdAt: row.created_at,
    drawnAt: row.drawn_at,
    joinUrl: `${baseUrl.replace(/\/$/, "")}/j/${row.code}`,
  };
}

export const toParticipant = (r: ParticipantRow): Participant => ({ id: r.id, name: r.name, joinedAt: r.joined_at });

export const toWishlistItem = (r: WishlistRow): WishlistItem => ({
  id: r.id,
  title: r.title,
  url: r.url,
  createdAt: r.created_at,
  updatedAt: r.updated_at,
});

export const listEvents = (db: D1Database) =>
  db.prepare(`${EVENT_SELECT} ORDER BY e.created_at DESC`).all<EventRow>().then((r) => r.results);

export const getEventById = (db: D1Database, id: string) =>
  db.prepare(`${EVENT_SELECT} WHERE e.id = ?`).bind(id).first<EventRow>();

export const getEventByCode = (db: D1Database, code: string) =>
  db.prepare(`${EVENT_SELECT} WHERE e.code = ?`).bind(code).first<EventRow>();

export const listParticipants = (db: D1Database, eventId: string) =>
  db
    .prepare(`SELECT id, event_id, name, joined_at FROM participants WHERE event_id = ? ORDER BY joined_at, id`)
    .bind(eventId)
    .all<ParticipantRow>()
    .then((r) => r.results);

export const listAdminParticipants = (db: D1Database, eventId: string): Promise<AdminParticipant[]> =>
  db
    .prepare(
      `SELECT p.id, p.event_id, p.name, p.joined_at,
              (SELECT COUNT(*) FROM wishlist_items w WHERE w.participant_id = p.id) AS wishlist_count
       FROM participants p WHERE p.event_id = ? ORDER BY p.joined_at, p.id`,
    )
    .bind(eventId)
    .all<ParticipantRow & { wishlist_count: number }>()
    .then((r) => r.results.map((row) => ({ ...toParticipant(row), wishlistCount: row.wishlist_count })));

export const getParticipant = (db: D1Database, eventId: string, participantId: string) =>
  db
    .prepare(`SELECT id, event_id, name, joined_at FROM participants WHERE id = ? AND event_id = ?`)
    .bind(participantId, eventId)
    .first<ParticipantRow>();

export const getParticipantByTokenHash = (db: D1Database, tokenHash: string) =>
  db
    .prepare(`SELECT id, event_id, name, joined_at FROM participants WHERE token_hash = ?`)
    .bind(tokenHash)
    .first<ParticipantRow>();

export const listExclusions = (db: D1Database, eventId: string): Promise<Exclusion[]> =>
  db
    .prepare(`SELECT id, giver_id, receiver_id FROM exclusions WHERE event_id = ? ORDER BY rowid`)
    .bind(eventId)
    .all<{ id: string; giver_id: string; receiver_id: string }>()
    .then((r) => r.results.map((x) => ({ id: x.id, giverId: x.giver_id, receiverId: x.receiver_id })));

export const listWishlist = (db: D1Database, participantId: string) =>
  db
    .prepare(
      `SELECT id, title, url, created_at, updated_at FROM wishlist_items
       WHERE participant_id = ? ORDER BY created_at, rowid`,
    )
    .bind(participantId)
    .all<WishlistRow>()
    .then((r) => r.results.map(toWishlistItem));

export const getWishlistItem = (db: D1Database, participantId: string, itemId: string) =>
  db
    .prepare(`SELECT id, title, url, created_at, updated_at FROM wishlist_items WHERE id = ? AND participant_id = ?`)
    .bind(itemId, participantId)
    .first<WishlistRow>()
    .then((r) => (r ? toWishlistItem(r) : null));

import { Hono } from "hono";
import type { AppEnv } from "../env";
import { requireParticipant } from "../auth";
import { getEventById, getParticipant, getWishlistItem, listParticipants, listWishlist, newId, now, toEvent, toParticipant } from "../db";
import { ApiError, notFound } from "../errors";
import { createWishlistItemSchema, parseBody, updateWishlistItemSchema } from "../validation";

const MAX_WISHLIST_ITEMS = 30;

export const me = new Hono<AppEnv>();
me.use("*", requireParticipant);

me.get("/", async (c) => {
  const eventId = c.get("eventId");
  const [event, participant, participants] = await Promise.all([
    getEventById(c.env.DB, eventId),
    getParticipant(c.env.DB, eventId, c.get("participantId")),
    listParticipants(c.env.DB, eventId),
  ]);
  if (!event || !participant) throw notFound();
  return c.json({
    participant: toParticipant(participant),
    event: toEvent(event, c.env.BASE_URL),
    participants: participants.map(toParticipant),
  });
});

me.get("/wishlist", async (c) => c.json({ items: await listWishlist(c.env.DB, c.get("participantId")) }));

me.post("/wishlist", async (c) => {
  const body = await parseBody(c, createWishlistItemSchema);
  const participantId = c.get("participantId");
  const id = newId();
  const ts = now();
  // Conditional insert enforces the item cap atomically.
  const res = await c.env.DB.prepare(
    `INSERT INTO wishlist_items (id, participant_id, title, url, created_at, updated_at)
     SELECT ?, ?, ?, ?, ?, ? WHERE (SELECT COUNT(*) FROM wishlist_items WHERE participant_id = ?) < ?`,
  )
    .bind(id, participantId, body.title, body.url ?? null, ts, ts, participantId, MAX_WISHLIST_ITEMS)
    .run();
  if (!res.meta.changes) {
    throw new ApiError(400, "validation_error", `Limite de ${MAX_WISHLIST_ITEMS} itens na lista de desejos.`);
  }
  return c.json({ item: (await getWishlistItem(c.env.DB, participantId, id))! }, 201);
});

me.patch("/wishlist/:itemId", async (c) => {
  const participantId = c.get("participantId");
  const item = await getWishlistItem(c.env.DB, participantId, c.req.param("itemId"));
  if (!item) throw notFound("Item");
  const body = await parseBody(c, updateWishlistItemSchema);
  await c.env.DB.prepare(`UPDATE wishlist_items SET title = ?, url = ?, updated_at = ? WHERE id = ?`)
    .bind(body.title ?? item.title, body.url !== undefined ? body.url : item.url, now(), item.id)
    .run();
  return c.json({ item: (await getWishlistItem(c.env.DB, participantId, item.id))! });
});

me.delete("/wishlist/:itemId", async (c) => {
  const res = await c.env.DB.prepare(`DELETE FROM wishlist_items WHERE id = ? AND participant_id = ?`)
    .bind(c.req.param("itemId"), c.get("participantId"))
    .run();
  if (!res.meta.changes) throw notFound("Item");
  return c.body(null, 204);
});

me.get("/match", async (c) => {
  const row = await c.env.DB.prepare(
    `SELECT p.id, p.event_id, p.name, p.joined_at FROM assignments a
     JOIN participants p ON p.id = a.receiver_id WHERE a.giver_id = ?`,
  )
    .bind(c.get("participantId"))
    .first<{ id: string; event_id: string; name: string; joined_at: string }>();
  if (!row) throw new ApiError(409, "not_drawn", "O sorteio ainda não foi realizado.");
  return c.json({ receiver: toParticipant(row), wishlist: await listWishlist(c.env.DB, row.id) });
});

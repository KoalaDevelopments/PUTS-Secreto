import { Hono } from "hono";
import type { AppEnv } from "../env";
import { generateToken, nameKey, normalizeCode, sha256Hex } from "../crypto";
import { getEventByCode, newId, now, toEvent, toParticipant } from "../db";
import { ApiError, eventClosed, notFound } from "../errors";
import { joinSchema, parseBody } from "../validation";

export const publicRoutes = new Hono<AppEnv>();

publicRoutes.get("/events/:code", async (c) => {
  const row = await getEventByCode(c.env.DB, normalizeCode(c.req.param("code")));
  if (!row) throw notFound("Evento");
  return c.json({ event: toEvent(row, c.env.BASE_URL) });
});

publicRoutes.post("/events/:code/join", async (c) => {
  const row = await getEventByCode(c.env.DB, normalizeCode(c.req.param("code")));
  if (!row) throw notFound("Evento");
  const { name } = await parseBody(c, joinSchema);
  const cleanName = name.replace(/\s+/g, " ");
  if (row.status !== "open") throw eventClosed();

  const id = newId();
  const joinedAt = now();
  const token = generateToken();
  let changes = 0;
  try {
    // Conditional insert: if the draw happened since we read the event, nothing is inserted.
    const res = await c.env.DB.prepare(
      `INSERT INTO participants (id, event_id, name, name_key, token_hash, joined_at)
       SELECT ?, id, ?, ?, ?, ? FROM events WHERE id = ? AND status = 'open'`,
    )
      .bind(id, cleanName, nameKey(cleanName), await sha256Hex(token), joinedAt, row.id)
      .run();
    changes = res.meta.changes;
  } catch (err) {
    if (String(err).includes("UNIQUE")) {
      throw new ApiError(409, "name_taken", "Já existe alguém com esse nome neste amigo secreto.");
    }
    throw err;
  }
  if (!changes) throw eventClosed();

  const event = toEvent({ ...row, participant_count: row.participant_count + 1 }, c.env.BASE_URL);
  return c.json(
    { token, participant: toParticipant({ id, event_id: row.id, name: cleanName, joined_at: joinedAt }), event },
    201,
  );
});

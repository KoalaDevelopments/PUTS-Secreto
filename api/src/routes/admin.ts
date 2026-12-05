import { Hono } from "hono";
import type { AppEnv } from "../env";
import { requireAdmin } from "../auth";
import { draw } from "../draw";
import { generateEventCode, generateToken, sha256Hex } from "../crypto";
import {
  getEventById,
  getParticipant,
  listAdminParticipants,
  listEvents,
  listExclusions,
  listParticipants,
  newId,
  now,
  toEvent,
} from "../db";
import { ApiError, eventClosed, notFound } from "../errors";
import { createEventSchema, createExclusionSchema, parseBody, updateEventSchema } from "../validation";

export const admin = new Hono<AppEnv>();
admin.use("*", requireAdmin);

async function loadEvent(db: D1Database, id: string) {
  const row = await getEventById(db, id);
  if (!row) throw notFound("Evento");
  return row;
}

admin.get("/events", async (c) => {
  const rows = await listEvents(c.env.DB);
  return c.json({ events: rows.map((r) => toEvent(r, c.env.BASE_URL)) });
});

admin.post("/events", async (c) => {
  const body = await parseBody(c, createEventSchema);
  const id = newId();
  for (let attempt = 0; ; attempt++) {
    try {
      await c.env.DB.prepare(
        `INSERT INTO events (id, name, code, event_date, suggested_value_cents, created_at) VALUES (?, ?, ?, ?, ?, ?)`,
      )
        .bind(id, body.name, generateEventCode(), body.eventDate ?? null, body.suggestedValueCents ?? null, now())
        .run();
      break;
    } catch (err) {
      // Retry on the (rare) code collision.
      if (attempt < 5 && String(err).includes("UNIQUE") && String(err).includes("code")) continue;
      throw err;
    }
  }
  const row = await loadEvent(c.env.DB, id);
  return c.json({ event: toEvent(row, c.env.BASE_URL) }, 201);
});

admin.get("/events/:eventId", async (c) => {
  const row = await loadEvent(c.env.DB, c.req.param("eventId"));
  const [participants, exclusions] = await Promise.all([
    listAdminParticipants(c.env.DB, row.id),
    listExclusions(c.env.DB, row.id),
  ]);
  return c.json({ event: toEvent(row, c.env.BASE_URL), participants, exclusions });
});

admin.patch("/events/:eventId", async (c) => {
  const row = await loadEvent(c.env.DB, c.req.param("eventId"));
  const body = await parseBody(c, updateEventSchema);
  await c.env.DB.prepare(
    `UPDATE events SET name = ?, event_date = ?, suggested_value_cents = ? WHERE id = ?`,
  )
    .bind(
      body.name ?? row.name,
      body.eventDate !== undefined ? body.eventDate : row.event_date,
      body.suggestedValueCents !== undefined ? body.suggestedValueCents : row.suggested_value_cents,
      row.id,
    )
    .run();
  return c.json({ event: toEvent(await loadEvent(c.env.DB, row.id), c.env.BASE_URL) });
});

admin.delete("/events/:eventId", async (c) => {
  const row = await loadEvent(c.env.DB, c.req.param("eventId"));
  await c.env.DB.prepare(`DELETE FROM events WHERE id = ?`).bind(row.id).run();
  return c.body(null, 204);
});

admin.delete("/events/:eventId/participants/:participantId", async (c) => {
  const row = await loadEvent(c.env.DB, c.req.param("eventId"));
  const p = await getParticipant(c.env.DB, row.id, c.req.param("participantId"));
  if (!p) throw notFound("Participante");
  if (row.status !== "open") throw eventClosed();
  await c.env.DB.prepare(`DELETE FROM participants WHERE id = ?`).bind(p.id).run();
  return c.body(null, 204);
});

admin.post("/events/:eventId/participants/:participantId/token", async (c) => {
  const row = await loadEvent(c.env.DB, c.req.param("eventId"));
  const p = await getParticipant(c.env.DB, row.id, c.req.param("participantId"));
  if (!p) throw notFound("Participante");
  const token = generateToken();
  await c.env.DB.prepare(`UPDATE participants SET token_hash = ? WHERE id = ?`)
    .bind(await sha256Hex(token), p.id)
    .run();
  return c.json({ token });
});

admin.post("/events/:eventId/exclusions", async (c) => {
  const row = await loadEvent(c.env.DB, c.req.param("eventId"));
  const body = await parseBody(c, createExclusionSchema);
  if (row.status !== "open") throw eventClosed();
  if (body.giverId === body.receiverId) {
    throw new ApiError(400, "validation_error", "Uma pessoa não pode ser excluída dela mesma.");
  }
  const [giver, receiver] = await Promise.all([
    getParticipant(c.env.DB, row.id, body.giverId),
    getParticipant(c.env.DB, row.id, body.receiverId),
  ]);
  if (!giver || !receiver) throw notFound("Participante");

  const pairs = [[giver.id, receiver.id]];
  if (body.mutual) pairs.push([receiver.id, giver.id]);
  const insert = c.env.DB.prepare(
    `INSERT OR IGNORE INTO exclusions (id, event_id, giver_id, receiver_id) VALUES (?, ?, ?, ?)`,
  );
  await c.env.DB.batch(pairs.map(([g, r]) => insert.bind(newId(), row.id, g, r)));
  return c.json({ exclusions: await listExclusions(c.env.DB, row.id) }, 201);
});

admin.delete("/events/:eventId/exclusions/:exclusionId", async (c) => {
  const row = await loadEvent(c.env.DB, c.req.param("eventId"));
  if (row.status !== "open") throw eventClosed();
  const res = await c.env.DB.prepare(`DELETE FROM exclusions WHERE id = ? AND event_id = ?`)
    .bind(c.req.param("exclusionId"), row.id)
    .run();
  if (!res.meta.changes) throw notFound("Exclusão");
  return c.body(null, 204);
});

admin.post("/events/:eventId/draw", async (c) => {
  const row = await loadEvent(c.env.DB, c.req.param("eventId"));
  if (row.status === "drawn") throw new ApiError(409, "already_drawn", "O sorteio já foi realizado.");

  const [participants, exclusions] = await Promise.all([
    listParticipants(c.env.DB, row.id),
    listExclusions(c.env.DB, row.id),
  ]);
  const result = draw({ participantIds: participants.map((p) => p.id), exclusions });
  if (!result.ok) {
    throw new ApiError(
      422,
      "draw_impossible",
      result.reason === "too_few_participants"
        ? "São necessários pelo menos 3 participantes."
        : "As exclusões configuradas tornam o sorteio impossível. Remova alguma e tente de novo.",
    );
  }

  const insert = c.env.DB.prepare(`INSERT INTO assignments (event_id, giver_id, receiver_id) VALUES (?, ?, ?)`);
  // Status guard in the UPDATE makes concurrent draws fail atomically (batch is a transaction).
  const statements = [
    c.env.DB.prepare(`UPDATE events SET status = 'drawn', drawn_at = ? WHERE id = ? AND status = 'open'`).bind(
      now(),
      row.id,
    ),
    ...[...result.assignments].map(([g, r]) => insert.bind(row.id, g, r)),
  ];
  try {
    const [update] = await c.env.DB.batch(statements);
    if (!update?.meta.changes) throw new ApiError(409, "already_drawn", "O sorteio já foi realizado.");
  } catch (err) {
    if (err instanceof ApiError) throw err;
    // FK failure = someone was removed mid-draw; UNIQUE failure = concurrent draw.
    throw new ApiError(409, "already_drawn", "O evento mudou durante o sorteio. Tente de novo.");
  }
  return c.json({ event: toEvent(await loadEvent(c.env.DB, row.id), c.env.BASE_URL) });
});

admin.post("/events/:eventId/reset-draw", async (c) => {
  const row = await loadEvent(c.env.DB, c.req.param("eventId"));
  await c.env.DB.batch([
    c.env.DB.prepare(`DELETE FROM assignments WHERE event_id = ?`).bind(row.id),
    c.env.DB.prepare(`UPDATE events SET status = 'open', drawn_at = NULL WHERE id = ?`).bind(row.id),
  ]);
  return c.json({ event: toEvent(await loadEvent(c.env.DB, row.id), c.env.BASE_URL) });
});

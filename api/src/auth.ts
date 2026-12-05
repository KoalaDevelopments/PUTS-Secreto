import { createMiddleware } from "hono/factory";
import type { AppEnv } from "./env";
import { safeEqual, sha256Hex } from "./crypto";
import { getParticipantByTokenHash } from "./db";
import { unauthorized } from "./errors";

function bearer(header: string | undefined): string | null {
  const m = header?.match(/^Bearer\s+(.+)$/i);
  return m ? m[1]!.trim() : null;
}

export const requireAdmin = createMiddleware<AppEnv>(async (c, next) => {
  const token = bearer(c.req.header("Authorization"));
  const key = c.env.ADMIN_KEY;
  if (!key || !token || !(await safeEqual(token, key))) throw unauthorized();
  await next();
});

export const requireParticipant = createMiddleware<AppEnv>(async (c, next) => {
  const token = bearer(c.req.header("Authorization"));
  if (!token) throw unauthorized();
  const participant = await getParticipantByTokenHash(c.env.DB, await sha256Hex(token));
  if (!participant) throw unauthorized();
  c.set("participantId", participant.id);
  c.set("eventId", participant.event_id);
  await next();
});

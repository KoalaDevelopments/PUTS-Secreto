// @vitest-environment node
// End-to-end smoke test of the admin core against a running API THROUGH the Vite proxy
// (so it also proves the proxy injects ADMIN_KEY). Skipped unless ADMIN_SMOKE_URL is set:
//   API: cd api && npm run dev                          (http://localhost:8787)
//   Panel: cd admin && npm run dev                      (.env.local: API_BASE_URL + ADMIN_KEY)
//   ADMIN_SMOKE_URL=http://127.0.0.1:5173 npm test -- admin.integration
import { describe, expect, it } from "vitest";
import { createAdminApi } from "./admin";
import { ApiError } from "./errors";
import { checkDrawReadiness, groupExclusions } from "../utils/draw";
import { shareLinkFor } from "../utils/share";

const base = process.env.ADMIN_SMOKE_URL;
const fetcher = ((input: string, init?: RequestInit) => fetch(`${base}${input}`, init)) as typeof fetch;
const fail = (p: Promise<unknown>) => p.then(() => { throw new Error("expected rejection"); }, (e: ApiError) => e);

async function join(code: string, name: string) {
  const res = await fetcher(`/api/public/events/${code}/join`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ name }),
  });
  expect(res.status).toBe(201);
  return ((await res.json()) as { participant: { id: string } }).participant.id;
}

describe.skipIf(!base)("admin core against a real API", () => {
  const api = createAdminApi(fetcher);

  it("runs the full admin flow", async () => {
    const event = await api.createEvent({ name: "Smoke test", eventDate: "2026-12-24", suggestedValueCents: 10000 });
    try {
      expect(event.status).toBe("open");
      expect(shareLinkFor(event)).toMatch(new RegExp(`/j/${event.code}$`));
      expect((await api.listEvents()).some((e) => e.id === event.id)).toBe(true);

      const [a, b, c] = [await join(event.code, "Ana"), await join(event.code, "Bia"), await join(event.code, "Caio")];

      // a<->b and a->c: a can't give to anyone
      await api.addExclusion(event.id, { giverId: a!, receiverId: b! });
      const xs = await api.addExclusion(event.id, { giverId: a!, receiverId: c!, mutual: false });
      expect(groupExclusions(xs)).toHaveLength(2);

      const detail = await api.getEvent(event.id);
      expect(detail.participants).toHaveLength(3);
      expect(checkDrawReadiness(detail.participants, detail.exclusions).ready).toBe(false);
      const impossible = await fail(api.draw(event.id));
      expect(impossible.code).toBe("draw_impossible");

      const aToC = xs.find((x) => x.giverId === a && x.receiverId === c)!;
      await api.deleteExclusion(event.id, aToC.id);
      const d2 = await api.getEvent(event.id);
      // With only a<->b left, the server and the local pre-check must agree on feasibility.
      const local = checkDrawReadiness(d2.participants, d2.exclusions).ready;
      const drawn = await api.draw(event.id).then((e) => e, (e: ApiError) => e);
      expect(drawn instanceof ApiError ? false : drawn.status === "drawn").toBe(local);

      // reset, clear exclusions, draw for real
      if (!(drawn instanceof ApiError)) await api.resetDraw(event.id);
      for (const x of d2.exclusions) await api.deleteExclusion(event.id, x.id);
      expect((await api.draw(event.id)).status).toBe("drawn");
      expect((await fail(api.draw(event.id))).code).toBe("already_drawn");
      expect((await fail(api.removeParticipant(event.id, c!))).code).toBe("event_closed");

      expect(typeof (await api.reissueToken(event.id, b!))).toBe("string");
      expect((await api.updateEvent(event.id, { name: "Smoke 2" })).name).toBe("Smoke 2");

      const reopened = await api.resetDraw(event.id);
      expect(reopened.status).toBe("open");
      await api.removeParticipant(event.id, c!);
      expect((await api.getEvent(event.id)).participants).toHaveLength(2);
    } finally {
      await api.deleteEvent(event.id);
    }
    expect((await fail(api.getEvent(event.id))).code).toBe("not_found");
  });
});

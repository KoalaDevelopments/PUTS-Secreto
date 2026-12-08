import { env, exports } from "cloudflare:workers";
import app from "../src/index";
import { describe, expect, it } from "vitest";

const parseJson = (t: string) => { try { return t ? JSON.parse(t) : null; } catch { return null; } };
const ADMIN = { Authorization: "Bearer test-admin-key" };

async function call(method: string, path: string, opts: { body?: unknown; headers?: Record<string, string> } = {}) {
  const res = await exports.default.fetch(`https://secreto.example.test${path}`, {
    method,
    headers: { "Content-Type": "application/json", ...opts.headers },
    body: opts.body === undefined ? undefined : JSON.stringify(opts.body),
  });
  const text = await res.text();
  return { status: res.status, json: parseJson(text), headers: res.headers, text };
}

const admin = (method: string, path: string, body?: unknown) => call(method, `/admin${path}`, { body, headers: ADMIN });
const asP = (token: string, method: string, path: string, body?: unknown) =>
  call(method, `/me${path}`, { body, headers: { Authorization: `Bearer ${token}` } });

async function createEvent(body: Record<string, unknown> = { name: "Natal PUTS" }) {
  const r = await admin("POST", "/events", body);
  expect(r.status).toBe(201);
  return r.json.event;
}

async function join(code: string, name: string) {
  const r = await call("POST", `/public/events/${code}/join`, { body: { name } });
  expect(r.status).toBe(201);
  return r.json as { token: string; participant: { id: string; name: string } };
}

describe("health and auth", () => {
  it("health is public", async () => {
    expect((await call("GET", "/health")).json).toEqual({ ok: true });
  });

  it("admin requires the key", async () => {
    expect((await call("GET", "/admin/events")).status).toBe(401);
    expect((await call("GET", "/admin/events", { headers: { Authorization: "Bearer nope" } })).json.error.code).toBe(
      "unauthorized",
    );
    expect((await admin("GET", "/events")).status).toBe(200);
  });

  it("me requires a valid token", async () => {
    expect((await call("GET", "/me")).status).toBe(401);
    expect((await asP("garbage", "GET", "")).status).toBe(401);
  });

  it("unknown routes return the error shape", async () => {
    const r = await call("GET", "/nope");
    expect(r.status).toBe(404);
    expect(r.json.error.code).toBe("not_found");
  });
});

describe("admin events", () => {
  it("creates, reads, updates and deletes an event", async () => {
    const ev = await createEvent({ name: "  Natal  ", eventDate: "2026-12-24", suggestedValueCents: 10000 });
    expect(ev).toMatchObject({
      name: "Natal",
      eventDate: "2026-12-24",
      suggestedValueCents: 10000,
      currency: "BRL",
      status: "open",
      participantCount: 0,
      drawnAt: null,
    });
    expect(ev.code).toMatch(/^[A-HJKMNP-Z2-9]{6}$/);
    expect(ev.joinUrl).toBe(`https://secreto.example.test/j/${ev.code}`);

    const patched = await admin("PATCH", `/events/${ev.id}`, { suggestedValueCents: null, name: "Natal 2026" });
    expect(patched.json.event).toMatchObject({ name: "Natal 2026", suggestedValueCents: null, eventDate: "2026-12-24" });

    const list = await admin("GET", "/events");
    expect(list.json.events.map((e: { id: string }) => e.id)).toContain(ev.id);

    expect((await admin("DELETE", `/events/${ev.id}`)).status).toBe(204);
    expect((await admin("GET", `/events/${ev.id}`)).status).toBe(404);
  });

  it("validates input", async () => {
    const r = await admin("POST", "/events", { name: "", eventDate: "24/12/2026" });
    expect(r.status).toBe(400);
    expect(r.json.error.code).toBe("validation_error");
    expect(r.json.error.details.length).toBeGreaterThan(0);

    const bad = await exports.default.fetch("https://x/admin/events", { method: "POST", headers: ADMIN, body: "{" });
    expect(bad.status).toBe(400);
  });

  it("answers CORS preflight for the admin origin", async () => {
    const res = await exports.default.fetch("https://x/admin/events", {
      method: "OPTIONS",
      headers: {
        Origin: "http://localhost:5173",
        "Access-Control-Request-Method": "POST",
        "Access-Control-Request-Headers": "authorization,content-type",
      },
    });
    expect(res.status).toBe(204);
    expect(res.headers.get("Access-Control-Allow-Origin")).toBe("http://localhost:5173");
  });
});

describe("join and wishlist", () => {
  it("previews and joins by code (case-insensitive) and rejects duplicate names", async () => {
    const ev = await createEvent();
    const preview = await call("GET", `/public/events/${ev.code.toLowerCase()}`);
    expect(preview.status).toBe(200);
    expect(preview.json.event.id).toBe(ev.id);

    const a = await join(ev.code.toLowerCase(), "  João   Silva ");
    expect(a.participant.name).toBe("João Silva");
    expect(a.token.length).toBeGreaterThan(30);

    const dup = await call("POST", `/public/events/${ev.code}/join`, { body: { name: "joao silva" } });
    expect(dup.status).toBe(409);
    expect(dup.json.error.code).toBe("name_taken");

    expect((await call("GET", "/public/events/ZZZZZZ")).status).toBe(404);

    const meRes = await asP(a.token, "GET", "");
    expect(meRes.json.participant.id).toBe(a.participant.id);
    expect(meRes.json.event.participantCount).toBe(1);
    expect(meRes.json.participants).toHaveLength(1);
  });

  it("manages wishlist items and isolates them per participant", async () => {
    const ev = await createEvent();
    const a = await join(ev.code, "Ana");
    const b = await join(ev.code, "Bia");

    const created = await asP(a.token, "POST", "/wishlist", { title: "Livro", url: "https://example.com/livro" });
    expect(created.status).toBe(201);
    const item = created.json.item;
    expect(item).toMatchObject({ title: "Livro", url: "https://example.com/livro" });

    expect((await asP(a.token, "POST", "/wishlist", { title: "x", url: "javascript:alert(1)" })).status).toBe(400);
    const noUrl = await asP(a.token, "POST", "/wishlist", { title: "Meia", url: "" });
    expect(noUrl.json.item.url).toBeNull();

    const patched = await asP(a.token, "PATCH", `/wishlist/${item.id}`, { url: null });
    expect(patched.json.item).toMatchObject({ title: "Livro", url: null });

    // Bia can't touch Ana's items.
    expect((await asP(b.token, "PATCH", `/wishlist/${item.id}`, { title: "hack" })).status).toBe(404);
    expect((await asP(b.token, "DELETE", `/wishlist/${item.id}`)).status).toBe(404);
    expect((await asP(b.token, "GET", "/wishlist")).json.items).toEqual([]);

    expect((await asP(a.token, "GET", "/wishlist")).json.items).toHaveLength(2);
    expect((await asP(a.token, "DELETE", `/wishlist/${item.id}`)).status).toBe(204);
    expect((await asP(a.token, "GET", "/wishlist")).json.items).toHaveLength(1);

    const detail = await admin("GET", `/events/${ev.id}`);
    expect(detail.json.participants.find((p: { id: string }) => p.id === a.participant.id).wishlistCount).toBe(1);
  });

  it("caps the wishlist at 30 items", async () => {
    const ev = await createEvent();
    const a = await join(ev.code, "Ana");
    for (let i = 0; i < 30; i++) expect((await asP(a.token, "POST", "/wishlist", { title: `i${i}` })).status).toBe(201);
    expect((await asP(a.token, "POST", "/wishlist", { title: "too many" })).status).toBe(400);
  });
});

describe("exclusions and draw", () => {
  async function setup(names: string[]) {
    const ev = await createEvent();
    const people = [];
    for (const n of names) people.push(await join(ev.code, n));
    return { ev, people };
  }

  it("needs at least 3 participants", async () => {
    const { ev } = await setup(["A", "B"]);
    const r = await admin("POST", `/events/${ev.id}/draw`);
    expect(r.status).toBe(422);
    expect(r.json.error.code).toBe("draw_impossible");
  });

  it("match is unavailable before the draw", async () => {
    const { people } = await setup(["A", "B", "C"]);
    const r = await asP(people[0]!.token, "GET", "/match");
    expect(r.status).toBe(409);
    expect(r.json.error.code).toBe("not_drawn");
  });

  it("creates mutual exclusions idempotently and deletes them", async () => {
    const { ev, people } = await setup(["A", "B", "C"]);
    const [a, b] = people;
    const r1 = await admin("POST", `/events/${ev.id}/exclusions`, { giverId: a!.participant.id, receiverId: b!.participant.id });
    expect(r1.status).toBe(201);
    expect(r1.json.exclusions).toHaveLength(2);
    const r2 = await admin("POST", `/events/${ev.id}/exclusions`, { giverId: b!.participant.id, receiverId: a!.participant.id });
    expect(r2.json.exclusions).toHaveLength(2);

    expect(
      (await admin("POST", `/events/${ev.id}/exclusions`, { giverId: a!.participant.id, receiverId: a!.participant.id })).status,
    ).toBe(400);
    expect(
      (await admin("POST", `/events/${ev.id}/exclusions`, { giverId: a!.participant.id, receiverId: "nope" })).status,
    ).toBe(404);

    expect((await admin("DELETE", `/events/${ev.id}/exclusions/${r1.json.exclusions[0].id}`)).status).toBe(204);
    expect((await admin("GET", `/events/${ev.id}`)).json.exclusions).toHaveLength(1);
  });

  it("reports impossible draws caused by exclusions", async () => {
    const { ev, people } = await setup(["A", "B", "C"]);
    const [a, b, c] = people;
    // A can't give to B nor C.
    await admin("POST", `/events/${ev.id}/exclusions`, { giverId: a!.participant.id, receiverId: b!.participant.id, mutual: false });
    await admin("POST", `/events/${ev.id}/exclusions`, { giverId: a!.participant.id, receiverId: c!.participant.id, mutual: false });
    const r = await admin("POST", `/events/${ev.id}/draw`);
    expect(r.status).toBe(422);
    expect((await admin("GET", `/events/${ev.id}`)).json.event.status).toBe("open");
  });

  it("draws, exposes each match only to its giver, and locks the event", async () => {
    const { ev, people } = await setup(["Ana", "Bia", "Caio", "Duda", "Edu"]);
    const [ana, bia] = people;
    await admin("POST", `/events/${ev.id}/exclusions`, { giverId: ana!.participant.id, receiverId: bia!.participant.id });
    await asP(bia!.token, "POST", "/wishlist", { title: "Fone" });

    const drawn = await admin("POST", `/events/${ev.id}/draw`);
    expect(drawn.status).toBe(200);
    expect(drawn.json.event.status).toBe("drawn");
    expect(drawn.json.event.drawnAt).not.toBeNull();

    // Admin detail never includes assignments.
    const detail = await admin("GET", `/events/${ev.id}`);
    expect(JSON.stringify(detail.json)).not.toMatch(/receiver"|assignment/i);

    const receivers = new Set<string>();
    for (const p of people) {
      const m = await asP(p.token, "GET", "/match");
      expect(m.status).toBe(200);
      expect(m.json.receiver.id).not.toBe(p.participant.id);
      receivers.add(m.json.receiver.id);
      if (m.json.receiver.id === bia!.participant.id) {
        expect(m.json.wishlist.map((i: { title: string }) => i.title)).toEqual(["Fone"]);
      }
    }
    expect(receivers.size).toBe(5);
    expect((await asP(ana!.token, "GET", "/match")).json.receiver.id).not.toBe(bia!.participant.id);
    expect((await asP(bia!.token, "GET", "/match")).json.receiver.id).not.toBe(ana!.participant.id);

    // Locked after the draw.
    expect((await admin("POST", `/events/${ev.id}/draw`)).json.error.code).toBe("already_drawn");
    expect((await call("POST", `/public/events/${ev.code}/join`, { body: { name: "Atrasado" } })).json.error.code).toBe(
      "event_closed",
    );
    expect((await admin("DELETE", `/events/${ev.id}/participants/${ana!.participant.id}`)).json.error.code).toBe(
      "event_closed",
    );
    expect(
      (await admin("POST", `/events/${ev.id}/exclusions`, { giverId: people[2]!.participant.id, receiverId: people[3]!.participant.id }))
        .json.error.code,
    ).toBe("event_closed");

    // Wishlist still editable after the draw.
    expect((await asP(ana!.token, "POST", "/wishlist", { title: "Depois" })).status).toBe(201);

    // Reset reopens.
    const reset = await admin("POST", `/events/${ev.id}/reset-draw`);
    expect(reset.json.event).toMatchObject({ status: "open", drawnAt: null });
    expect((await asP(ana!.token, "GET", "/match")).status).toBe(409);
  });

  it("reissuing a token invalidates the old one", async () => {
    const { ev, people } = await setup(["A", "B", "C"]);
    const old = people[0]!;
    const r = await admin("POST", `/events/${ev.id}/participants/${old.participant.id}/token`);
    expect(r.status).toBe(200);
    expect((await asP(old.token, "GET", "")).status).toBe(401);
    expect((await asP(r.json.token, "GET", "")).json.participant.id).toBe(old.participant.id);
  });

  it("removing a participant cascades their data", async () => {
    const { ev, people } = await setup(["A", "B", "C"]);
    const [a, b] = people;
    await asP(a!.token, "POST", "/wishlist", { title: "x" });
    await admin("POST", `/events/${ev.id}/exclusions`, { giverId: a!.participant.id, receiverId: b!.participant.id });
    expect((await admin("DELETE", `/events/${ev.id}/participants/${a!.participant.id}`)).status).toBe(204);
    const detail = await admin("GET", `/events/${ev.id}`);
    expect(detail.json.participants).toHaveLength(2);
    expect(detail.json.exclusions).toHaveLength(0);
    expect((await asP(a!.token, "GET", "")).status).toBe(401);
  });
});

describe("deep links", () => {
  it("serves apple-app-site-association", async () => {
    const r = await call("GET", "/.well-known/apple-app-site-association");
    expect(r.headers.get("content-type")).toContain("application/json");
    expect(r.json.applinks.details[0]).toEqual({ appIDs: ["TEAM123.com.example.app"], components: [{ "/": "/j/*" }] });
  });

  it("serves assetlinks.json with every signing fingerprint", async () => {
    const r = await call("GET", "/.well-known/assetlinks.json");
    expect(r.json[0].target).toEqual({
      namespace: "android_app",
      package_name: "com.example.app",
      sha256_cert_fingerprints: ["AA:BB", "CC:DD", "EE:FF"],
    });
  });

  it("serves an escaped fallback page for /j/:code", async () => {
    const r = await call("GET", "/j/abc234");
    expect(r.text).toContain("ABC234");
    const xss = await call("GET", `/j/${encodeURIComponent("<script>")}`);
    expect(xss.text).not.toContain("<SCRIPT>");
  });
});

describe("web app", () => {
  const withAssets = (assets: (req: Request) => Response) => {
    const seen: string[] = [];
    const ASSETS = {
      fetch: async (input: RequestInfo | URL) => {
        const req = new Request(input);
        seen.push(new URL(req.url).pathname);
        return assets(req);
      },
    };
    return { env: { ...env, ASSETS }, seen };
  };

  it("serves the web app for invite links, keeping the URL", async () => {
    const { env: e, seen } = withAssets(
      () => new Response("<!doctype html><title>PUTS Secreto</title>", { headers: { "Content-Type": "text/html" } }),
    );
    const res = await app.request("https://secreto.example.test/j/ABC234", {}, e);
    expect(res.status).toBe(200);
    expect(await res.text()).toContain("<title>PUTS Secreto</title>");
    expect(res.headers.get("cache-control")).toBe("no-cache");
    expect(seen).toEqual(["/app/"]);
  });

  it("falls back to the static invite page when the web app is missing", async () => {
    const { env: e } = withAssets(() => new Response("nope", { status: 404 }));
    const res = await app.request("https://secreto.example.test/j/abc234", {}, e);
    expect(res.status).toBe(200);
    expect(await res.text()).toContain("ABC234");
  });

  it("redirects / to the web app when there is no landing page", async () => {
    const res = await exports.default.fetch("https://secreto.example.test/", { redirect: "manual" });
    expect(res.status).toBe(302);
    expect(res.headers.get("location")).toBe("/app/");
  });

  it("keeps JSON 404 for unknown paths", async () => {
    const r = await call("GET", "/nope");
    expect(r.status).toBe(404);
    expect(r.json.error.code).toBe("not_found");
  });
});

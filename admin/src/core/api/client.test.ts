import { describe, expect, it, vi } from "vitest";
import { request } from "./client";
import { ApiError } from "./errors";
import { createAdminApi } from "./admin";

const fail = (p: Promise<unknown>): Promise<ApiError> =>
  p.then(
    () => { throw new Error("expected rejection"); },
    (e: ApiError) => e,
  );

const json = (status: number, body?: unknown) =>
  new Response(body === undefined ? null : JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });

describe("request", () => {
  it("prefixes /api, sends JSON body and parses the response", async () => {
    const f = vi.fn().mockResolvedValue(json(201, { event: { id: "e1" } }));
    const res = await request("POST", "/admin/events", { body: { name: "X" } }, f);
    expect(res).toEqual({ event: { id: "e1" } });
    const [url, init] = f.mock.calls[0]!;
    expect(url).toBe("/api/admin/events");
    expect(init.method).toBe("POST");
    expect(init.headers["Content-Type"]).toBe("application/json");
    expect(init.body).toBe('{"name":"X"}');
  });

  it("never sends an Authorization header from the browser (the proxy adds it)", async () => {
    const f = vi.fn().mockResolvedValue(json(200, {}));
    await request("GET", "/admin/events", {}, f);
    expect(Object.keys(f.mock.calls[0]![1].headers)).not.toContain("Authorization");
  });

  it("returns undefined on 204", async () => {
    const f = vi.fn().mockResolvedValue(new Response(null, { status: 204 }));
    await expect(request("DELETE", "/admin/events/1", {}, f)).resolves.toBeUndefined();
  });

  it("maps the contract error body to ApiError", async () => {
    const f = vi.fn().mockResolvedValue(json(422, { error: { code: "draw_impossible", message: "Restrições impedem o sorteio" } }));
    const err = await fail(request("POST", "/admin/events/1/draw", {}, f));
    expect(err).toBeInstanceOf(ApiError);
    expect(err.code).toBe("draw_impossible");
    expect(err.status).toBe(422);
    expect(err.message).toBe("Restrições impedem o sorteio");
    expect(err.isClientError).toBe(true);
  });

  it("uses a PT-BR default when the server sends no message, and 'unknown' for unknown codes", async () => {
    const e1 = await fail(request("GET", "/x", {}, vi.fn().mockResolvedValue(json(401))));
    expect(e1.code).toBe("unauthorized");
    expect(e1.message).toMatch(/ADMIN_KEY/);
    const e2 = await fail(request("GET", "/x", {}, vi.fn().mockResolvedValue(json(409, { error: { code: "weird" } }))));
    expect(e2.code).toBe("unknown");
    const e3 = await fail(request("GET", "/x", {}, vi.fn().mockResolvedValue(new Response("<html>bad gateway", { status: 502 }))));
    expect(e3.code).toBe("unknown");
    expect(e3.status).toBe(502);
    expect(e3.isClientError).toBe(false);
  });

  it("maps fetch failures to network_error and rethrows aborts", async () => {
    const e = await fail(request("GET", "/x", {}, vi.fn().mockRejectedValue(new TypeError("Failed to fetch"))));
    expect(e.code).toBe("network_error");
    expect(e.status).toBe(0);
    const abort = new DOMException("aborted", "AbortError");
    await expect(request("GET", "/x", {}, vi.fn().mockRejectedValue(abort))).rejects.toBe(abort);
  });
});

describe("adminApi", () => {
  it("hits every contract route with the right method/path and unwraps payloads", async () => {
    const calls: string[] = [];
    const f = vi.fn(async (url: string, init: RequestInit) => {
      calls.push(`${init.method} ${url}`);
      if (init.method === "DELETE") return new Response(null, { status: 204 });
      if (url.endsWith("/token")) return json(200, { token: "t" });
      if (url.endsWith("/exclusions")) return json(201, { exclusions: [] });
      if (url === "/api/admin/events" && init.method === "GET") return json(200, { events: [] });
      return json(200, { event: { id: "e/1" }, participants: [], exclusions: [] });
    });
    const api = createAdminApi(f as unknown as typeof fetch);
    expect(await api.listEvents()).toEqual([]);
    await api.getEvent("e/1");
    expect(await api.createEvent({ name: "N" })).toEqual({ id: "e/1" });
    await api.updateEvent("e/1", { name: "M" });
    await api.deleteEvent("e/1");
    await api.removeParticipant("e/1", "p1");
    expect(await api.reissueToken("e/1", "p1")).toBe("t");
    expect(await api.addExclusion("e/1", { giverId: "a", receiverId: "b" })).toEqual([]);
    await api.deleteExclusion("e/1", "x1");
    await api.draw("e/1");
    await api.resetDraw("e/1");
    expect(calls).toEqual([
      "GET /api/admin/events",
      "GET /api/admin/events/e%2F1",
      "POST /api/admin/events",
      "PATCH /api/admin/events/e%2F1",
      "DELETE /api/admin/events/e%2F1",
      "DELETE /api/admin/events/e%2F1/participants/p1",
      "POST /api/admin/events/e%2F1/participants/p1/token",
      "POST /api/admin/events/e%2F1/exclusions",
      "DELETE /api/admin/events/e%2F1/exclusions/x1",
      "POST /api/admin/events/e%2F1/draw",
      "POST /api/admin/events/e%2F1/reset-draw",
    ]);
  });
});

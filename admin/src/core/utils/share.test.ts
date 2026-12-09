import { describe, expect, it } from "vitest";
import { formatEventDate, recoveryLinkFor, shareLinkFor, shareMessageFor } from "./share";

describe("share", () => {
  it("prefers the server joinUrl and falls back to BASE/j/CODE", () => {
    expect(shareLinkFor({ code: "ABC234", joinUrl: "https://x.test/j/ABC234" })).toBe("https://x.test/j/ABC234");
    expect(shareLinkFor({ code: "ABC234", joinUrl: "" })).toMatch(/^https?:\/\/.+\/j\/ABC234$/);
  });

  it("puts the recovery token in the link fragment, not the query", () => {
    const link = recoveryLinkFor({ code: "ABC234", joinUrl: "https://x.test/j/ABC234" }, "a-b_c");
    expect(link).toBe("https://x.test/j/ABC234#t=a-b_c");
    const url = new URL(link);
    expect(url.search).toBe("");
    expect(url.pathname).toBe("/j/ABC234");
    expect(recoveryLinkFor({ code: "ABC234", joinUrl: "" }, "tok")).toMatch(/\/j\/ABC234#t=tok$/);
  });

  it("formats calendar dates without timezone shift", () => {
    expect(formatEventDate("2026-12-24")).toBe("24/12/2026");
    expect(formatEventDate(null)).toBe("");
  });

  it("builds the invite message", () => {
    const msg = shareMessageFor({ name: "Natal PUTS", code: "ABC234", joinUrl: "https://s.test/j/ABC234", eventDate: "2026-12-24", suggestedValueCents: 10000 });
    expect(msg).toContain("Natal PUTS");
    expect(msg).toContain("24/12/2026");
    expect(msg.replace(/\s/g, " ")).toContain("R$ 100,00");
    expect(msg).toContain("https://s.test/j/ABC234");
    expect(msg).toContain("ABC234");
    const bare = shareMessageFor({ name: "X", code: "C", joinUrl: "u", eventDate: null, suggestedValueCents: null });
    expect(bare).not.toContain("📅");
    expect(bare).not.toContain("💰");
  });
});

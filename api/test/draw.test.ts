import { describe, expect, it } from "vitest";
import { draw } from "../src/draw";

const ids = (n: number) => Array.from({ length: n }, (_, i) => `p${i}`);

function assertValid(participants: string[], exclusions: { giverId: string; receiverId: string }[], a: Map<string, string>) {
  expect(a.size).toBe(participants.length);
  expect(new Set(a.values()).size).toBe(participants.length);
  for (const [g, r] of a) {
    expect(g).not.toBe(r);
    expect(participants).toContain(r);
    expect(exclusions.some((e) => e.giverId === g && e.receiverId === r)).toBe(false);
  }
}

describe("draw", () => {
  it("rejects fewer than 3 participants", () => {
    expect(draw({ participantIds: ids(2), exclusions: [] })).toEqual({ ok: false, reason: "too_few_participants" });
  });

  it("produces a valid derangement for many sizes", () => {
    for (let n = 3; n <= 40; n++) {
      for (let k = 0; k < 20; k++) {
        const p = ids(n);
        const r = draw({ participantIds: p, exclusions: [] });
        expect(r.ok).toBe(true);
        if (r.ok) assertValid(p, [], r.assignments);
      }
    }
  });

  it("respects mutual couple exclusions", () => {
    const p = ids(8);
    const ex = [
      { giverId: "p0", receiverId: "p1" }, { giverId: "p1", receiverId: "p0" },
      { giverId: "p2", receiverId: "p3" }, { giverId: "p3", receiverId: "p2" },
      { giverId: "p4", receiverId: "p5" }, { giverId: "p5", receiverId: "p4" },
    ];
    for (let k = 0; k < 200; k++) {
      const r = draw({ participantIds: p, exclusions: ex });
      expect(r.ok).toBe(true);
      if (r.ok) assertValid(p, ex, r.assignments);
    }
  });

  it("finds the single valid solution under heavy constraints (matching fallback)", () => {
    // 10 people, everyone can only give to the next one: only the cycle p0->p1->...->p9->p0 is valid.
    const p = ids(10);
    const ex = [];
    for (let i = 0; i < 10; i++) for (let j = 0; j < 10; j++) {
      if (i !== j && j !== (i + 1) % 10) ex.push({ giverId: `p${i}`, receiverId: `p${j}` });
    }
    const r = draw({ participantIds: p, exclusions: ex });
    expect(r.ok).toBe(true);
    if (r.ok) for (let i = 0; i < 10; i++) expect(r.assignments.get(`p${i}`)).toBe(`p${(i + 1) % 10}`);
  });

  it("reports impossible when exclusions block everyone", () => {
    // p0 can't give to anyone.
    const p = ids(4);
    const ex = [{ giverId: "p0", receiverId: "p1" }, { giverId: "p0", receiverId: "p2" }, { giverId: "p0", receiverId: "p3" }];
    expect(draw({ participantIds: p, exclusions: ex })).toEqual({ ok: false, reason: "impossible" });
  });

  it("reports impossible for Hall violations that per-node checks miss", () => {
    // p0 and p1 may only give to p2: everyone has options but no perfect matching exists.
    const p = ids(5);
    const ex = ["p3", "p4", "p1"].map((r) => ({ giverId: "p0", receiverId: r }))
      .concat(["p3", "p4", "p0"].map((r) => ({ giverId: "p1", receiverId: r })));
    expect(draw({ participantIds: p, exclusions: ex })).toEqual({ ok: false, reason: "impossible" });
  });

  it("is roughly uniform over derangements of 4 (9 possible)", () => {
    const counts = new Map<string, number>();
    const N = 9000;
    for (let k = 0; k < N; k++) {
      const r = draw({ participantIds: ids(4), exclusions: [] });
      if (!r.ok) throw new Error("unexpected");
      const key = ids(4).map((g) => r.assignments.get(g)).join(",");
      counts.set(key, (counts.get(key) ?? 0) + 1);
    }
    expect(counts.size).toBe(9);
    for (const c of counts.values()) expect(c).toBeGreaterThan(N / 9 * 0.8);
  });
});

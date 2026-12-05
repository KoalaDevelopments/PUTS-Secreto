import { describe, expect, it } from "vitest";
import { checkDrawReadiness, groupExclusions } from "./draw";

const ppl = (...ids: string[]) => ids.map((id) => ({ id }));
const ex = (pairs: [string, string][]) => pairs.map(([g, r], i) => ({ id: `x${i}`, giverId: g, receiverId: r }));
const both = (a: string, b: string): [string, string][] => [[a, b], [b, a]];

/** Brute force: does any derangement avoid the exclusions? (oracle for small n) */
function bruteForce(ids: string[], blocked: Set<string>): boolean {
  const used = new Array(ids.length).fill(false);
  const go = (i: number): boolean => {
    if (i === ids.length) return true;
    for (let j = 0; j < ids.length; j++) {
      if (used[j] || i === j || blocked.has(`${ids[i]}>${ids[j]}`)) continue;
      used[j] = true;
      if (go(i + 1)) return true;
      used[j] = false;
    }
    return false;
  };
  return go(0);
}

describe("checkDrawReadiness", () => {
  it("needs at least 3 people", () => {
    expect(checkDrawReadiness(ppl("a", "b"), [])).toEqual({ ready: false, issues: [{ kind: "too_few_participants", count: 2 }] });
    expect(checkDrawReadiness(ppl("a", "b", "c"), []).ready).toBe(true);
  });

  it("flags someone who can't give or receive", () => {
    const r = checkDrawReadiness(ppl("a", "b", "c"), ex([["a", "b"], ["a", "c"]]));
    expect(r.issues).toContainEqual({ kind: "cannot_give", participantId: "a" });
    const r2 = checkDrawReadiness(ppl("a", "b", "c"), ex([["b", "a"], ["c", "a"]]));
    expect(r2.issues).toContainEqual({ kind: "cannot_receive", participantId: "a" });
  });

  it("detects global impossibility that per-person checks miss", () => {
    // 3 people, a can't draw b, b can't draw c, c can't draw a -> only the cycle a->c->b->a remains: valid
    expect(checkDrawReadiness(ppl("a", "b", "c"), ex([["a", "b"], ["b", "c"], ["c", "a"]])).ready).toBe(true);
    // add a->c: a can't give at all
    expect(checkDrawReadiness(ppl("a", "b", "c"), ex([["a", "b"], ["b", "c"], ["c", "a"], ["a", "c"]])).ready).toBe(false);
    // 4 people, a,b,c all blocked from each other (mutual): all three must give to d -> impossible, but each node still has an edge
    const r = checkDrawReadiness(ppl("a", "b", "c", "d"), ex([...both("a", "b"), ...both("b", "c"), ...both("a", "c")]));
    expect(r).toEqual({ ready: false, issues: [{ kind: "no_valid_assignment" }] });
  });

  it("agrees with brute force on random cases", () => {
    let seed = 42;
    const rand = () => ((seed = (seed * 1103515245 + 12345) % 2 ** 31) / 2 ** 31);
    for (let t = 0; t < 400; t++) {
      const n = 3 + Math.floor(rand() * 5);
      const ids = Array.from({ length: n }, (_, i) => `p${i}`);
      const pairs: [string, string][] = [];
      for (const g of ids) for (const r of ids) if (g !== r && rand() < 0.4) pairs.push([g, r]);
      const expected = bruteForce(ids, new Set(pairs.map(([g, r]) => `${g}>${r}`)));
      expect(checkDrawReadiness(ppl(...ids), ex(pairs)).ready).toBe(expected);
    }
  });
});

describe("groupExclusions", () => {
  it("merges both directions into one mutual pair", () => {
    const xs = ex([["a", "b"], ["c", "d"], ["b", "a"]]);
    expect(groupExclusions(xs)).toEqual([
      { aId: "a", bId: "b", mutual: true, exclusionIds: ["x0", "x2"] },
      { aId: "c", bId: "d", mutual: false, exclusionIds: ["x1"] },
    ]);
  });
});

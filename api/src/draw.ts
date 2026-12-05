import { shuffle } from "./crypto";

export interface DrawInput {
  participantIds: string[];
  /** Pairs where `giverId` must NOT draw `receiverId`. */
  exclusions: { giverId: string; receiverId: string }[];
}

export type DrawResult =
  | { ok: true; assignments: Map<string, string> }
  | { ok: false; reason: "too_few_participants" | "impossible" };

const REJECTION_ATTEMPTS = 2000;

/**
 * Assigns each giver exactly one receiver: a permutation with no fixed points that avoids
 * every excluded pair.
 *
 * 1. Rejection sampling: shuffle receivers and accept the first valid permutation. This is
 *    uniform over all valid draws and succeeds fast in normal groups (~1/e of random
 *    permutations have no fixed points; a few couple exclusions barely change that).
 * 2. Fallback for heavily constrained groups: bipartite perfect matching (Kuhn's augmenting
 *    paths) with randomized order. Polynomial, and exact: if no perfect matching exists,
 *    no valid draw exists, so `impossible` is a proof, not a timeout.
 */
export function draw({ participantIds, exclusions }: DrawInput): DrawResult {
  const ids = [...new Set(participantIds)];
  if (ids.length < 3) return { ok: false, reason: "too_few_participants" };

  const blocked = new Map<string, Set<string>>();
  for (const id of ids) blocked.set(id, new Set([id]));
  for (const { giverId, receiverId } of exclusions) blocked.get(giverId)?.add(receiverId);
  const allowed = (giver: string, receiver: string) => !blocked.get(giver)!.has(receiver);

  for (let attempt = 0; attempt < REJECTION_ATTEMPTS; attempt++) {
    const receivers = shuffle(ids);
    if (ids.every((giver, i) => allowed(giver, receivers[i]!))) {
      return { ok: true, assignments: new Map(ids.map((g, i) => [g, receivers[i]!])) };
    }
  }

  const options = new Map(ids.map((g) => [g, shuffle(ids.filter((r) => allowed(g, r)))]));
  const giverOf = new Map<string, string>(); // receiver -> giver

  const augment = (giver: string, seen: Set<string>): boolean => {
    for (const receiver of options.get(giver)!) {
      if (seen.has(receiver)) continue;
      seen.add(receiver);
      const current = giverOf.get(receiver);
      if (current === undefined || augment(current, seen)) {
        giverOf.set(receiver, giver);
        return true;
      }
    }
    return false;
  };

  for (const giver of shuffle(ids)) {
    if (!augment(giver, new Set())) return { ok: false, reason: "impossible" };
  }

  const assignments = new Map<string, string>();
  for (const [receiver, giver] of giverOf) assignments.set(giver, receiver);
  return { ok: true, assignments };
}

import type { Exclusion, Participant } from "../api/contract";

export interface ExclusionPair {
  /** Participant ids, in the order of the first row seen. */
  aId: string;
  bId: string;
  /** true when both directions (a->b and b->a) exist. */
  mutual: boolean;
  /** Exclusion ids to delete to remove the whole pair. */
  exclusionIds: string[];
}

/** Groups directional rows into pairs so a mutual block shows (and is removed) as one item. */
export function groupExclusions(exclusions: Exclusion[]): ExclusionPair[] {
  const byKey = new Map<string, Exclusion>();
  for (const x of exclusions) byKey.set(`${x.giverId}>${x.receiverId}`, x);
  const seen = new Set<string>();
  const pairs: ExclusionPair[] = [];
  for (const x of exclusions) {
    if (seen.has(x.id)) continue;
    seen.add(x.id);
    const back = byKey.get(`${x.receiverId}>${x.giverId}`);
    if (back && !seen.has(back.id)) {
      seen.add(back.id);
      pairs.push({ aId: x.giverId, bId: x.receiverId, mutual: true, exclusionIds: [x.id, back.id] });
    } else {
      pairs.push({ aId: x.giverId, bId: x.receiverId, mutual: false, exclusionIds: [x.id] });
    }
  }
  return pairs;
}

export type DrawIssue =
  | { kind: "too_few_participants"; count: number }
  | { kind: "cannot_give"; participantId: string }   // excluded from everyone else
  | { kind: "cannot_receive"; participantId: string } // everyone else is blocked from giving to them
  | { kind: "no_valid_assignment" };                  // locally fine, globally impossible

export interface DrawReadiness {
  ready: boolean;
  issues: DrawIssue[];
}

export const MIN_PARTICIPANTS = 3;

/**
 * Client-side pre-check of the server draw, for UX only (the server stays authoritative and
 * may still return 422 draw_impossible). A valid draw is a permutation with no fixed points
 * that avoids every exclusion, i.e. a perfect matching in the bipartite graph giver -> receiver
 * (self and excluded edges removed). Checked exactly with Kuhn's augmenting paths: O(V*E), fine for alpha sizes.
 */
export function checkDrawReadiness(participants: Pick<Participant, "id">[], exclusions: Pick<Exclusion, "giverId" | "receiverId">[]): DrawReadiness {
  const n = participants.length;
  if (n < MIN_PARTICIPANTS) return { ready: false, issues: [{ kind: "too_few_participants", count: n }] };

  const ids = participants.map((p) => p.id);
  const blocked = new Set(exclusions.map((x) => `${x.giverId}>${x.receiverId}`));
  const adj: number[][] = ids.map((g, i) => ids.flatMap((r, j) => (i !== j && !blocked.has(`${g}>${r}`) ? [j] : [])));

  const issues: DrawIssue[] = [];
  const inDegree = new Array<number>(n).fill(0);
  adj.forEach((targets, i) => {
    if (targets.length === 0) issues.push({ kind: "cannot_give", participantId: ids[i]! });
    for (const j of targets) inDegree[j]!++;
  });
  inDegree.forEach((d, j) => {
    if (d === 0) issues.push({ kind: "cannot_receive", participantId: ids[j]! });
  });
  if (issues.length) return { ready: false, issues };

  const matchOfReceiver = new Array<number>(n).fill(-1);
  const tryAssign = (g: number, visited: boolean[]): boolean => {
    for (const r of adj[g]!) {
      if (visited[r]) continue;
      visited[r] = true;
      if (matchOfReceiver[r] === -1 || tryAssign(matchOfReceiver[r]!, visited)) {
        matchOfReceiver[r] = g;
        return true;
      }
    }
    return false;
  };
  for (let g = 0; g < n; g++) {
    if (!tryAssign(g, new Array<boolean>(n).fill(false))) return { ready: false, issues: [{ kind: "no_valid_assignment" }] };
  }
  return { ready: true, issues: [] };
}

// @vitest-environment node
import { existsSync, readFileSync } from "node:fs";
import { resolve } from "node:path";
import { describe, expect, it } from "vitest";

// admin/src/core/api/contract.ts is a copy of api/src/contract.ts. Fails if they drift
// (skipped when the api/ folder isn't in this checkout).
// vitest runs from admin/ (cwd); import.meta.url is not a file: URL under jsdom.
const local = resolve(process.cwd(), "src/core/api/contract.ts");
const source = resolve(process.cwd(), "../api/src/contract.ts");
const body = (p: string) => readFileSync(p, "utf8").split("\n").slice(1).join("\n"); // ignore header comment

describe.skipIf(!existsSync(source))("contract copy", () => {
  it("matches api/src/contract.ts", () => {
    expect(body(local)).toBe(body(source));
  });
});

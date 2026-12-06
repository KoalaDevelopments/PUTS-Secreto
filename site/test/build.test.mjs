import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";
import { build, renderDownloads, renderTags } from "../build.mjs";

const dist = new URL("../dist/", import.meta.url).pathname;

test("build renders every placeholder and KODev tag", () => {
  const { html } = build();
  assert.doesNotMatch(html, /\{\{|<kd-/);
  assert.match(html, /class="kd-mesh/);
  assert.match(html, /class="kd-logo kd-logo--white/);
  assert.match(html, /class="kd-grafismo kd-grafismo--fill kd-grafismo--primary lp-band/);
  assert.match(html, /href="mailto:contact@koaladevelopments\.com/);
});

test("every local asset the page references exists in dist", () => {
  const html = readFileSync(join(dist, "index.html"), "utf8");
  const refs = [...html.matchAll(/(?:src|href)="(\/assets\/landing\/[^"]+)"/g)].map((m) => m[1]);
  assert.ok(refs.length >= 6);
  for (const ref of refs) assert.ok(existsSync(join(dist, ref)), `missing ${ref}`);
});

test("assets stay under /assets/landing so they never collide with the web app at /app/", () => {
  const html = readFileSync(join(dist, "index.html"), "utf8");
  for (const m of html.matchAll(/(?:src|href)="(\/[^"]*)"/g)) {
    assert.ok(m[1] === "/" || m[1].startsWith("/assets/landing/") || m[1] === "/app/", `unexpected path ${m[1]}`);
  }
});

test("a missing store link shows a disabled button, never a link", () => {
  const out = renderDownloads({ android: null, ios: null, windows: null, web: "/app/" });
  const android = out.split("</li>")[0];
  assert.match(android, /aria-disabled="true">Em breve</);
  assert.doesNotMatch(android, /href=/);
  assert.match(out, /href="\/app\/">Abrir versão web</);
});

test("external store links open as plain links with rel=noopener and are escaped", () => {
  const out = renderDownloads({ android: 'https://example.test/a?x=1&y="2"', ios: null, windows: null, web: null });
  assert.match(out, /href="https:\/\/example\.test\/a\?x=1&amp;y=&quot;2&quot;" rel="noopener"/);
});

test("unknown KODev tags fail the build", () => {
  assert.throws(() => renderTags("<kd-nope></kd-nope>"), /Unknown KODev tag/);
});

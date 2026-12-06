import { Hono } from "hono";
import type { AppEnv } from "./env";
import { normalizeCode } from "./crypto";

const list = (v: string | undefined) =>
  (v ?? "")
    .split(",")
    .map((s) => s.trim())
    .filter(Boolean);

export const wellKnown = new Hono<AppEnv>();

// iOS Universal Links. APPLE_APP_IDS = "TEAMID.bundle.id[,TEAMID.other.id]"
wellKnown.get("/.well-known/apple-app-site-association", (c) =>
  c.json({
    applinks: {
      details: [{ appIDs: list(c.env.APPLE_APP_IDS), components: [{ "/": "/j/*" }] }],
    },
  }),
);

// Android App Links.
wellKnown.get("/.well-known/assetlinks.json", (c) => {
  const pkg = c.env.ANDROID_PACKAGE;
  if (!pkg) return c.json([]);
  return c.json([
    {
      relation: ["delegate_permission/common.handle_all_urls"],
      target: {
        namespace: "android_app",
        package_name: pkg,
        sha256_cert_fingerprints: list(c.env.ANDROID_SHA256_FINGERPRINTS),
      },
    },
  ]);
});

const escapeHtml = (s: string) =>
  s.replace(/[&<>"']/g, (ch) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[ch]!);

// Invite link opened in a browser (app not installed, or a desktop): serve the
// Flutter web app in place, which reads the code from the URL. The URL stays
// /j/CODE, so it can be shared again as is. Without assets (tests, older
// deploys) it falls back to a static page with the code.
wellKnown.get("/j/:code", async (c) => {
  if (c.env.ASSETS) {
    const app = await c.env.ASSETS.fetch(new URL("/app/", c.req.url));
    if (app.ok) {
      const res = new Response(app.body, app);
      // The same HTML is served under many URLs; let the browser revalidate.
      res.headers.set("Cache-Control", "no-cache");
      return res;
    }
  }
  const code = escapeHtml(normalizeCode(c.req.param("code")).slice(0, 12));
  return c.html(`<!doctype html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>PUTS Secreto</title>
<style>body{font-family:system-ui,sans-serif;max-width:28rem;margin:4rem auto;padding:0 1rem;text-align:center}
code{font-size:2rem;letter-spacing:.3rem;display:block;margin:1rem 0}</style></head>
<body><h1>PUTS Secreto</h1><p>Você foi convidado para um amigo secreto. Abra o app PUTS Secreto e use o código:</p>
<code>${code}</code></body></html>`);
});

// "/" only reaches the Worker when there is no landing page asset: send people to the web app.
wellKnown.get("/", (c) => c.redirect("/app/", 302));

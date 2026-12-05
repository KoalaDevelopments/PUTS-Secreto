# PUTS Secreto API

Cloudflare Worker (Hono + D1) behind the app and the admin panel. Contract: [CONTRACT.md](CONTRACT.md).

## Local development

```sh
cd api
npm install
cp .dev.vars.example .dev.vars          # sets ADMIN_KEY for local dev
npm run db:migrate:local
npm run dev                             # http://localhost:8787
```

```sh
curl -X POST localhost:8787/admin/events \
  -H 'Authorization: Bearer dev-admin-key-change-me' -H 'Content-Type: application/json' \
  -d '{"name":"Natal PUTS","eventDate":"2026-12-24","suggestedValueCents":10000}'
```

## Tests

```sh
npm test            # runs inside workerd with a fresh local D1 (vitest + @cloudflare/vitest-plugin)
npm run typecheck
```

After changing `wrangler.jsonc`, run `npm run types` to regenerate `worker-configuration.d.ts`.

## First deploy (one time)

```sh
npx wrangler login
npx wrangler d1 create puts-secreto          # copy database_id into wrangler.jsonc
npm run db:migrate:remote
npx wrangler secret put ADMIN_KEY            # long random string, e.g. `openssl rand -base64 32`
npm run deploy
```

Then in the Cloudflare dashboard: Workers & Pages → `puts-secreto-api` → Settings → Domains & Routes → Add → Custom Domain → `secreto.puts.koaladevelopments.com`. The Custom Domain gets its own certificate, so the two-level subdomain works without Advanced Certificate Manager.

## Deep links

Fill these `vars` in `wrangler.jsonc` and redeploy:

| Var | Value |
|---|---|
| `APPLE_APP_IDS` | `<TEAM_ID>.com.koaladevelopments.puts.secreto` |
| `ANDROID_PACKAGE` | `com.koaladevelopments.puts.secreto` |
| `ANDROID_SHA256_FINGERPRINTS` | App signing key SHA-256 from Play Console (Setup → App signing), comma-separated if more than one |

Verify: `https://secreto.puts.koaladevelopments.com/.well-known/apple-app-site-association` and `/.well-known/assetlinks.json`.

## Notes

- The draw is uniform random (rejection sampling) with an exact bipartite-matching fallback for heavily constrained groups, so `draw_impossible` really means impossible.
- Participant tokens are stored only as SHA-256 hashes.
- The admin never sees the draw result through the API.

# PUTS Secreto API: contract v1

Status: **v1, alpha**. This is the source of truth for the admin panel (`admin/`) and the Flutter app (repo root).
Shapes are also exported as TypeScript types in [`src/contract.ts`](src/contract.ts).

- Runtime: Cloudflare Workers + Hono, storage on D1.
- Base URL (prod): `https://secreto.puts.koaladevelopments.com` (subject to change). Local: `http://localhost:8787` (`wrangler dev`).
- All bodies are JSON (`Content-Type: application/json`). All timestamps are ISO 8601 UTC strings. Dates without time are `YYYY-MM-DD`.
- Money is an integer in **cents** plus `currency` (always `"BRL"` in v1).
- IDs are opaque strings (UUID v4). Do not parse them.

## Auth

| Scope | Routes | Header |
|---|---|---|
| Admin | `/admin/*` | `Authorization: Bearer <ADMIN_KEY>` (Worker secret `ADMIN_KEY`) |
| Participant | `/me/*` | `Authorization: Bearer <participantToken>` |
| Public | `/public/*`, `/health`, `/.well-known/*`, `/j/:code` | none |

**Participant token (device token).** Returned once by `POST /public/events/:code/join`. The app must store it in secure storage (`flutter_secure_storage`). The server only stores a SHA-256 hash, so it cannot be recovered; the admin can issue a new one (which invalidates the old one) with `POST /admin/events/:eventId/participants/:participantId/token`.
A token belongs to exactly one participant in one event. An app that joins several events keeps one token per event.

## Errors

Every non-2xx response has this body:

```json
{ "error": { "code": "validation_error", "message": "human readable, PT-BR" } }
```

| HTTP | `code` | When |
|---|---|---|
| 400 | `validation_error` | Body or params invalid. May include `details` (array). |
| 401 | `unauthorized` | Missing or wrong admin key / participant token. |
| 404 | `not_found` | Event, participant, item or exclusion doesn't exist (or isn't yours). |
| 409 | `name_taken` | Join with a name already used in the event (case- and accent-insensitive). |
| 409 | `event_closed` | Join, remove participant or change exclusions after the draw. |
| 409 | `already_drawn` | `POST /draw` on an event already drawn. |
| 409 | `not_drawn` | `GET /me/match` before the draw. |
| 422 | `draw_impossible` | Fewer than 3 participants, or exclusions make a valid draw impossible. |
| 500 | `internal_error` | Unexpected server error. |

## Models

```ts
type EventStatus = "open" | "drawn";

interface Event {
  id: string;
  name: string;
  code: string;                    // 6 chars, A-Z and 2-9, no ambiguous chars (0/O, 1/I/L). Case-insensitive on input.
  eventDate: string | null;        // "YYYY-MM-DD"
  suggestedValueCents: number | null;
  currency: "BRL";
  status: EventStatus;
  participantCount: number;
  createdAt: string;
  drawnAt: string | null;
  joinUrl: string;                 // `${BASE_URL}/j/${code}` (deep link)
}

interface Participant {
  id: string;
  name: string;                    // trimmed, 1..40 chars
  joinedAt: string;
}

interface AdminParticipant extends Participant {
  wishlistCount: number;
}

interface Exclusion {
  id: string;
  giverId: string;                 // this participant...
  receiverId: string;              // ...can NOT draw this one
}

interface WishlistItem {
  id: string;
  title: string;                   // trimmed, 1..120 chars
  url: string | null;              // http(s) only, <= 2048 chars
  createdAt: string;
  updatedAt: string;
}
```

Exclusions are directional ("X can't draw Y"). To block a couple both ways, send `mutual: true` (default) and two rows are created.

## Admin routes

All require `Authorization: Bearer <ADMIN_KEY>`.

### `GET /admin/events`
→ `200 { events: Event[] }` (newest first)

### `POST /admin/events`
Body: `{ name: string, eventDate?: string | null, suggestedValueCents?: number | null }`
→ `201 { event: Event }`

### `GET /admin/events/:eventId`
→ `200 { event: Event, participants: AdminParticipant[], exclusions: Exclusion[] }`
The draw result is **never** exposed to the admin (the admin may also be a participant).

### `PATCH /admin/events/:eventId`
Body: any subset of `{ name, eventDate, suggestedValueCents }`. Allowed after the draw.
→ `200 { event: Event }`

### `DELETE /admin/events/:eventId`
Deletes the event and everything in it. → `204`

### `DELETE /admin/events/:eventId/participants/:participantId`
Only while `status = "open"` (else `409 event_closed`). Also deletes their wishlist and exclusions. → `204`

### `POST /admin/events/:eventId/participants/:participantId/token`
Issues a new participant token and invalidates the previous one (lost phone, reinstall).
→ `200 { token: string }`

The admin panel hands it to the participant as a recovery link, `<joinUrl>#t=<token>`. The token goes in the URL fragment so it never reaches the server (or its request logs); the app reads it, checks it with `GET /me` and stores it. Same paths as the invite link, so Universal Links / App Links already match.

### `POST /admin/events/:eventId/exclusions`
Body: `{ giverId: string, receiverId: string, mutual?: boolean /* default true */ }`
Only while `status = "open"`. `giverId !== receiverId`. Duplicates are ignored (idempotent).
→ `201 { exclusions: Exclusion[] }` (all exclusions of the event after the change)

### `DELETE /admin/events/:eventId/exclusions/:exclusionId`
Only while `status = "open"`. → `204`

### `POST /admin/events/:eventId/draw`
Runs the draw on the server. Every participant gives to exactly one other and receives from exactly one; nobody draws themselves; exclusions are respected. Random among valid solutions.
Errors: `409 already_drawn`, `422 draw_impossible`.
→ `200 { event: Event }` (status `"drawn"`)

### `POST /admin/events/:eventId/reset-draw`
Deletes the draw result and reopens the event (alpha safety valve). → `200 { event: Event }`

## Public routes

### `GET /public/events/:code`
Preview before joining.
→ `200 { event: Event }`

### `POST /public/events/:code/join`
Body: `{ name: string }`
Errors: `404 not_found`, `409 name_taken`, `409 event_closed`.
→ `201 { token: string, participant: Participant, event: Event }`

### `GET /j/:code`
Deep link target (`https://<BASE_URL>/j/ABC234`). If the app is installed, the OS opens it via Universal Links / App Links and the app reads `code` from the path. Otherwise the Worker serves a small HTML page with the code and store links.

### `GET /.well-known/apple-app-site-association` and `GET /.well-known/assetlinks.json`
Served by the Worker from config (`APPLE_APP_IDS`, `ANDROID_PACKAGE`, `ANDROID_SHA256_FINGERPRINTS`). Path pattern: `/j/*`.

### `GET /health`
→ `200 { ok: true }`

## Participant routes

All require `Authorization: Bearer <participantToken>`. The token identifies both the participant and the event.

### `GET /me`
→ `200 { participant: Participant, event: Event, participants: Participant[] }`
`participants` = everyone in the event (names only), for a "who joined" list.

### `GET /me/wishlist`
→ `200 { items: WishlistItem[] }` (oldest first)

### `POST /me/wishlist`
Body: `{ title: string, url?: string | null }`
Max 30 items per participant (`400 validation_error` above that). Allowed before and after the draw.
→ `201 { item: WishlistItem }`

### `PATCH /me/wishlist/:itemId`
Body: any subset of `{ title, url }`. → `200 { item: WishlistItem }`

### `DELETE /me/wishlist/:itemId`
→ `204`

### `GET /me/match`
Who I drew and their current wishlist. Errors: `409 not_drawn`.
→ `200 { receiver: Participant, wishlist: WishlistItem[] }`

## Flow summary

1. Admin `POST /admin/events` and shares `event.code` / `event.joinUrl`.
2. App opens `/j/:code` or the user types the code; app calls `GET /public/events/:code` to preview, then `POST /public/events/:code/join` with the name and stores `token`.
3. Participant manages `/me/wishlist`.
4. Admin sets exclusions and calls `POST /admin/events/:id/draw`.
5. App calls `GET /me/match` (on `409 not_drawn` show "aguardando sorteio").

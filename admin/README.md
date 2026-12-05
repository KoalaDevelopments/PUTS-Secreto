# PUTS Secreto · Admin panel

Local-only admin panel (React + Vite + TS) to create secret-santa events, manage participants and exclusions, and trigger the server-side draw. Talks to the API `/admin/*` routes (contract: `api/CONTRACT.md`).

## Run

```bash
cd admin
npm install
cp .env.example .env.local   # fill ADMIN_KEY (same as the Worker secret) and API_BASE_URL
npm run dev                  # http://127.0.0.1:5173
```

`npm test` (vitest), `npm run typecheck`.

Smoke test against a real API (through the proxy): run the API with `wrangler dev`, the panel with `npm run dev`, then `ADMIN_SMOKE_URL=http://127.0.0.1:5173 npm test -- admin.integration`.

## How the admin key is protected

The browser only calls same-origin `/api/*`. The Vite dev/preview server proxies it to `API_BASE_URL` and adds `Authorization: Bearer ADMIN_KEY` (see `vite.config.ts`). The key lives only in `.env.local` (git-ignored) and never enters the JS bundle, and the API needs no CORS. Consequence: the panel must be served by `npm run dev` or `npm run preview`; a static `dist/` on another host won't authenticate.

## Structure

```
src/
  core/   Core track: API client, contract types, hooks, validation, utils. Never imports ui/.
    index.ts        ← the only entry point ui/ may import (alias "@core")
    api/            contract.ts (copy of api/src/contract.ts), client.ts, admin.ts, errors.ts
    hooks/          TanStack Query hooks
    validation/     zod schemas + validate() -> { ok, data } | { ok, errors: { field: msg } }
    utils/          money (BRL/cents), share (link, invite message, clipboard), draw (pre-check, pairs)
  ui/     UI track: screens, components, styles.
  App.tsx, main.tsx
```

## Core API (from `@core`)

| Hook | Does | Notes |
|---|---|---|
| `useEvents()` | list events | |
| `useEvent(id)` | `{ event, participants, exclusions }` | idle when `id` is undefined |
| `useCreateEvent()` | `mutate(CreateEventRequest)` | pair with `validate(eventFormSchema, formValues)` |
| `useUpdateEvent(id)` | `mutate(UpdateEventRequest)` | allowed after the draw |
| `useDeleteEvent()` | `mutate(eventId)` | |
| `useRemoveParticipant(id)` | `mutate(participantId)` | `event_closed` after draw |
| `useReissueToken(id)` | `mutate(participantId)` → `data` = new token | invalidates the old one; show once |
| `useAddExclusion(id)` | `mutate({ giverId, receiverId, mutual? })` | mutual defaults to true |
| `useDeleteExclusion(id)` | `mutate(exclusionId \| exclusionIds[])` | use `groupExclusions()` pairs |
| `useDraw(id)` | `mutate()` | errors `draw_impossible`, `already_drawn` |
| `useResetDraw(id)` | `mutate()` | reopens the event |
| `useDrawReadiness(detail)` | `{ ready, issues }` | exact client pre-check; server is authoritative |

Every `error` is an `ApiError` with `code` (contract codes + `network_error` / `unknown`), `status` and a PT-BR `message`.
Utils: `shareLinkFor`, `shareMessageFor`, `copyToClipboard`, `formatCents`, `parseBRLToCents`, `centsToInput`, `formatEventDate`, `groupExclusions`, `eventToFormValues`.

## Updating the contract

When `api/src/contract.ts` changes, copy it over `src/core/api/contract.ts` keeping line 1 (header). `contract.test.ts` fails on drift whenever `api/` is present in the checkout.

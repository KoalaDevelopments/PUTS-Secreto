## What and why

<!-- What this PR changes and why. The diff shows the "what"; explain the "why". -->

Closes #

## Area

- [ ] App (Flutter, repo root)
- [ ] API (`api/`, Hono + D1 on Workers)
- [ ] Admin panel (`admin/`, React + Vite)
- [ ] Tooling / CI / Docs

## How to test

<!-- Steps or commands a reviewer can run to verify the change. -->

## Checklist

- [ ] Commit messages follow [`.github/COMMIT_CONVENTION.md`](COMMIT_CONVENTION.md) (no `Co-authored-by`)
- [ ] Branch rebased on the latest `main` (no merge commits)
- [ ] CI green
- [ ] Tests added or updated for the change

## Stack checklist

- [ ] App: `dart format`, `flutter analyze` and `flutter test` green
- [ ] App: UI uses KODevUI components and tokens (no hard-coded colors/sizes)
- [ ] API: `npm run typecheck` and `npm test` green in `api/`
- [ ] API: `api/CONTRACT.md` and `api/src/contract.ts` updated when the contract changes (and the admin copy synced)
- [ ] API: new D1 migration added for schema changes (existing migrations untouched)
- [ ] Admin: `npm run typecheck` and `npm test` green in `admin/`

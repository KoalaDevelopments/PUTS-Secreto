# KODev Design System (web)

The React flavor of the KODev Design System, vendored from the Design System artifact
(source of truth for tokens and components, same one `kodev_ui` for Flutter follows):
<https://claude.ai/artifact/V5SLQX7HqQfW5ZN3pyoBpf>, folder `project/`.

| File | From the artifact | Notes |
|---|---|---|
| `vendor/bundle.js` | `project/components/bundle.js` | Classic script, reads `window.React`, sets `window.KODev`. Untouched. |
| `vendor/bundle.css` | `project/components/bundle.css` | Component styles (`kd-*`). Untouched. Loads IBM Plex Mono from Google Fonts. |
| `vendor/tokens.json` | `project/tokens.json` | Tokens (synced 2026-10-30 per its `meta`). |
| `types.ts` | `project/components/index.d.ts` | Props types; `JSX` → `React.JSX` for React 19. |
| `tokens.css` | generated | `npm run kodev:tokens` → CSS vars (dark on `:root`, light on `[data-theme="light"]`) + type classes (`.title`, `.body`, `.caption`…). |

Use: `import { Button, Card, TextField } from "../kodev"` (never `window.KODev`).
Components: Logo, Koalita, Button, Highlight, GradientMesh, Icon, Grafismo, IconButton, AppBar, BottomNav,
TextField, Checkbox, Switch, Radio, Card, Tag, Dialog, Sheet, Toast, Avatar.

Not in the DS yet, built here from DS tokens/classes only: `components/Select.tsx` (native select wearing the TextField classes).

## Updating

1. Download the files above from the artifact into `vendor/` (and `index.d.ts` changes into `types.ts`).
2. `npm run kodev:tokens`.
3. `npm test && npm run typecheck`, then check the screens.

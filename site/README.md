# Landing page

Static landing page of PUTS Secreto, served at the root of
`https://secreto.puts.koaladevelopments.com/` by the same Worker as the API.

| Path                                                          | Served by                                                                               |
|---------------------------------------------------------------|-----------------------------------------------------------------------------------------|
| `/` and `/assets/landing/*`                                   | this landing (`site/dist/`)                                                             |
| `/app/`                                                       | Flutter web build                                                                       |
| `/j/CODE`                                                     | Worker serves the web app there (installed apps catch it first via Universal/App Links) |
| `/health`, `/admin/*`, `/public/*`, `/me/*`, `/.well-known/*` | Worker (API)                                                                            |

## How it works

- `src/index.html` is plain HTML. KODev Design System components are written as tags
  (`<kd-logo>`, `<kd-mesh>`, `<kd-icon>`, `<kd-grafismo-band>`) and rendered at build time
  by `build.mjs` with the DS React bundle vendored in `admin/src/ui/kodev/vendor`. The page
  ships no JavaScript. Other DS components (Button, Card, Tag, Highlight) are written with
  their `kd-*` classes directly.
- CSS = DS `bundle.css` + DS `tokens.css` + `src/landing.css` (layout only, DS tokens only).
- `src/screens/*.webp` are crops of the app screens (`ui-app/telas-app.png`, sample data).
  `src/brand/koalita.png` is the gradient Koalita rasterized at 192 px (its SVG embeds a
  165 KB PNG, too heavy to inline).
- Assets get a content hash in their names, under `/assets/landing/` so they never collide
  with the web app.

## Download links

`src/links.json` holds one URL per platform (`android`, `ios`, `windows`, `web`). `null`
shows a disabled "Em breve" button. Only put real links there.

## Commands

```sh
npm ci
npm run build   # writes dist/
npm test        # build checks
npm run check   # CI: fails if dist/ is not up to date with the sources
```

`dist/` is committed, so the Worker deploy only copies it (`api/scripts/build-assets.sh`)
and needs no npm step here. After changing anything in `src/`, run `npm run build` and
commit `dist/` with it.

#!/usr/bin/env bash
# Assembles the Worker's static assets in api/public/ (gitignored):
#   /       landing page, copied from site/dist/ when it exists
#   /app/   Flutter web app (flutter build web --base-href /app/)
# Extra args go to `flutter build web` (e.g. --dart-define=MOCK=true).
# SKIP_FLUTTER_BUILD=1 reuses the existing build/web/.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/api/public"

if [ "${SKIP_FLUTTER_BUILD:-}" != "1" ]; then
  (cd "$ROOT" && flutter build web --release --base-href /app/ "$@")
fi
if [ ! -f "$ROOT/build/web/index.html" ]; then
  echo "build/web/index.html not found: run flutter build web first" >&2
  exit 1
fi

rm -rf "$OUT"
mkdir -p "$OUT/app"
if [ -d "$ROOT/site/dist" ]; then
  cp -R "$ROOT/site/dist/." "$OUT/"
fi
cp -R "$ROOT/build/web/." "$OUT/app/"
# Source maps are for local debugging only.
find "$OUT/app" -name '*.map' -delete

echo "Assets ready in $OUT ($(du -sh "$OUT" | cut -f1))"

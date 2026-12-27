#!/usr/bin/env bash
# Copy the static site into dist/ for Cloudflare Pages.
# Build command: bash scripts/build_site.sh
# Build output directory: dist
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/dist"

rm -rf "$OUT"
mkdir -p "$OUT"

cp "$ROOT/index.html" "$ROOT/404.html" "$ROOT/favicon.svg" "$OUT/"
if [[ -f "$ROOT/.nojekyll" ]]; then
  cp "$ROOT/.nojekyll" "$OUT/"
fi
cp -R "$ROOT/css" "$ROOT/images" "$OUT/"

test -f "$OUT/index.html"
test -f "$OUT/css/site.css"
test -f "$OUT/images/chattanooga-service-area-sample.webp"
test -f "$OUT/images/chattanooga-service-area-sample.jpg"

echo "Built static site in dist/"

#!/usr/bin/env bash
# Build the static site and serve dist/ on port 8080.
# Binds all interfaces so Codespaces, cloud agents, and containers can forward it.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

PORT="${PORT:-8080}"
HOST="${HOST:-0.0.0.0}"

if command -v curl >/dev/null 2>&1 && curl -fsS "http://127.0.0.1:${PORT}/" >/dev/null 2>&1; then
  echo "Preview already running at http://127.0.0.1:${PORT}/"
  exit 0
fi

bash "$ROOT/scripts/build_site.sh"
echo "Preview: http://127.0.0.1:${PORT}/"
exec python3 -m http.server "$PORT" --bind "$HOST" --directory "$ROOT/dist"

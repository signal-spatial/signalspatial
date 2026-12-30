#!/usr/bin/env bash
# Rebuild the site and start the preview in the background if needed.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

PORT="${PORT:-8080}"
LOG="${PREVIEW_LOG:-/tmp/signalspatial-preview.log}"

if command -v curl >/dev/null 2>&1 && curl -fsS "http://127.0.0.1:${PORT}/" >/dev/null 2>&1; then
  bash "$ROOT/scripts/preview.sh"
  exit 0
fi

nohup bash "$ROOT/scripts/preview.sh" >"$LOG" 2>&1 &
echo $! > /tmp/signalspatial-preview.pid

for _ in $(seq 1 50); do
  if curl -fsS "http://127.0.0.1:${PORT}/" >/dev/null 2>&1; then
    echo "Preview ready at http://127.0.0.1:${PORT}/"
    exit 0
  fi
  sleep 0.2
done

echo "Preview did not become ready. Log:" >&2
cat "$LOG" >&2 || true
exit 1

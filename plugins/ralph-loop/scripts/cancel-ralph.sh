#!/bin/bash

# Modified from Anthropic's cancel-ralph command for Codex.

set -euo pipefail
STATE_FILE=".codex/ralph-loop.local.md"
PROGRESS_FILE=".codex/ralph-loop-progress.md"

if [[ ! -f "$STATE_FILE" ]]; then
  echo "No active Ralph loop found."
  exit 0
fi

ITERATION="$(sed -n 's/^iteration: *//p' "$STATE_FILE" | head -n 1)"
rm "$STATE_FILE"
if [[ -f "$PROGRESS_FILE" ]]; then
  printf '%s\n' "- Cancelled at iteration ${ITERATION:-unknown}: $(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$PROGRESS_FILE"
fi
echo "Cancelled Ralph loop (was at iteration ${ITERATION:-unknown})."

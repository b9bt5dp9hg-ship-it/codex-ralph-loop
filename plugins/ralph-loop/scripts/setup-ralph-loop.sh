#!/bin/bash

# Modified from Anthropic's Ralph Loop setup script for Codex.
# Changes: Codex state/session names, bounded default, atomic writes, lock file,
# permission-mode capture, and a minimal progress journal.

set -euo pipefail

PROMPT_PARTS=()
MAX_ITERATIONS=20
COMPLETION_PROMISE="null"

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      echo "Usage: setup-ralph-loop.sh PROMPT --max-iterations N [--completion-promise TEXT]"
      exit 0
      ;;
    --max-iterations)
      if [[ $# -lt 2 ]] || ! [[ "$2" =~ ^[1-9][0-9]*$ ]]; then
        echo "Error: --max-iterations requires a positive integer." >&2
        exit 1
      fi
      MAX_ITERATIONS="$2"
      shift 2
      ;;
    --completion-promise)
      if [[ $# -lt 2 ]] || [[ -z "$2" ]] || [[ "$2" == *$'\n'* ]] || [[ "$2" == *$'\r'* ]]; then
        echo "Error: --completion-promise requires one non-empty line." >&2
        exit 1
      fi
      COMPLETION_PROMISE="$2"
      shift 2
      ;;
    --*)
      echo "Error: unknown option: $1" >&2
      exit 1
      ;;
    *)
      PROMPT_PARTS+=("$1")
      shift
      ;;
  esac
done

PROMPT="$(printf '%s ' "${PROMPT_PARTS[@]}" | sed 's/ $//')"
if [[ -z "$PROMPT" ]]; then
  echo "Error: Ralph needs a non-empty task prompt." >&2
  exit 1
fi

mkdir -p .codex
STATE_FILE=".codex/ralph-loop.local.md"
PROGRESS_FILE=".codex/ralph-loop-progress.md"
if [[ -e "$STATE_FILE" ]]; then
  echo "Error: an active Ralph loop already exists at $STATE_FILE." >&2
  echo "Cancel it first with the cancel-ralph skill." >&2
  exit 1
fi

SESSION_ID="$(printenv CODEX_SESSION_ID 2>/dev/null || true)"
if [[ -z "$SESSION_ID" ]]; then
  SESSION_ID="$(printenv CODEX_THREAD_ID 2>/dev/null || true)"
fi

if [[ "$COMPLETION_PROMISE" == "null" ]]; then
  COMPLETION_PROMISE_YAML="null"
else
  COMPLETION_PROMISE_YAML="$(jq -Rn --arg value "$COMPLETION_PROMISE" '$value')"
fi

PERMISSION_MODE="$(printenv CODEX_PERMISSION_MODE 2>/dev/null || echo unknown)"
umask 077
TEMP_FILE="$STATE_FILE.tmp.$$"
cat >"$TEMP_FILE" <<EOF
---
active: true
iteration: 1
session_id: $SESSION_ID
max_iterations: $MAX_ITERATIONS
completion_promise: $COMPLETION_PROMISE_YAML
permission_mode: $PERMISSION_MODE
started_at: "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
---

$PROMPT
EOF
mv "$TEMP_FILE" "$STATE_FILE"

cat >"$PROGRESS_FILE" <<EOF
# Ralph Loop Progress

- Started: $(date -u +%Y-%m-%dT%H:%M:%SZ)
- Iteration cap: $MAX_ITERATIONS
- State: active
EOF

echo "Ralph loop activated."
echo "Iteration: 1"
echo "Max iterations: $MAX_ITERATIONS"
if [[ "$COMPLETION_PROMISE" == "null" ]]; then
  echo "Completion promise: none"
else
  echo "Completion promise: $COMPLETION_PROMISE (emit only when true)"
fi
echo "State: $STATE_FILE"

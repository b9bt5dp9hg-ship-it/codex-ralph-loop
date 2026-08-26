#!/bin/bash

# Modified from Anthropic's Ralph Loop Stop hook for Codex.
# Codex exposes last_assistant_message directly. stop_hook_active is honored
# so a continuation cannot hit Codex's repeated-block safety cap.

set -euo pipefail

HOOK_INPUT="$(cat)"
STATE_FILE=".codex/ralph-loop.local.md"
PROGRESS_FILE=".codex/ralph-loop-progress.md"

finish_state() {
  local message="$1"
  rm -f "$STATE_FILE"
  if [[ -f "$PROGRESS_FILE" ]]; then
    printf '%s\n' "- $message: $(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$PROGRESS_FILE"
  fi
}

if [[ ! -f "$STATE_FILE" ]]; then
  printf '{}\n'
  exit 0
fi

if ! printf '%s' "$HOOK_INPUT" | jq -e '.hook_event_name == "Stop"' >/dev/null 2>&1; then
  printf '{}\n'
  exit 0
fi

if printf '%s' "$HOOK_INPUT" | jq -e '.stop_hook_active == true' >/dev/null 2>&1; then
  printf '{}\n'
  exit 0
fi

FRONTMATTER="$(sed -n '/^---$/,/^---$/{ /^---$/d; p; }' "$STATE_FILE")"
ITERATION="$(printf '%s\n' "$FRONTMATTER" | sed -n 's/^iteration: *//p' | head -n 1)"
MAX_ITERATIONS="$(printf '%s\n' "$FRONTMATTER" | sed -n 's/^max_iterations: *//p' | head -n 1)"
COMPLETION_RAW="$(printf '%s\n' "$FRONTMATTER" | sed -n 's/^completion_promise: *//p' | head -n 1)"
STATE_SESSION="$(printf '%s\n' "$FRONTMATTER" | sed -n 's/^session_id: *//p' | head -n 1)"
HOOK_SESSION="$(printf '%s' "$HOOK_INPUT" | jq -r '.session_id // ""')"

if [[ -n "$STATE_SESSION" ]] && [[ "$STATE_SESSION" != "$HOOK_SESSION" ]]; then
  printf '{}\n'
  exit 0
fi

if ! [[ "$ITERATION" =~ ^[0-9]+$ ]] || ! [[ "$MAX_ITERATIONS" =~ ^[1-9][0-9]*$ ]]; then
  finish_state "Stopped because state was invalid"
  jq -n '{systemMessage:"Ralph Loop stopped: state file was invalid."}'
  exit 0
fi

if [[ "$COMPLETION_RAW" == "null" ]]; then
  COMPLETION_PROMISE="null"
else
  COMPLETION_PROMISE="$(printf '%s' "$COMPLETION_RAW" | jq -r '.')"
fi

LAST_OUTPUT="$(printf '%s' "$HOOK_INPUT" | jq -r '.last_assistant_message // ""')"
if [[ "$COMPLETION_PROMISE" != "null" ]] && [[ -n "$COMPLETION_PROMISE" ]]; then
  PROMISE_TEXT="$(printf '%s' "$LAST_OUTPUT" | perl -0777 -ne 'if (/<promise>(.*?)<\/promise>/s) { $x=$1; $x=~s/^\s+|\s+$//g; $x=~s/\s+/ /g; print $x }')"
  if [[ -n "$PROMISE_TEXT" ]] && [[ "$PROMISE_TEXT" = "$COMPLETION_PROMISE" ]]; then
    finish_state "Completed with a truthful promise at iteration $ITERATION"
    jq -n --arg promise "$COMPLETION_PROMISE" '{systemMessage:("Ralph Loop complete: <promise>"+$promise+"</promise>")}'
    exit 0
  fi
fi

if [[ "$ITERATION" -ge "$MAX_ITERATIONS" ]]; then
  finish_state "Stopped at iteration cap $MAX_ITERATIONS"
  jq -n --arg max "$MAX_ITERATIONS" '{systemMessage:("Ralph Loop stopped at max iterations ("+$max+").")}'
  exit 0
fi

PROMPT_TEXT="$(awk '/^---$/{i++; next} i>=2' "$STATE_FILE")"
if [[ -z "$PROMPT_TEXT" ]]; then
  finish_state "Stopped because prompt was missing"
  jq -n '{systemMessage:"Ralph Loop stopped: prompt missing from state file."}'
  exit 0
fi

NEXT_ITERATION=$((ITERATION + 1))
TEMP_FILE="$STATE_FILE.tmp.$$"
sed "s/^iteration: .*/iteration: $NEXT_ITERATION/" "$STATE_FILE" >"$TEMP_FILE"
mv "$TEMP_FILE" "$STATE_FILE"
if [[ -f "$PROGRESS_FILE" ]]; then
  printf '%s\n' "- Continued to iteration $NEXT_ITERATION: $(date -u +%Y-%m-%dT%H:%M:%SZ)" >>"$PROGRESS_FILE"
fi

if [[ "$COMPLETION_PROMISE" != "null" ]] && [[ -n "$COMPLETION_PROMISE" ]]; then
  SYSTEM_MSG="Ralph iteration $NEXT_ITERATION/$MAX_ITERATIONS. Emit <promise>$COMPLETION_PROMISE</promise> only when true."
else
  SYSTEM_MSG="Ralph iteration $NEXT_ITERATION/$MAX_ITERATIONS."
fi

jq -n --arg prompt "$PROMPT_TEXT" --arg message "$SYSTEM_MSG" '{
  decision: "block",
  reason: $prompt,
  systemMessage: $message
}'

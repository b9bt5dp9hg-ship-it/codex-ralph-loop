#!/bin/bash

set -euo pipefail

PLUGIN_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TEST_DIR="$(mktemp -d /tmp/codex-ralph-loop.XXXXXX)"
trap 'find "$TEST_DIR" -depth -delete 2>/dev/null || true' EXIT
cd "$TEST_DIR"

assert_absent() {
  if [[ -e "$1" ]]; then
    echo "Expected path to be absent: $1" >&2
    exit 1
  fi
}

CODEX_SESSION_ID=test-session "$PLUGIN_ROOT/scripts/setup-ralph-loop.sh" \
  "Improve the plan" --max-iterations 3 --completion-promise DONE >/dev/null

grep -q '^iteration: 1$' .codex/ralph-loop.local.md
grep -q '^Improve the plan$' .codex/ralph-loop.local.md

jq -n '{hook_event_name:"Stop",session_id:"another-session",stop_hook_active:false,last_assistant_message:"not done"}' \
  | "$PLUGIN_ROOT/hooks/stop-hook.sh" \
  | jq -e '. == {}' >/dev/null
grep -q '^iteration: 1$' .codex/ralph-loop.local.md

jq -n '{hook_event_name:"Stop",session_id:"test-session",stop_hook_active:false,last_assistant_message:"not done"}' \
  | "$PLUGIN_ROOT/hooks/stop-hook.sh" \
  | jq -e '.decision == "block" and (.reason | contains("Improve the plan"))' >/dev/null
grep -q '^iteration: 2$' .codex/ralph-loop.local.md

jq -n '{hook_event_name:"Stop",session_id:"test-session",stop_hook_active:true,last_assistant_message:"not done"}' \
  | "$PLUGIN_ROOT/hooks/stop-hook.sh" \
  | jq -e '. == {}' >/dev/null
grep -q '^iteration: 2$' .codex/ralph-loop.local.md

jq -n '{hook_event_name:"Stop",session_id:"test-session",stop_hook_active:false,last_assistant_message:"<promise>DONE</promise>"}' \
  | "$PLUGIN_ROOT/hooks/stop-hook.sh" \
  | jq -e '.systemMessage | contains("complete")' >/dev/null
assert_absent .codex/ralph-loop.local.md

CODEX_SESSION_ID=test-session "$PLUGIN_ROOT/scripts/setup-ralph-loop.sh" \
  "Cancel me" --max-iterations 2 >/dev/null
"$PLUGIN_ROOT/scripts/cancel-ralph.sh" >/dev/null
assert_absent .codex/ralph-loop.local.md

CODEX_SESSION_ID=test-session "$PLUGIN_ROOT/scripts/setup-ralph-loop.sh" \
  "Cap me" --max-iterations 1 >/dev/null
jq -n '{hook_event_name:"Stop",session_id:"test-session",stop_hook_active:false,last_assistant_message:"not done"}' \
  | "$PLUGIN_ROOT/hooks/stop-hook.sh" \
  | jq -e '.systemMessage | contains("max iterations")' >/dev/null
assert_absent .codex/ralph-loop.local.md

echo "All Ralph Loop tests passed."

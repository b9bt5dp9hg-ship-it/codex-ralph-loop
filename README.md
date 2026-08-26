# Ralph Loop for Codex

A hardened Codex port of Anthropic's original Ralph Loop plugin.

Ralph repeatedly gives the agent the same prompt. Progress persists in files,
tests, and version control, so each pass can inspect and improve the previous
one. The loop stops at a bounded iteration cap, explicit cancellation, or an
exact completion promise that is actually true.

## Improvements in this port

- Native Codex plugin manifest and skill discovery
- Native Codex Stop-hook input and output schema
- Project- and session-scoped state under .codex
- Bounded default; unbounded loops are rejected
- Atomic state updates and concurrent-loop protection
- Exact completion-promise matching
- stop_hook_active guard against Codex's repeated-block safety cap
- Durable progress journal
- Plan-mode and permission-boundary instructions
- Separate cancellation skill

## Install

Install the public Git marketplace and the plugin:

    codex plugin marketplace add b9bt5dp9hg-ship-it/codex-ralph-loop
    codex plugin add ralph-loop@codex-ralph-loop

After installation:

1. Start a new Codex thread so skills and hooks are rediscovered.
2. Open /hooks.
3. Review and trust the Ralph Loop Stop hook.
4. Invoke $ralph-loop and provide a finite iteration cap.

Example request:

    Use $ralph-loop with 30 iterations to refine this migration plan.
    Stay in plan mode. Output <promise>PLAN VERIFIED</promise> only after
    every stated invariant has evidence.

Cancel with:

    Use $cancel-ralph.

## Runtime note

Codex marks a Stop-hook continuation with stop_hook_active and limits repeated
blocks inside one turn. This port blocks once per turn and uses persistent goal
continuations when the host provides them. It does not spawn a hidden second
agent process.

## Safety

Ralph does not broaden the user's authorization. Destructive actions, external
publication, credentials, and decisions requiring human judgment still need
the same permission they would outside a loop.

## Provenance

Derived from the Ralph Loop plugin in anthropics/claude-plugins-official.
See NOTICE and LICENSE. Modified files identify the Codex-specific changes.

## Test

Run:

    ./tests/test.sh

The test covers setup, same-prompt continuation, iteration advancement,
re-entry protection, session isolation, exact promise completion, cap, and
cancellation.

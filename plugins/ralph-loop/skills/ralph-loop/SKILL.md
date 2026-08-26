---
name: ralph-loop
description: Run a bounded Ralph Wiggum loop in Codex when the user explicitly asks for Ralph Loop, repeated self-correction, a fixed or maximum iteration count, or persistent work until a concrete completion condition is true. Do not use for ordinary one-pass tasks.
---

# Ralph Loop for Codex

This is a hardened Codex port of Anthropic's original ralph-loop plugin.

Preserve these invariants:

- Feed the same prompt back on every iteration.
- Let progress persist in files, tests, and version control; never rewrite the prompt to hide failure.
- Stop only at the iteration cap, explicit cancellation, a genuine blocker requiring user authority, or an exact truthful completion promise.
- Never emit a completion promise merely to escape the loop.

## Start

1. Announce that this skill is starting a Ralph loop and state the cap.
2. Refuse an unbounded loop. If the user omitted a cap, use 20. This Codex port intentionally rejects zero because unattended infinite loops are unsafe.
3. Preserve the user's task and requirements. Add objective completion checks only when they follow from the request.
4. Resolve the plugin root as two directories above this SKILL.md, then run scripts/setup-ralph-loop.sh with the prompt, --max-iterations, and optional --completion-promise.
5. If a persistent-goal capability exists and the user requested multiple iterations, create or reuse a goal for the same objective. Do not set a token budget unless the user explicitly requested one.
6. Work on iteration 1 immediately.

## Each iteration

- Re-read the unchanged prompt from .codex/ralph-loop.local.md.
- Read .codex/ralph-loop-progress.md and inspect current files, tests, diagnostics, and earlier changes.
- Make one coherent highest-value improvement or verification pass.
- Validate observable behavior. Treat failures as evidence for the next pass.
- Add a concise, non-secret summary of the pass to the progress file when it materially helps later iterations.
- Do not claim a count different from the state file.

Respect the active collaboration and permission mode. In plan mode, inspect and refine only the plan and its evidence; do not mutate task targets.

The bundled Stop hook performs one safe prompt re-feed per Codex turn. It honors stop_hook_active to avoid Codex's repeated-block safety cap. Persistent goal turns provide longer runs when supported.

## Completion

- With a configured promise, emit exactly <promise>TEXT</promise> only when that statement is completely and unequivocally true.
- At the cap, stop even if incomplete and report validated progress plus unresolved work. The cap alone does not prove completion or blockage.
- Mark a persistent goal complete only when its objective is genuinely achieved.
- If new authority, a destructive action, or a material user decision is required, stop and ask instead of guessing.

## Cancel and inspect

Use the cancel-ralph skill to cancel. Inspect the counter by reading the first 12 lines of .codex/ralph-loop.local.md.

## Codex-specific improvement over the original

The port adds a bounded default, atomic state updates, session isolation, same-project concurrency protection, a progress journal, strict option validation, plan-mode instructions, safe Stop re-entry handling, and truthful cap reporting.

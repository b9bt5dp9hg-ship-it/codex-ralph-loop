---
name: cancel-ralph
description: Cancel the active project-local Ralph Loop when the user explicitly asks to cancel, stop, or abort Ralph.
---

# Cancel Ralph

1. Check for .codex/ralph-loop.local.md in the current project.
2. If absent, report that no active Ralph loop exists.
3. If present, read the iteration value, resolve the plugin root as two directories above this SKILL.md, and run scripts/cancel-ralph.sh.
4. Report the cancelled iteration.
5. If a persistent goal was created solely for this Ralph run, do not falsely mark it complete. Follow the goal status rules available in the environment.

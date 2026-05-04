---
description: Resume work from a previous session by reading HANDOFF.md and proposing a session plan.
---

Invoke the **check-handoff** skill.

The skill will:
1. Find HANDOFF.md in the current project (or parent directories).
2. Validate that referenced files, scripts, and artifacts still exist.
3. Reconcile against current git state, seeds, mulch (where available).
4. Run the bundled `config-lens-structural.sh` to detect infrastructure drift if HANDOFF.md has an Infrastructure Delta section.
5. Summarize state and propose a plan for this session.

If no HANDOFF.md is found, tell the user and offer to do a normal project orientation instead.

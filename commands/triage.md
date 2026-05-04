---
description: Walk the seeds `needs-triage` queue — approve, defer, or discard each item. Closes the loop on issues created by the close-loop agent and other automation.
---

Invoke the **triage** skill.

Requires `sd` (seeds CLI). The skill loads `sd list --label needs-triage --json`, presents each item with its evidence and proposed-change block (if any), and walks you through verdicts: approve / defer / discard. Approved proposals can apply structured changes (patch / append / create / move / rule) — always with diff shown first.

If the seeds CLI is not installed, tell the user and stop — this skill has no graceful fallback.

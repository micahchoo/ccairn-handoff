---
description: Write HANDOFF.md so a fresh agent can resume this session's work.
---

Invoke the **handoff** skill to write HANDOFF.md to the current project root.

If context usage is low (<60%) and there is no urgent reason to hand off, ask the user to confirm whether they really want to write a handoff now (the skill is normally invoked proactively when context fills up, or explicitly when the user says "wrap up", "save progress", etc.).

Otherwise, follow the skill's procedure: dispatch the bundled `record-extractor` agent in retro mode, run the bundled doc-freshness scripts, and write the structured HANDOFF.md.

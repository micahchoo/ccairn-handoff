---
name: handoff
description: >-
  Proactive session continuity — writes HANDOFF.md so a fresh agent can resume.
  PROACTIVE: When context usage exceeds 60% with substantial remaining work, or
  75% regardless, write HANDOFF.md and recommend a fresh session. EXPLICIT:
  "hand off", "save progress", "start fresh", "pick this up later", "wrap up".
  NOT for: git commit/push, READMEs, human-to-human knowledge transfer, or
  saving conversation history. "Handoff" = agent-to-agent, not team process.
metadata:
  version: "1.0.0"
  domain: workflow
  triggers: write handoff, create handoff, session handoff, HANDOFF.md, context handoff, resume context
  role: specialist
  scope: analysis
  output-format: document
  related-skills: check-handoff
---

# Session Continuity Protocol

Two modes: **proactive** (you initiate based on context pressure) and **explicit** (user requests).

## Context Pressure Assessment

Recommend a handoff *before* quality degrades, not after. The check is heuristic — you can't read a token counter directly, but you can estimate from conversation characteristics.

### Estimating % used

1. **Know your window** from the model ID in your system prompt:
   - `claude-opus-4-*[1m]` → 1,000,000 tokens
   - `claude-sonnet-4-*` → 200,000 tokens
   - `claude-haiku-4-*` → 200,000 tokens

2. **Estimate consumption** (rough tokens per interaction type):
   - System prompt + loaded skills: ~20,000
   - Each user message + your response: ~1,500
   - Each tool call + result: ~3,000 (small grep/glob) to ~15,000 (large file read)
   - Each subagent dispatch + result: ~3,000
   - Each loaded skill body: ~3,000–8,000

   Tally these against your window size to get approximate % used.

3. **Hard signals** that override heuristic estimates:
   - **System compression message** ("prior messages compressed") → past ~80%, act immediately
   - **Repeated tool failures or degraded reasoning** → context pressure symptom, act on it

### Decision table

| Estimated usage | Remaining work | Action |
|---|---|---|
| <60% | Any | Continue normally |
| 60–75% | Substantial (5+ tasks, open-ended research, multi-file changes) | **Advisory**: Write HANDOFF.md. Tell user context is filling up, recommend starting fresh soon. Continue if they want. |
| 60–75% | Light (1–2 small tasks) | Continue — you'll likely finish in time |
| 75–85% | Any remaining work | **Proactive**: Write HANDOFF.md. Recommend fresh session now. |
| >85% or compression detected | Any | **Urgent**: Write HANDOFF.md immediately. Tell user to start fresh. |

### Estimating remaining work

Look at these sources:
- **Task list**: Count incomplete tasks (if using TaskList)
- **Plan**: Count remaining steps (if executing a plan)
- **Conversation goal**: What did the user ask for? What fraction is done?
- **Complexity signals**: Are remaining items simple (rename, format) or complex (architecture, debugging)?

The key question: "If I started fresh right now with HANDOFF.md, would total work be less than pushing through with degraded context?" Past 60% with substantial work remaining, the answer is usually yes.

## Writing HANDOFF.md

1. Check if HANDOFF.md exists in the project root — read it first if so.

2. **Dispatch the bundled `record-extractor` agent in retro mode** — handoff is pipeline close. Tell the agent:
   > *"Retro mode (pipeline close). Scope: `git log --since=<session start>`, plan files in `plans/` modified since, any failure journal at `/tmp/failure-journal-${PPID}.jsonl`. Sweep ALL learning categories: decisions, conventions, references, failures, plan changes, corrections, clarifications, general learnings."*
   
   The agent records to mulch/seeds **only if `ml`/`sd` are installed** — it skips silently otherwise. See `agents/record-extractor.md` in this plugin.

3. **If `.seeds/` exists and `sd` is installed:** `sd list --status in_progress` — include all open issues in the handoff's Progress section. Run `sd update` on each with current session-end state. Close completed issues with `sd close <id> --reason "..."`. Then `sd list --label needs-triage` — if non-empty, note in Next Steps that triage should run before resuming.

4. Note which `[eval: ...]` checkpoints passed/failed this session — include in "What Worked / What Didn't Work" sections.

5. **Doc freshness checks before handoff:**

   1. **Assumption check (if `ml` installed):** `ml search "assumption source:brainstorming"` — did any assumptions prove wrong? If so, record the outcome via `ml outcome`.

   2. **README seam check:** `bash ${CLAUDE_PLUGIN_ROOT}/scripts/readme-seam-check.sh` — include warnings in "Next Steps".

   3. **Stale plan check:** Plans in `plans/` or `docs/superpowers/plans/` that appear fully executed — note "consider archiving" in Next Steps.

   4. **qmd claim validation (if `qmd` MCP is installed):** for every load-bearing claim the handoff will cite (named file, decision, referenced skill from your project's mulch/memory/skills collections), run a qmd lex+vec query against the relevant collection:
      ```
      qmd query [{type:'lex', query:'<claim terms>'}, {type:'vec', query:'<claim terms>'}] collection='mulch' minScore=0.5
      ```
      If no result above threshold, prefix the claim in HANDOFF.md with `⚠ unverified:`. A fresh agent must not inherit citations to vanished or unindexed knowledge as ground truth. **Note:** qmd validates claims that cite mulch records, skill content, or project memory — it does **not** validate claims about source code. Source-code claims should be verified by reading the file.

6. **Knowledge state capture** (so the next agent doesn't re-discover sources):

   1. **Indexed collections (qmd):** Note which qmd collections (skills, memory, mulch, project-specific) returned useful results this session. Skip if default routing was sufficient.
   2. **Knowledge gaps:** Queries that returned no useful results, or libraries you wished were indexed via `context` MCP.

7. Create or update with these sections:

```markdown
# Handoff

## Goal
[The user's original request in their words, not your interpretation]

## Progress
- ✅ Completed item (path/to/file:L10-L50)
- 🔄 In progress item — state reached, what remains
- ⬚ Not started item

## What Worked
[Approaches, tools, patterns that succeeded — so the next agent reuses them]

## What Didn't Work
[Failed approaches with brief reason — so the next agent doesn't repeat them]

## Key Decisions
[Decisions made and rationale — so the next agent doesn't re-debate them]

## Trajectory
[The story of how we got here — what artifacts alone don't convey]

**How we got here** (1 paragraph): Narrative arc from starting state to current state.
Cover the pivots, not the routine steps. A fresh agent reading this should
understand *why* the codebase looks the way it does now, not just *what* it contains.

**Hard calls**: Decisions where alternatives were seriously considered or the
choice felt uncertain. What was the tension? What tipped it?

**Shaky ground**: Assumptions that haven't been validated, or were validated
weakly. Things that worked but you're not sure *why* they worked.

**Invisible context**: What you learned that isn't in any file — runtime
behavior observed, undocumented API quirks, performance characteristics,
user intent that shaped choices but isn't written down anywhere.

## Active Skills & Routing
[Which skills were invoked and why — so the next agent doesn't re-discover workflow]
- skill-name: why it was active, what phase/state it reached
- Checkpoint results: any eval-protocol grades or verification outcomes
- Pending routing: skills the next task needs

## Infrastructure Delta
[What changed in .claude/ this session — so the next agent knows what's new vs inherited]
- Plugins: [versions that changed, or "unchanged"]
- Hooks: [added/removed/modified, or "unchanged"]
- Skills: [created/modified, or "unchanged"]

To populate: run `bash ${CLAUDE_PLUGIN_ROOT}/scripts/config-lens-structural.sh`
and diff against any prior snapshot. Only note what CHANGED — skip unchanged sections.
If nothing changed, write "No infrastructure changes this session."

## Knowledge State
[What the next agent needs to find information — so they don't re-discover sources]
- Indexed: [packages added via `context` MCP this session, or "none"]
- Productive collections (qmd): [which collections returned useful results, or "default routing sufficient"]
- Gaps: [queries/libraries with no indexed docs, or "none encountered"]

## Next Steps
1. First thing to do (with expected approach)
2. Second thing (note any dependencies or blockers)

## Context Files
- path/to/file — why it matters (3-5 files the next agent should read first)
```

8. **Expertise export sidecar** (if `.mulch/` exists and `ml` is installed): write `HANDOFF-expertise.md` alongside HANDOFF.md so the next agent inherits structured domain knowledge.
   - `ml prime --domain <current-task-domain> > HANDOFF-expertise.md`
   - Append a "Recent deltas" section by running `ml diff HEAD~N` (N = commits this session, default `HEAD~1`).
   - In HANDOFF.md, add a line under **Context Files**: `- HANDOFF-expertise.md — structured mulch records for <domain> + session deltas`.
   - If `.mulch/` is absent or `ml` not installed, skip silently.

9. Save as HANDOFF.md in the project root.

10. Tell the user the file path and recommend: *"Start a fresh conversation and run `/check-handoff` to continue."*

`[eval: approach]` HANDOFF.md captures goal in user's words, not agent interpretation.
`[eval: depth]` Progress section includes file paths with line references for completed items.
`[eval: completeness]` Next Steps section covers all remaining work with expected approach for each.
`[eval: knowledge-state]` Knowledge State section captures indexed packages, productive collections, and gaps — or explicitly states none.

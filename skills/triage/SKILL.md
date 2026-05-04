---
name: triage
description: Review and act on seeds issues labeled `needs-triage`. Auto-created by agents and hooks; hidden from `sd ready` until reviewed. Use when the user says "triage", "/triage", "review triage queue", or when seeds issues have accumulated with the needs-triage label. Each item is presented with its evidence and any proposed change block; the user approves (label removed, change applied if it's a proposal), defers (label kept), or discards (issue closed with rework outcome).
metadata:
  version: "1.0.0"
  domain: workflow
  triggers: triage, needs-triage, review issues, prioritize issues, categorize issues, issue review
  role: specialist
  scope: review
  output-format: report
  related-skills: handoff, check-handoff
---

# Triage queue review

Seeds issues labeled `needs-triage` are candidates that an agent or hook flagged as worth a human decision. They are hidden from `sd ready` until this label is removed. This skill walks the queue, presents each item, and applies the user's verdict.

**Hard requirement:** `sd` (seeds CLI) must be installed. If `command -v sd` fails, tell the user the seeds CLI is required and stop.

## When to trigger

- User says "triage", "/triage", "triage queue", "review queue".
- `check-handoff` (in this same plugin) flagged that `sd list --label needs-triage` returned non-empty.
- Skill-closeloop hooks or `record-extractor` (the bundled close-loop agent) auto-created issues to be reviewed.

## Inputs

- **Target seeds instance:** the current project's `.seeds/` by default. Override with `--global` to target `~/.claude/.seeds/`.
- **Filter:** optional label filter to focus on a subset (e.g., `--source record-extractor`).

## Workflow

1. **Load the queue.**
   ```bash
   sd list --label needs-triage --json
   ```

2. **For each issue, present:**
   - `id`, `title`, `type`, `priority`
   - Source (from labels: `source:record-extractor`, etc.)
   - Body, including any **Proposed change** block (file path + diff/content).
   - Evidence citations (mulch refs, git history).
   - Age (how long it's been sitting).
   - **Optional related-context overlay (if `qmd` MCP is installed):** one query surfaces mulch decisions/failures the proposal may echo:
     ```
     qmd query [{type:'lex', query:'<issue title + key terms>'}] collection='mulch' minScore=0.5
     ```
     If a prior mulch record contradicts the proposal, surface it at decision time. If it confirms, proceed faster. `sd list` remains the authoritative loader; qmd is evidence overlay (source of truth for seed state is `.seeds/issues.jsonl`, which qmd may index with lag).

3. **Ask the user for a verdict: approve, defer, discard.**
   - Present as a compact menu. Default key bindings: `a` approve, `d` defer, `x` discard, `s` skip.
   - For **approve**, also ask whether to apply the proposed change (if one exists) or just remove the label.

4. **Execute the verdict:**
   - **Approve without change:** `sd label remove <id> needs-triage`
   - **Approve with proposed change:** parse the `## Proposed change` block from the issue body, apply it as a git commit, then remove the label. Never apply without showing the diff first.
   - **Defer:** keep the label, optionally add a `deferred-until:<date>` label or a comment with rationale.
   - **Discard:** `sd close <id> --reason "outcome:rework — triaged as not actionable: <why>"`.

5. **After each verdict, continue to the next item** until the queue is empty or the user stops.

6. **Summary at end:** count of approved, deferred, discarded. If any approvals applied changes, list the commits made.

## Proposed change block format

Some agents and templates write proposals with a structured body:

```
## Proposed change
type: <patch|append|create|move|rule>
file: <absolute or repo-relative path>
<content or diff>

## Evidence
- <citation 1>
- <citation 2>

## Confidence
<low|medium|high>
```

When approving with change:
- `type: append` — append content to the file.
- `type: create` — create the file at path.
- `type: move` — `git mv src dst`.
- `type: patch` — apply unified diff via `git apply`.
- `type: rule` — same as append but targets a managed `<!-- auto-learned -->` bounded block.

Always show the diff before committing. Always commit with a message referencing the issue id: `triage: apply <id> — <short title>`.

## Safety rails

- **Never apply a change whose `type` is not in the allowlist above.** If an issue proposes something exotic, default to "approve without change" and let the user act manually.
- **Never auto-approve.** Every verdict comes from the user in the current session.
- **Confidence:low proposals require explicit confirmation** even on approve — *"this was low-confidence, really apply?"*.
- **One commit per approved proposal.** Do not batch. Each approval is independently reversible via `git revert`.

## Stopping conditions

- Queue is empty.
- User says "stop", "enough", "done".
- An apply step fails — stop, report the error, do not continue to the next item until resolved.

## After triage

- Emit a one-line summary: `Triaged N items: A approved (C applied), D deferred, X discarded.`
- Do not auto-commit unless explicitly approving a proposal with change.

`[eval: queue-cleared]` Every item in the loaded queue received a verdict (approve / defer / discard / skip) — none silently dropped.
`[eval: safety-rails-honored]` No change applied without showing the diff first; no exotic-type changes auto-applied.

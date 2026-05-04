---
name: check-handoff
description: >-
  Resume work from a previous session's HANDOFF.md. Reads it, validates
  referenced files exist, summarizes state, proposes a session plan.

  Triggers: "check handoff", "resume", "pick up where we left off",
  "continue from last session", "/check-handoff", or starting in a
  directory with HANDOFF.md.

  NOT for: writing handoffs (use handoff skill), general onboarding,
  or resuming from git history alone.
metadata:
  version: "1.0.0"
  domain: workflow
  triggers: check handoff, read handoff, resume session, HANDOFF.md, previous session context
  role: specialist
  scope: analysis
  output-format: analysis
  related-skills: handoff
---

# Check Handoff

1. **Find & read** HANDOFF.md in project root or parent dirs.

2. **Validate** — spot-check that referenced files/scripts/artifacts still exist. Flag missing items.

3. **Seeds context** (if `.seeds/` exists and `sd` is installed): `sd prime` then `sd ready`. Always run `sd list --label needs-triage` — if non-empty, surface to user and recommend running `/triage` (the bundled triage skill in this same plugin) before starting new work. Claim issues you'll work on with `sd update --assignee "agent"`.

3a. **App dev bootstrap** — if `init.sh` exists: run `chmod +x init.sh && ./init.sh` to bootstrap the dev environment. If `feature_list.json` exists: count passing/total and report progress. Then regression-test 2-3 existing `passes:true` features (using Playwright if available, else curl) to verify no silent breakage. Fix regressions before new work.

4. **Freshness** — check if "in progress" items were completed since (file mtimes, git log). Flag stale decisions.

5. **Summarize** — synthesize (don't regurgitate): what was done, what remains, blockers resolved, stale items.

6. **Open questions** — if HANDOFF.md references a plan, check its `## Open Questions` section. Surface any unresolved questions from the prior session — they need research before resuming execution.

7. **Plan this session** — scope what fits in context budget, sequence by dependencies, define "done" criteria, flag if another handoff will be needed.

8. **Restore knowledge context:**
   a. **Skills & libraries:** If handoff mentions active skills, refresh by reading them from disk. For library-specific work, check whether the `context` MCP is installed for pre-indexed docs lookup.
   b. **Knowledge state (if `qmd` MCP installed):** If HANDOFF.md has a `## Knowledge State` section:
      - If "Productive collections" lists specific qmd collections (skills, memory, mulch, project-specific), note them for search routing this session.
      - If "Gaps" lists missing packages, attempt to add them via the `context` MCP for critical ones before starting work.
      - Run `qmd status` to verify the search layer is operational.
      
      If no Knowledge State section exists, skip — qmd collections are static; no per-session reindex needed.

9. **Infrastructure drift** — if HANDOFF.md has an `## Infrastructure Delta` section listing what changed last session, run `bash ${CLAUDE_PLUGIN_ROOT}/scripts/config-lens-structural.sh` and compare:
   - Plugin versions: did any update since the handoff?
   - Hooks: were any added/removed? The handoff's routing assumptions may not hold.
   - Skills: were any created/modified? The handoff's skill references may be outdated.
   - Report drift to the user before proceeding. If no Infrastructure Delta section exists, skip this step.

Trust prior findings unless validation shows staleness. Honor prior decisions unless new info invalidates the rationale. Be strategic about which context files to load now vs later.

`[eval: knowledge-restored]` Knowledge infrastructure verified: qmd status checked (if installed), gaps addressed or noted.
`[eval: no-rediscovery]` Session plan accounts for knowledge state from handoff — doesn't re-investigate what prior session already mapped.
`[eval: regression-clean]` When feature_list.json exists, existing `passes:true` features were regression-tested before new work began — regressions fixed or flagged.

## Validation Checklist

Run these checks before proposing a session plan. Each catch prevents wasted work on stale assumptions.

- **Referenced files exist**: For every file path in HANDOFF.md, verify it exists on disk. Flag deletions, renames, or moves since the handoff was written. Use `git log --diff-filter=D --name-only` to check for recently deleted files.
- **Git state matches expectations**: Confirm the current branch, last commit, and working tree state align with what the handoff describes. Surface discrepancies before proceeding.
- **Seeds/mulch state if mentioned**: If the handoff references specific issue IDs and `sd` is installed, verify they still exist and have the expected status (`sd show <id>`). If it mentions mulch decisions and `ml` is installed, run `ml prime` and confirm the referenced records are present — compaction or pruning may have removed them.
- **Commands still work**: If the handoff includes shell commands (build, test, serve), dry-run or `--help` check at least the critical ones. Dependency updates, removed scripts, or changed env vars can silently break them.
- **Artifact integrity**: If the handoff mentions generated outputs (built artifacts, coverage reports, eval results), check timestamps. Stale artifacts from a prior session can mislead — regenerate if older than the latest relevant commit.
- **Environment assumptions**: If the handoff assumes specific env vars, running services, or tool versions, verify them. `which <tool>`, `<tool> --version`, and `env | grep <VAR>` are fast sanity checks.

**Same-session resume:** Did plan change? Context OK? Full checklist only on fresh session.

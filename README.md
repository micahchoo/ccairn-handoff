# ccairn-handoff

> Part of the **ccairn** family of Claude Code plugins for session lifecycle.
> Companions: ccairn-handoff (this — session boundaries) · [ccairn-librarian](https://github.com/micahchoo/ccairn-librarian) (`.claude/` stewardship).
> Family overview: [github.com/micahchoo/ccairn](https://github.com/micahchoo/ccairn).

> *Cairns are stone markers left by previous travelers showing the way through unfamiliar terrain.*

**Session continuity for long, decision-dense Claude Code sessions.** When context fills up, write a structured `HANDOFF.md` — a cairn the next traveler can verify and resume from. When you start a new session in a project with a HANDOFF.md, the bundled SessionStart hook auto-detects it and prompts you to validate.

**Event-driven, not state-driven.** This plugin fires when there is a specific *artifact* to act on (a HANDOFF.md you wrote at the end of the previous trip). Its sibling [ccairn-librarian](https://github.com/micahchoo/ccairn-librarian) fires on directory *conditions* (your `.claude/` has drifted) — different cadence, complementary scope.

## Who this is for

You run multi-hour Claude Code sessions on Sonnet/Haiku 200k windows (or hit the practical cliff on Opus 1M well before token exhaustion), where decisions, file references, and routing state matter more than message history. You're tired of either:

- pushing through with degraded reasoning past 70% context, or
- losing decisions and rationale to native compaction's lossy summary.

This plugin gives you a **typed handoff artifact** with file refs, validated claims, infrastructure deltas, and a session plan — generated when you say so or when context pressure crosses a threshold, then read and reconciled when you resume.

## Why not just native compaction?

`/compact` and auto-compaction produce a *prose summary* of the conversation — the model's best guess at what was important, with no structure, no provenance, no guarantee that file paths or decisions survived intact. Useful, lossy, ephemeral.

This plugin produces a **structured artifact**:

- typed sections (Goal, Progress, Key Decisions, Trajectory, Knowledge State, Next Steps),
- file paths with line refs,
- claims optionally validated against your project's mulch/skills/memory via qmd MCP (vanished references get `⚠ unverified:`),
- infrastructure delta vs. last known snapshot (hooks, plugins, skills that changed),
- an expertise sidecar (`HANDOFF-expertise.md`) with mulch records for the active domain.

Native compaction tries to extend one session. This plugin **ends one session cleanly** so the next one starts cold and oriented. The differentiation survives even a 10M-token context — the value is the *artifact contract*, not the size of the buffer it spans.

## Quick start

After install (see [Install](#install)):

1. **Working in a session that's filling up?** Type `/handoff`. The plugin writes `HANDOFF.md` to your project root, dispatches the close-loop agent to capture session learnings, and tells you it's safe to start fresh.
2. **Start a new Claude Code session** in the same project. The bundled SessionStart hook detects `HANDOFF.md` and surfaces a one-liner: *"HANDOFF.md detected — run /check-handoff to resume."*
3. **Type `/check-handoff`.** The plugin validates referenced files still exist, reconciles git state, surfaces any infrastructure drift, and proposes a session plan for what's next.

That's the loop. With zero optional integrations installed, you get a working handoff cycle. Add integrations to unlock richer behavior — see [Optional integrations](#optional-integrations).

## What you get

### User surface (the things you invoke)

| Command | Use when |
|---|---|
| `/handoff` | You want to wrap up a session — explicit user trigger, or when context pressure is high. |
| `/check-handoff` | You're starting a new session in a project with a `HANDOFF.md`. |
| `/triage` | The seeds `needs-triage` queue has accumulated (created by the close-loop agent and other automation) and you want to walk it: approve / defer / discard. |

The SessionStart hook will nudge you toward `/check-handoff` automatically when it sees a `HANDOFF.md`. `/check-handoff` will surface the triage queue if non-empty and recommend `/triage` before starting work.

### Under the hood

| Component | What it does |
|---|---|
| `skills/handoff/` | The writer skill — produces a structured HANDOFF.md and (optionally) a HANDOFF-expertise.md sidecar. |
| `skills/check-handoff/` | The reader skill — validates and reconciles HANDOFF.md, proposes a session plan. |
| `skills/triage/` | Walks the seeds `needs-triage` queue at session boundaries — closes the loop on issues created by the close-loop agent and other automation. Hard dep on `sd`. |
| `agents/record-extractor.md` | Slimmed close-loop agent dispatched by the writer. Extracts 8 categories of learnings (decisions, conventions, references, failures, plan-changes, corrections, clarifications, learnings) to mulch + seeds when those are installed. May produce `needs-triage` issues that `/triage` then processes. |
| `hooks/hooks.json` + `hooks/scripts/detect-handoff.sh` | SessionStart hook that auto-detects HANDOFF.md and surfaces it. |
| `scripts/readme-seam-check.sh` | Doc freshness check — flags drift between README claims and codebase ground truth. |
| `scripts/config-lens-structural.sh` | Infrastructure snapshot — produces a structural inventory of a `.claude/` config directory. |

## Install

```bash
# Local install for development
ln -s /path/to/handoff-plugin ~/.claude/plugins/installed/handoff
```

Or add via your Claude Code marketplace flow once published.

After install, the SessionStart hook activates automatically — no further wiring needed.

## Optional integrations

Each integration is **optional**. The plugin checks via `command -v` (CLI tools) or by attempting the call (MCPs) and silently skips its step if absent. Below — what each one *unlocks*, not what gets skipped:

| Integration | Unlocks |
|---|---|
| **mulch** (`ml` CLI) | • Close-loop agent persists 8 learning categories as JSONL records<br>• `HANDOFF-expertise.md` sidecar (structured domain knowledge for next agent)<br>• Assumption check — "did any assumptions prove wrong?" surfaced in handoff |
| **seeds** (`sd` CLI) | • In-progress issue sweep at handoff (updates and closes issues at session end)<br>• Triage queue surfaced on resume; `/triage` walks it<br>• Deferred work tracked across sessions, not just in HANDOFF.md prose |
| **qmd MCP** | • **Claim validation:** load-bearing claims are queried against your mulch/skills/memory collections; vanished references get `⚠ unverified:` prefix in HANDOFF.md<br>• Knowledge-state restore on resume (productive collections noted, gaps identified)<br>*Scope:* validates claims about mulch/skill/memory content — not source code. |
| **context MCP** *(@neuledge/context — **not** context-mode)* | • On resume, gap-packages noted in prior session's Knowledge State are auto-indexed before work starts — no re-discovery of library docs |

> **Disambiguation note:** the "context" referenced here is **[@neuledge/context](https://github.com/neuledge/context)** — a local-first documentation MCP for indexing library docs (`get_docs`, `search_packages`, `download_package`). It is **not** the [context-mode plugin](https://github.com/anthropics/claude-plugins) for batching tool output. Both are useful; only the @neuledge one is referenced by ccairn-handoff.

### Install commands

```bash
# mulch — structured project expertise records
bun install -g @os-eco/mulch-cli       # provides `ml`
# Repo: https://github.com/jayminwest/mulch

# seeds — git-native issue tracking
bun install -g @os-eco/seeds-cli       # provides `sd`
# Repo: https://github.com/jayminwest/seeds

# qmd — markdown corpus search (MCP)
bun install -g @tobilu/qmd             # provides `qmd`
# Repo: https://github.com/tobi/qmd
# Then register in ~/.claude.json:
#   "qmd": { "type": "stdio", "command": "qmd", "args": ["mcp"] }

# context — library docs MCP (@neuledge, NOT context-mode)
npm install -g @neuledge/context       # provides `context`
# Repo: https://github.com/neuledge/context
# Then register in ~/.claude.json:
#   "context": { "type": "stdio", "command": "context", "args": ["serve"] }
```

After registering MCP servers in `~/.claude.json`, restart Claude Code so the new servers load.

## Example HANDOFF.md output

A typical mid-feature handoff looks like:

```markdown
# Handoff

## Goal
Refactor the auth middleware to remove session-token storage (legal/compliance ask).

## Progress
- ✅ Mapped current middleware (src/auth/middleware.ts:1-340)
- ✅ Identified 4 call sites (api/users.ts:42, api/admin.ts:18, ws/handler.ts:103, jobs/cleanup.ts:55)
- 🔄 Replacing storage layer in middleware.ts:120-180 — token issuance done, validation path remaining
- ⬚ Migration script for existing sessions table rows
- ⬚ Update tests in __tests__/auth/

## Key Decisions
- Use signed JWT in cookie instead of server-stored session (decision-id: auth-2026-04-30-jwt) —
  meets compliance, no DB changes for new tokens.

## Trajectory
**How we got here:** Started by mapping the middleware end-to-end — discovered call site #4
(jobs/cleanup.ts) wasn't surfaced in the original ticket but had the same dependency.
Pivoted from "patch storage layer" to "replace it" once the cleanup job appeared.

**Shaky ground:** Haven't tested the JWT signing key rotation path yet — signing works,
rotation is theoretical.

## Next Steps
1. Finish validation path in middleware.ts:160-180 — match the issuance signing approach.
2. Write migration script for existing rows in `sessions` table.
3. Update tests in __tests__/auth/.

## Context Files
- src/auth/middleware.ts — the file under change
- docs/architecture/auth.md — current architecture (slightly stale, see "Shaky ground")
- HANDOFF-expertise.md — auto-generated mulch records for auth domain
```

The full template (with What Worked / What Didn't Work / Active Skills & Routing / Infrastructure Delta / Knowledge State sections) is in `skills/handoff/SKILL.md`.

## Success criteria

A working install of this plugin should produce these outcomes:

- **Resume time:** a fresh `/check-handoff` session reaches first productive edit in under 5 minutes, with no re-discovery of prior decisions.
- **Claim integrity (with qmd):** ≥80% of load-bearing claims in HANDOFF.md survive qmd validation. The remaining 20% are explicitly prefixed `⚠ unverified:` so the next agent doesn't trust them.
- **Capture coverage (with mulch):** every session-end produces ≥1 mulch record per active learning category present in the artifacts (decisions/conventions/failures/etc.). The "would-have-recorded" digest in the agent's output is empty.
- **Drift detection:** `Infrastructure Delta` section catches changes to plugins, hooks, or skills between handoff and resume — no silent breakage.

If any of these miss for your workflow, the plugin needs tuning, not patience.

## Customization

- **Threshold tuning:** the 60% / 75% / 85% context-usage thresholds in the writer skill are conservative for 200k windows. For Opus 1M, you may want to scale them down (5%/15%/25% absolute usage maps to roughly the same mental-fatigue point). Edit `skills/handoff/SKILL.md` decision table.
- **Skip the close-loop agent:** if mulch isn't your knowledge backend, edit `skills/handoff/SKILL.md` step 2 to remove the dispatch.
- **Swap qmd for another search backend:** the `qmd query` calls in handoff step 5.iv and check-handoff step 8b can be replaced with any tool that supports lex+vec retrieval over project markdown.

## Architecture

<details>
<summary>Component dependency graph</summary>

```
                 ┌──────────────────────┐
                 │   Claude Code host   │
                 └──────────┬───────────┘
                            │ loads
                            ▼
        ┌───────────────────────────────────────┐
        │  handoff plugin                       │
        │                                       │
        │  /handoff      → skill: handoff       │──┐
        │  /check-handoff→ skill: check-handoff │  │
        │  SessionStart  → hook: detect-handoff │  │ dispatches
        │                          ↓            │  ▼
        │                  scripts: readme-     │  ┌──────────────────┐
        │                  seam-check, config-  │  │ agent:           │
        │                  lens-structural      │  │ record-extractor │
        └───────────────────────────────────────┘  └─────────┬────────┘
                                                             │
   ╔═════════════════════════════════════════════════════════╪═════╗
   ║  Optional external integrations (silent skip if absent) │     ║
   ║                                                         ▼     ║
   ║   ┌──────────┐   ┌──────────┐   ┌──────────┐   ┌──────────┐   ║
   ║   │ ml CLI   │   │ sd CLI   │   │ qmd MCP  │   │ context  │   ║
   ║   │ (mulch)  │   │ (seeds)  │   │          │   │ MCP      │   ║
   ║   └──────────┘   └──────────┘   └──────────┘   └──────────┘   ║
   ╚═══════════════════════════════════════════════════════════════╝
```
</details>

<details>
<summary>Pipeline summaries</summary>

**Write pipeline (`/handoff`)** — read existing HANDOFF.md → dispatch record-extractor (retro mode) → seeds in-progress sweep → doc freshness checks → write structured sections → emit expertise sidecar → save → recommend `/check-handoff`. Full step-by-step in `skills/handoff/SKILL.md`.

**Read pipeline (`/check-handoff`)** — find HANDOFF.md → validate references → seeds context → freshness check → summarize → restore knowledge context → infrastructure drift check → propose session plan. Full step-by-step in `skills/check-handoff/SKILL.md`.

**Record-extractor sub-pipeline** — capability probe (`ml`/`sd` available?) → for each artifact item, classify into one of 8 categories → exact-title dedup → record (or add to "would-have-recorded" digest if tools missing). Full procedure in `agents/record-extractor.md`.
</details>

<details>
<summary>Integration touchpoints</summary>

| Step | Tool | If missing |
|---|---|---|
| handoff #2 (record-extractor's writes) | `ml`, `sd` | digest reports "would-have-recorded" |
| handoff #3 (in-progress sweep) | `sd` | skipped |
| handoff #5.i (assumption check) | `ml` | skipped |
| handoff #5.ii (readme seam) | bundled script | n/a |
| handoff #5.iv (claim validation) | `qmd` MCP | no `⚠ unverified:` prefixes added |
| handoff #8 (expertise sidecar) | `ml` | skipped |
| check-handoff #3 (seeds prime) | `sd` | skipped |
| check-handoff #8b (knowledge restore) | `qmd`, `context` MCP | skipped |
| check-handoff #9 (infrastructure drift) | bundled script | n/a |

</details>

## Install order & what changes when both plugins are present

Either order works — neither plugin depends on the other. Common sequencing:

1. **Install ccairn-handoff first** if your immediate pain is *running out of context mid-session*. You'll get `/handoff`, `/check-handoff`, `/triage`, and a SessionStart hook that detects HANDOFF.md.
2. **Install [ccairn-librarian](https://github.com/micahchoo/ccairn-librarian) second** when you notice `.claude/` rot — bloated CLAUDE.md, mystery skills, stale reference docs.

When both are installed, they don't overlap because they own different surfaces:

| Surface | Owns | Why no overlap |
|---|---|---|
| `HANDOFF.md` lifecycle (write, validate, resume) | ccairn-handoff | librarian doesn't touch session artifacts. |
| `.claude/INDEX.md`, `rules/`, `docs/`, `archive/` reorganization | ccairn-librarian | handoff doesn't reorganize the directory. |
| SessionStart "you have a HANDOFF.md, run /check-handoff" | ccairn-handoff (`detect-handoff.sh`) | Single artifact, single nudge. |
| SessionStart "your .claude/ has drifted" | ccairn-librarian (`ccairn-librarian-bus.sh`) | Composite directory state, single dispatcher. |
| Architectural snapshot of `.claude/` (hooks/skills/plugins) | ccairn-handoff (`config-lens-structural.sh`) — populates HANDOFF.md's Infrastructure Delta section. | librarian's `metastructure-audit.sh` is *meta*structure (depth budgets, MANIFEST/EXPIRATION markers) — orthogonal lens on the same substrate. |
| Quieting nudges per project | Both honor `.claude/.ccairn-quiet` | Shared family flag silences both plugins' SessionStart output. |

Family overview repo: **[github.com/micahchoo/ccairn](https://github.com/micahchoo/ccairn)** — manifest of plugins, design philosophy, family axes.

## Roadmap & known limitations

- **Context-budget reader (call for harness API):** the writer skill estimates context % heuristically because Claude Code does not expose actual token usage to plugins. A first-class API would convert this from heuristic to deterministic. Until then, the thresholds are guidance, not measurement.
- **Per-workflow bootstrap probe:** `check-handoff` step 3a (`init.sh` / `feature_list.json` regression) is shaped to one workflow. v1.x candidate: a pluggable "bootstrap probe" convention so users can declare their own session-start checks (test runner, dev-server health, lint pass).
- **Marketplace publication:** v1 is local-install only. Marketplace listing pending.

The slimmed `record-extractor` (8 core categories with `ml`/`sd` graceful degradation) is intentional — the full agent with foxhound dedup, orphan checking, retro lenses, and anti-pattern candidates lives in standalone configs and is overkill for most users.

## License

MIT

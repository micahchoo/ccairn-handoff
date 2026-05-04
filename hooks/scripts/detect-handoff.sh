#!/usr/bin/env bash
# detect-handoff.sh — SessionStart hook that surfaces HANDOFF.md when present.
# Quiet on success (no HANDOFF.md found = no output). Non-blocking.
# Honors .claude/.ccairn-quiet (shared family flag) — silences output if present.
set +e

# --- Family quiet-flag gate ---
PROJ_ROOT_FOR_QUIET=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
if [[ -f "$PROJ_ROOT_FOR_QUIET/.claude/.ccairn-quiet" ]]; then
  exit 0
fi

HANDOFF=""

# Check current working directory first
if [[ -f "HANDOFF.md" ]]; then
  HANDOFF="$(pwd)/HANDOFF.md"

# Then walk up to git root if available
elif command -v git >/dev/null 2>&1; then
  ROOT=$(git rev-parse --show-toplevel 2>/dev/null)
  if [[ -n "$ROOT" && -f "$ROOT/HANDOFF.md" ]]; then
    HANDOFF="$ROOT/HANDOFF.md"
  fi
fi

if [[ -n "$HANDOFF" ]]; then
  # Surface to model as additional SessionStart context
  age_days=0
  if [[ "$(uname)" == "Darwin" ]]; then
    mtime=$(stat -f %m "$HANDOFF" 2>/dev/null)
  else
    mtime=$(stat -c %Y "$HANDOFF" 2>/dev/null)
  fi
  if [[ -n "$mtime" ]]; then
    now=$(date +%s)
    age_days=$(( (now - mtime) / 86400 ))
  fi

  echo "[handoff] HANDOFF.md detected at: ${HANDOFF} (age: ${age_days}d)"
  echo "[handoff] Run /check-handoff to validate it and resume the prior session."
fi

exit 0

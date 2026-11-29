#!/usr/bin/env bash
#
# One dispatcher tick, deterministic: sync, find eligible cards, claim them, cut a
# fresh worktree for each, and print what to launch. The agent only relays this
# output to session.create - it never decides eligibility itself and never moves a
# card.
#
#   dispatch.sh [--dry-run]
#
# Prints IDLE, or one line per claimed card:
#   SPEC <n> <worktree path>
#   IMPLEMENT <n> <worktree path>
#
# --dry-run claims nothing and cuts nothing; it prints what would happen.
#
# The worktree is cut here rather than by session.create: OpenChamber's worktree
# hydration rejects some repositories ("hydration configuration is invalid") and
# leaves a half-bootstrapped checkout behind, so we do the git part ourselves.
set -euo pipefail

ROOT="$(git -C "${PWD}" rev-parse --show-toplevel 2>/dev/null || true)"
[[ -n "$ROOT" ]] || { echo "dispatch.sh: not inside a git repository" >&2; exit 2; }

BOARD="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/board.sh"
LOG="$ROOT/.ai/runs/dispatch.log"
DRY=0
[[ "${1:-}" == "--dry-run" ]] && DRY=1

BASE_BRANCH="${BOARD_BASE_BRANCH:-$(git -C "$ROOT" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##' || true)}"
BASE_BRANCH="${BASE_BRANCH:-develop}"
WT_ROOT="${BOARD_WORKTREE_ROOT:-$HOME/.local/share/opencode/worktree/board/$(basename "$ROOT")}"
STAMP="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

mkdir -p "$(dirname "$LOG")"
log() { printf '%s %s\n' "$STAMP" "$*" >>"$LOG"; }

"$BOARD" sync >/dev/null
items="$("$BOARD" list --json)"

pick() {
  jq -r --arg status "$1" --arg human "human" '
    map(select(.status == $status
               and .state == "OPEN"
               and ((.labels | index("in-progress")) | not)
               and ((.labels | index($human)) | not)))
    | sort_by(.number) | .[0].number // empty' <<<"$items"
}

cut_worktree() {
  local n="$1" kind="$2" name path
  name="$kind-$n"
  path="$WT_ROOT/$name"
  mkdir -p "$WT_ROOT"
  if [[ -e "$path" ]]; then
    log "worktree $path already exists, dropping it"
    git -C "$ROOT" worktree remove --force "$path" >/dev/null 2>&1 || rm -rf "$path"
    git -C "$ROOT" branch -D "openchamber/$name" >/dev/null 2>&1 || true
  fi
  git -C "$ROOT" worktree add -b "openchamber/$name" "$path" "$BASE_BRANCH" >/dev/null
  # The agent moves the card with board.sh from inside the worktree, so a base
  # branch without it hands out a card nobody can move. Fail before launching.
  if [[ ! -f "$path/.ai/scripts/board.sh" ]]; then
    CUT_REASON="base branch '$BASE_BRANCH' has no .ai/scripts/board.sh; merge the board tooling first"
    log "worktree $path is missing the board tooling"
    git -C "$ROOT" worktree remove --force "$path" >/dev/null 2>&1 || rm -rf "$path"
    git -C "$ROOT" branch -D "openchamber/$name" >/dev/null 2>&1 || true
    return 1
  fi
  CUT_PATH="$path"
}

out=()
for phase in spec:Spec implement:Todo; do
  column="${phase%%:*}"
  status="${phase##*:}"
  n="$(pick "$status")"
  [[ -n "$n" ]] || continue

  if [[ $DRY -eq 1 ]]; then
    out+=("$(echo "$column" | tr '[:lower:]' '[:upper:]') $n <dry-run>")
    continue
  fi

  "$BOARD" claim "$n" "$column" >/dev/null
  CUT_REASON="worktree creation failed"
  if ! cut_worktree "$n" "$column"; then
    "$BOARD" release "$n" "$CUT_REASON" >/dev/null
    log "worktree failed for $column $n: $CUT_REASON"
    continue
  fi
  path="$CUT_PATH"
  out+=("$(echo "$column" | tr '[:lower:]' '[:upper:]') $n $path")
done

if [[ ${#out[@]} -eq 0 ]]; then
  log "idle"
  echo IDLE
else
  [[ $DRY -eq 1 ]] || log "claimed ${out[*]}"
  printf '%s\n' "${out[@]}"
fi

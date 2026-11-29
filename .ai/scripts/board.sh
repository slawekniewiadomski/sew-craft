#!/usr/bin/env bash
#
# The board is the human control plane; this script is the machine contract.
# Every status move also writes the matching label, so `gh issue list` and any
# skill that reasons from labels never disagree with the board.
#
#   board.sh list [--status STATUS]... [--json]
#   board.sh get <issue>
#   board.sh set <issue> <status>
#   board.sh claim <issue> <spec|implement>
#   board.sh human <issue> [@login]   # hand it to a person; agents skip it
#   board.sh agent <issue>            # give it back to the agents
#   board.sh release <issue> [note]
#   board.sh sync                 # adopt new issues, close the loop on closed ones
#   board.sh stale [--hours N]    # claimed cards with no activity for N hours
#
# Statuses: Backlog, Spec, Spec-Ready, Todo, In Progress, PR Ready, Done
set -euo pipefail

ROOT="$(git -C "${PWD}" rev-parse --show-toplevel 2>/dev/null || true)"
[[ -n "$ROOT" ]] || { echo "board.sh: not inside a git repository" >&2; exit 2; }
CONFIG="${BOARD_CONFIG:-$ROOT/.ai/board.json}"

[[ -f "$CONFIG" ]] || { echo "board.sh: missing $CONFIG (run setup-board.sh)" >&2; exit 2; }

OWNER="$(jq -r .owner "$CONFIG")"
REPO="$(jq -r .repo "$CONFIG")"
PROJECT_ID="$(jq -r .projectId "$CONFIG")"
PROJECT_NUMBER="$(jq -r .number "$CONFIG")"
STATUS_FIELD="$(jq -r .statusFieldId "$CONFIG")"
LABEL_CLAIM="$(jq -r .labels.claim "$CONFIG")"
LABEL_SPEC_READY="$(jq -r .labels.specReady "$CONFIG")"
LABEL_REVIEW="$(jq -r .labels.review "$CONFIG")"
LABEL_HUMAN="$(jq -r '.labels.human // "human"' "$CONFIG")"

STATUSES=(Backlog Spec Spec-Ready Todo "In Progress" "PR Ready" Done)

die() { echo "board.sh: $*" >&2; exit 1; }
need_gh() { command -v gh >/dev/null || die "gh is not installed"; }

resolve_status() {
  local want
  want="$(echo "$1" | tr '[:upper:]' '[:lower:]' | tr ' _' '--')"
  local s
  for s in "${STATUSES[@]}"; do
    if [[ "$(echo "$s" | tr '[:upper:]' '[:lower:]' | tr ' _' '--')" == "$want" ]]; then
      echo "$s"
      return 0
    fi
  done
  die "unknown status '$1' (one of: ${STATUSES[*]})"
}

option_id() { jq -r --arg s "$1" '.options[$s]' "$CONFIG"; }

gql() {
  local query="$1" vars="${2:-{\}}"
  jq -n --arg q "$query" --argjson v "$vars" '{query:$q, variables:$v}' |
    gh api graphql --input -
}

ITEMS_QUERY='
query($id: ID!, $first: Int!, $after: String) {
  node(id: $id) {
    ... on ProjectV2 {
      items(first: $first, after: $after) {
        pageInfo { hasNextPage endCursor }
        nodes {
          id
          fieldValues(first: 30) {
            nodes {
              ... on ProjectV2ItemFieldSingleSelectValue {
                name
                field { ... on ProjectV2SingleSelectField { name } }
              }
            }
          }
          content {
            ... on Issue {
              number title state url
              labels(first: 30) { nodes { name } }
              assignees(first: 5) { nodes { login } }
            }
          }
        }
      }
    }
  }
}'

# All project items, normalized, as a JSON array on stdout.
fetch_items() {
  local after="" page
  local acc='[]'
  while :; do
    page="$(gql "$ITEMS_QUERY" "$(jq -n --arg id "$PROJECT_ID" --arg after "$after" \
      '{id:$id, first:100, after:(if $after == "" then null else $after end)}')")"
    acc="$(jq -n --argjson acc "$acc" --argjson page "$page" '
      $acc + ($page.data.node.items.nodes
        | map(select(.content != null and .content.number != null))
        | map({
            number: .content.number,
            itemId: .id,
            status: ((.fieldValues.nodes // [])
                     | map(select(.field.name == "Status")) | first | .name) // null,
            state: .content.state,
            title: .content.title,
            url: .content.url,
            labels: ((.content.labels.nodes // []) | map(.name)),
            assignees: ((.content.assignees.nodes // []) | map(.login))
          }))')"
    if [[ "$(jq -r '.data.node.items.pageInfo.hasNextPage' <<<"$page")" != "true" ]]; then
      break
    fi
    after="$(jq -r '.data.node.items.pageInfo.endCursor' <<<"$page")"
  done
  echo "$acc"
}

find_item() {
  local n="$1" items
  items="$(fetch_items)"
  jq -e --argjson n "$n" 'map(select(.number == $n)) | first' <<<"$items" >/dev/null \
    || die "#$n is not on the board (run: board.sh sync)"
  jq --argjson n "$n" 'map(select(.number == $n)) | first' <<<"$items"
}

add_label()  { gh issue edit "$1" --repo "$REPO" --add-label "$2" >/dev/null; }
drop_label() { gh issue edit "$1" --repo "$REPO" --remove-label "$2" >/dev/null 2>&1 || true; }

set_item_status() {
  gh project item-edit --id "$1" --project-id "$PROJECT_ID" \
    --field-id "$STATUS_FIELD" --single-select-option-id "$(option_id "$2")" >/dev/null
}

cmd_list() {
  local filters=() json=0
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --status) filters+=("$(resolve_status "$2")"); shift 2 ;;
      --json) json=1; shift ;;
      *) die "list: unknown argument '$1'" ;;
    esac
  done
  local items
  items="$(fetch_items)"
  if [[ ${#filters[@]} -gt 0 ]]; then
    local list
    list="$(printf '%s\n' "${filters[@]}" | jq -R . | jq -s .)"
    items="$(jq --argjson want "$list" 'map(select(.status as $s | $want | index($s)))' <<<"$items")"
  fi
  if [[ $json -eq 1 ]]; then
    echo "$items"
  else
    jq -r '.[] | "\(.number)\t\(.status)\t\(.state)\t\(.labels | join(","))\t\(.title)"' <<<"$items"
  fi
}

cmd_get() {
  [[ $# -eq 1 ]] || die "get: wants one issue number"
  find_item "$1" | jq .
}

cmd_set() {
  [[ $# -eq 2 ]] || die "set: wants <issue> <status>"
  local n="$1" status item item_id
  status="$(resolve_status "$2")"
  item="$(find_item "$n")"
  item_id="$(jq -r .itemId <<<"$item")"

  set_item_status "$item_id" "$status"

  # Mirror the status into labels so issues-as-data stays truthful.
  case "$status" in
    "In Progress")
      add_label "$n" "$LABEL_CLAIM"
      drop_label "$n" "$LABEL_REVIEW" ;;
    "Spec-Ready")
      add_label "$n" "$LABEL_SPEC_READY"
      drop_label "$n" "$LABEL_CLAIM" ;;
    "PR Ready")
      add_label "$n" "$LABEL_REVIEW"
      drop_label "$n" "$LABEL_CLAIM" ;;
    Done|Backlog)
      drop_label "$n" "$LABEL_CLAIM"
      drop_label "$n" "$LABEL_REVIEW" ;;
    Spec|Todo) : ;;
  esac

  echo "#$n -> $status"
}

cmd_claim() {
  [[ $# -eq 2 ]] || die "claim: wants <issue> <spec|implement>"
  local n="$1" phase="$2" item
  case "$phase" in spec|implement) ;; *) die "claim: phase must be spec or implement" ;; esac
  item="$(find_item "$n")"

  if jq -e --arg l "$LABEL_HUMAN" '.labels | index($l)' <<<"$item" >/dev/null; then
    die "#$n is marked $LABEL_HUMAN - an agent must not claim it"
  fi

  add_label "$n" "$LABEL_CLAIM"
  gh issue edit "$n" --repo "$REPO" --add-assignee @me >/dev/null
  gh issue comment "$n" --repo "$REPO" \
    --body "Claimed by the dispatcher ($phase) · $(date -u +%Y-%m-%dT%H:%M:%SZ)" >/dev/null

  # A spec card works where it was dragged to; an implementation only leaves Todo
  # once it is actually claimed, so Todo keeps meaning "approved, not started".
  if [[ "$phase" == implement ]]; then
    cmd_set "$n" "In Progress" >/dev/null
  fi
  echo "claimed #$n ($phase)"
}

cmd_release() {
  [[ $# -ge 1 && $# -le 2 ]] || die "release: wants <issue> [note]"
  local n="$1" note="${2:-Released claim}" item status
  drop_label "$n" "$LABEL_CLAIM"
  gh issue comment "$n" --repo "$REPO" --body "$note" >/dev/null

  # Never strand a card in In Progress: a released claim goes back to Todo, where
  # a human (or the next tick) can decide what to do with it.
  item="$(find_item "$n")"
  status="$(jq -r .status <<<"$item")"
  [[ "$status" == "In Progress" ]] && cmd_set "$n" Todo >/dev/null

  echo "released #$n"
}

# Adopt open issues that are not on the board yet, and close the loop on closed
# ones. Idempotent; the dispatcher runs it every tick.
# Hand a card to a person: agents skip it from then on, wherever it sits.
cmd_human() {
  [[ $# -ge 1 && $# -le 2 ]] || die "human: wants <issue> [@login]"
  local n="$1" who="${2:-}"
  add_label "$n" "$LABEL_HUMAN"
  if [[ -n "$who" ]]; then
    gh issue edit "$n" --repo "$REPO" --add-assignee "${who#@}" >/dev/null
  fi
  echo "#$n is human${who:+ ($who)}"
}

# Give a card back to the agents.
cmd_agent() {
  [[ $# -eq 1 ]] || die "agent: wants <issue>"
  local n="$1" item login
  item="$(find_item "$n")"
  drop_label "$n" "$LABEL_HUMAN"
  while read -r login; do
    [[ -n "$login" ]] && gh issue edit "$n" --repo "$REPO" --remove-assignee "$login" >/dev/null 2>&1 || true
  done < <(jq -r '.assignees[]?' <<<"$item")
  echo "#$n is back with the agents"
}

cmd_sync() {
  local items open_numbers on_board n adopted=0 closed=0
  items="$(fetch_items)"
  on_board="$(jq -r '.[].number' <<<"$items")"
  open_numbers="$(gh issue list --repo "$REPO" --state open --limit 400 --json number | jq -r '.[].number')"

  for n in $open_numbers; do
    if ! grep -qx "$n" <<<"$on_board"; then
      gh project item-add "$PROJECT_NUMBER" --owner "$OWNER" \
        --url "https://github.com/$REPO/issues/$n" >/dev/null
      adopted=$((adopted + 1))
    fi
  done

  # A closed issue belongs in Done, whatever closed it.
  while read -r n; do
    [[ -n "$n" ]] || continue
    cmd_set "$n" Done >/dev/null
    closed=$((closed + 1))
  done < <(jq -r '.[] | select(.state == "CLOSED" and .status != "Done") | .number' <<<"$items")

  echo "synced: adopted=$adopted closed=$closed"
}

# Claimed cards nobody is working on any more: no comment and no edit for N hours.
# Advisory only - the watchdog task releases them.
cmd_stale() {
  local hours=6
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --hours) hours="$2"; shift 2 ;;
      *) die "stale: unknown argument '$1'" ;;
    esac
  done
  local cutoff now items n last
  now="$(date -u +%s)"
  cutoff=$((now - hours * 3600))

  items="$(fetch_items)"
  jq -r --arg claim "$LABEL_CLAIM" \
    '.[] | select((.state == "OPEN") and (.labels | index($claim))) | .number' <<<"$items" |
  while read -r n; do
    [[ -n "$n" ]] || continue
    last="$(gh issue view "$n" --repo "$REPO" --json updatedAt,comments \
      --jq '[.updatedAt, (.comments[].createdAt? // empty)] | max')"
    if [[ "$(date -u -d "$last" +%s)" -lt "$cutoff" ]]; then
      echo "#$n last activity $last"
    fi
  done
}

main() {
  need_gh
  local cmd="${1:-}"; shift || true
  case "$cmd" in
    list) cmd_list "$@" ;;
    get) cmd_get "$@" ;;
    set) cmd_set "$@" ;;
    claim) cmd_claim "$@" ;;
    human) cmd_human "$@" ;;
    agent) cmd_agent "$@" ;;
    release) cmd_release "$@" ;;
    sync) cmd_sync "$@" ;;
    stale) cmd_stale "$@" ;;
    "") awk 'NR>=3 && /^set -euo/{exit} NR>=3' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' ;;
    *) die "unknown command '$cmd' (list, get, set, claim, human, agent, release, sync, stale)" ;;
  esac
}

main "$@"

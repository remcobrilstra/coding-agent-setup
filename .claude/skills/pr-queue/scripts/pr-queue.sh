#!/usr/bin/env bash
#
# pr-queue.sh - find pull requests that need attention from the current user
# and run Claude Code on each of them.
#
#   review    PRs where the current user is a requested reviewer and has not
#             reviewed yet            -> runs the pr-review skill
#   comments  open PRs created by the current user that have new comments
#                                     -> runs the handle-pr-comments skill
#   all       both (default)
#
# Usage: pr-queue.sh [review|comments|all] [--dry-run]
#
# Works on GitHub (gh) and Azure DevOps (az + azure-devops extension). The
# platform is taken from the repo's .claude/dev-setup/config.md, or detected from the
# origin remote when that says "auto".
#
# Environment:
#   CLAUDE_BIN             claude executable (default: claude)
#   CLAUDE_REVIEW_FLAGS    flags for review runs (space separated, replaces the default)
#   CLAUDE_COMMENTS_FLAGS  flags for comment-handling runs (same)
#   AZDO_USER              Azure DevOps sign-in name (email), when `az account show`
#                          cannot provide it (for example with PAT-only auth)
#
# Requires bash 3.2+, git, jq, claude, and gh or az.

set -euo pipefail

MODE="all"
DRY_RUN=0
for arg in "$@"; do
  case "$arg" in
    review|comments|all) MODE="$arg" ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown argument: $arg" >&2; exit 2 ;;
  esac
done

log()  { printf '[pr-queue] %s\n' "$*" >&2; }
die()  { log "error: $*"; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "'$1' is required but not installed"; }

CLAUDE_BIN="${CLAUDE_BIN:-claude}"
need git
need jq
[ "$DRY_RUN" -eq 1 ] || need "$CLAUDE_BIN"

cd "$(git rev-parse --show-toplevel)"

TOOLS_BASE='Read,Grep,Glob,Skill,Bash(git:*),Bash(gh:*),Bash(az:*)'
DEFAULT_REVIEW_FLAGS="--allowedTools $TOOLS_BASE,Write"
DEFAULT_COMMENTS_FLAGS="--permission-mode acceptEdits --allowedTools $TOOLS_BASE"
read -r -a REVIEW_FLAGS   <<< "${CLAUDE_REVIEW_FLAGS:-$DEFAULT_REVIEW_FLAGS}"
read -r -a COMMENTS_FLAGS <<< "${CLAUDE_COMMENTS_FLAGS:-$DEFAULT_COMMENTS_FLAGS}"

# --- state and locking --------------------------------------------------------
# Kept inside the git directory: local to this clone and never committed.

STATE_DIR="$(git rev-parse --git-common-dir)/pr-queue"
mkdir -p "$STATE_DIR"

LOCK="$STATE_DIR/lock"
if ! mkdir "$LOCK" 2>/dev/null; then
  die "another run is in progress (remove $LOCK if that is not the case)"
fi

ORIG_REF="$(git symbolic-ref --short -q HEAD || git rev-parse HEAD)"
cleanup() {
  rmdir "$LOCK" 2>/dev/null || true
  # The skills check out PR branches. Put the clone back where it was.
  local now
  now="$(git symbolic-ref --short -q HEAD || git rev-parse HEAD)"
  if [ "$now" != "$ORIG_REF" ]; then
    git checkout -q "$ORIG_REF" 2>/dev/null \
      || log "could not switch back to $ORIG_REF (now on $now)"
  fi
}
trap cleanup EXIT

tree_is_clean() { [ -z "$(git status --porcelain --untracked-files=no)" ]; }

# --- platform -----------------------------------------------------------------

REMOTE_URL="$(git remote get-url origin 2>/dev/null || true)"

detect_platform() {
  local configured=""
  if [ -f .claude/dev-setup/config.md ]; then
    configured="$(sed -n 's/^git_platform:[[:space:]]*\([a-z-]*\).*/\1/p' .claude/dev-setup/config.md | head -n 1)"
  fi
  case "$configured" in
    github|azure-devops) echo "$configured"; return ;;
  esac
  case "$REMOTE_URL" in
    *dev.azure.com*|*visualstudio.com*) echo "azure-devops" ;;
    *github*) echo "github" ;;
    "") die "no 'origin' remote; set git_platform in .claude/dev-setup/config.md" ;;
    *) die "cannot tell the git platform from '$REMOTE_URL'; set git_platform in .claude/dev-setup/config.md" ;;
  esac
}

PLATFORM="$(detect_platform)"

# --- GitHub -------------------------------------------------------------------

gh_init() {
  need gh
  ME="$(gh api user -q .login)"
}

# Output lines: <number> TAB <url> TAB <title>
gh_review_queue() {
  # A review request disappears once the reviewer submits a review, so this
  # list is exactly "requested from me and not reviewed yet".
  gh pr list --state open --search "user-review-requested:@me draft:false" \
    --json number,url,title --jq '.[] | [.number, .url, .title] | @tsv'
}

gh_my_prs() {
  gh pr list --state open --author "@me" \
    --json number,url,title --jq '.[] | [.number, .url, .title] | @tsv'
}

# One line per item that may need handling on PR $1.
gh_actionable() {
  gh api graphql -F owner='{owner}' -F repo='{repo}' -F pr="$1" -f query='
    query($owner:String!,$repo:String!,$pr:Int!){
      repository(owner:$owner,name:$repo){
        pullRequest(number:$pr){
          reviewThreads(first:100){nodes{
            isResolved
            comments(last:1){nodes{databaseId author{login}}}
          }}
          comments(last:50){nodes{databaseId author{login __typename}}}
          reviews(last:50){nodes{databaseId body author{login __typename}}}
        }
      }
    }' | jq -r --arg me "$ME" '
      .data.repository.pullRequest as $p
      | [ $p.reviewThreads.nodes[] | select(.isResolved | not)
          | .comments.nodes[-1] | select(. != null and .author.login != $me)
          | "thread:\(.databaseId)" ]
      + [ $p.comments.nodes[]
          | select(.author.login != $me and .author.__typename != "Bot")
          | "comment:\(.databaseId)" ]
      + [ $p.reviews.nodes[]
          | select((.body // "") != "" and .author.login != $me and .author.__typename != "Bot")
          | "review:\(.databaseId)" ]
      | .[]'
}

# --- Azure DevOps -------------------------------------------------------------

azdo_init() {
  need az
  local url="${REMOTE_URL%.git}" org_name
  local re_new='dev\.azure\.com[:/]+(v3/)?([^/]+)/([^/]+)/(_git/)?([^/]+)$'
  local re_old='^https://([^./@]+)\.visualstudio\.com/(DefaultCollection/)?([^/]+)/_git/([^/]+)$'
  if [[ $url =~ $re_new ]]; then
    org_name="${BASH_REMATCH[2]}"
    AZ_ORG="https://dev.azure.com/$org_name"
    AZ_PROJECT="${BASH_REMATCH[3]}"
    AZ_REPO="${BASH_REMATCH[5]}"
  elif [[ $url =~ $re_old ]]; then
    AZ_ORG="https://${BASH_REMATCH[1]}.visualstudio.com"
    AZ_PROJECT="${BASH_REMATCH[3]}"
    AZ_REPO="${BASH_REMATCH[4]}"
  else
    die "cannot parse Azure DevOps remote '$REMOTE_URL'"
  fi
  AZ_PROJECT="${AZ_PROJECT//%20/ }"
  AZ_REPO="${AZ_REPO//%20/ }"

  ME="${AZDO_USER:-$(az account show --query user.name -o tsv 2>/dev/null || true)}"
  [ -n "$ME" ] || die "cannot determine the Azure DevOps user; set AZDO_USER to your sign-in email"
  ME="$(printf '%s' "$ME" | tr '[:upper:]' '[:lower:]')"
}

azdo_pr_url() { printf '%s/%s/_git/%s/pullrequest/%s' "$AZ_ORG" "${AZ_PROJECT// /%20}" "${AZ_REPO// /%20}" "$1"; }

azdo_threads() {
  az devops invoke --org "$AZ_ORG" --area git --resource pullRequestThreads \
    --route-parameters "project=$AZ_PROJECT" "repositoryId=$AZ_REPO" "pullRequestId=$1" \
    --api-version 7.1 --http-method GET -o json
}

azdo_review_queue() {
  # Reviewer with no vote yet. Because the pr-review skill comments without
  # voting, a PR also counts as reviewed once it has a comment from this user.
  az repos pr list --org "$AZ_ORG" --project "$AZ_PROJECT" --repository "$AZ_REPO" \
      --reviewer "$ME" --status active -o json \
    | jq -r --arg me "$ME" '
        .[] | select(.isDraft | not)
        | select(any(.reviewers[]?; ((.uniqueName // "") | ascii_downcase) == $me and .vote == 0))
        | [.pullRequestId, .title] | @tsv' \
    | while IFS=$'\t' read -r id title; do
        local mine
        mine="$(azdo_threads "$id" | jq --arg me "$ME" '
          [ .value[]? | select(.isDeleted | not) | .comments[]?
            | select(.commentType != "system" and ((.author.uniqueName // "") | ascii_downcase) == $me) ]
          | length')"
        [ "$mine" -eq 0 ] && printf '%s\t%s\t%s\n' "$id" "$(azdo_pr_url "$id")" "$title"
      done
}

azdo_my_prs() {
  az repos pr list --org "$AZ_ORG" --project "$AZ_PROJECT" --repository "$AZ_REPO" \
      --creator "$ME" --status active -o json \
    | jq -r '.[] | [.pullRequestId, .title] | @tsv' \
    | while IFS=$'\t' read -r id title; do
        printf '%s\t%s\t%s\n' "$id" "$(azdo_pr_url "$id")" "$title"
      done
}

azdo_actionable() {
  azdo_threads "$1" | jq -r --arg me "$ME" '
    .value[]? | select(.isDeleted | not)
    | select(.status == "active" or .status == "pending")
    | .id as $tid
    | [ .comments[]? | select(.commentType != "system" and (.isDeleted | not)) ] | last
    | select(. != null and ((.author.uniqueName // "") | ascii_downcase) != $me)
    | "thread:\($tid):\(.id)"'
}

# --- dispatch -----------------------------------------------------------------

case "$PLATFORM" in
  github)       gh_init;   P=gh ;;
  azure-devops) azdo_init; P=azdo ;;
esac
log "platform: $PLATFORM, user: $ME"

run_claude() {
  local prompt="$1"; shift
  if [ "$DRY_RUN" -eq 1 ]; then
    log "dry run, would execute: $CLAUDE_BIN -p \"$prompt\" $*"
    return 0
  fi
  # stdin is redirected so claude does not consume the PR list being looped over.
  "$CLAUDE_BIN" -p "$prompt" "$@" < /dev/null
}

process_reviews() {
  local count=0 number url title
  while IFS=$'\t' read -r number url title; do
    [ -n "$number" ] || continue
    count=$((count + 1))
    log "review: #$number $title"
    run_claude "Use the pr-review skill to review pull request #$number ($url) and post the findings to the pull request." \
      "${REVIEW_FLAGS[@]}" || log "review of #$number failed; it stays in the queue"
  done < <("${P}_review_queue")
  log "review: $count pull request(s) in the queue"
}

process_comments() {
  if ! tree_is_clean; then
    log "comments: skipped, the working tree has uncommitted changes and handling comments switches branches"
    return 0
  fi
  local count=0 number url title current seen fresh
  while IFS=$'\t' read -r number url title; do
    [ -n "$number" ] || continue
    seen="$STATE_DIR/comments-$number"
    current="$("${P}_actionable" "$number" | sort -u)"
    [ -n "$current" ] || continue
    # Only act when something appeared that an earlier run has not handled.
    fresh="$(comm -13 <(sort -u "$seen" 2>/dev/null || true) <(printf '%s\n' "$current"))"
    [ -n "$fresh" ] || continue
    count=$((count + 1))
    log "comments: #$number $title ($(printf '%s\n' "$fresh" | wc -l | tr -d ' ') new)"
    if run_claude "Use the handle-pr-comments skill to handle all open comments on pull request #$number ($url)." \
         "${COMMENTS_FLAGS[@]}"; then
      [ "$DRY_RUN" -eq 1 ] || printf '%s\n' "$current" > "$seen"
    else
      log "handling comments on #$number failed; it will be retried next run"
    fi
    git checkout -q "$ORIG_REF" 2>/dev/null || true
  done < <("${P}_my_prs")
  log "comments: $count pull request(s) with new comments"
}

case "$MODE" in
  review)   process_reviews ;;
  comments) process_comments ;;
  all)      process_reviews; process_comments ;;
esac

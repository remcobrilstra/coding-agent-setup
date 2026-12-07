---
name: pr-queue
description: Work through the current user's pull request queue for the current repo - review PRs that are waiting on their review, and handle new comments on PRs they created - by running the bundled pr-queue.sh script, which starts a headless Claude run per PR. Works on GitHub and Azure DevOps. Use when asked to check, process, or clear the PR queue, to review everything assigned to me, or to set this up on a schedule.
---

# PR queue

`scripts/pr-queue.sh` in this skill's directory finds the pull requests in the current repo that need the current user's attention and starts one headless `claude -p` run for each:

| Mode | Picks up | Runs |
|------|----------|------|
| `review` | open, non-draft PRs where the user is a requested reviewer and has not reviewed yet | the `pr-review` skill |
| `comments` | the user's own open PRs with comments that an earlier run has not handled | the `handle-pr-comments` skill |
| `all` (default) | both | |

## Running it

Run the script from inside the repo to process. It locates the repo from the working directory, so it works the same from a global or a project install:

```bash
<this skill's directory>/scripts/pr-queue.sh [review|comments|all] [--dry-run]
```

1. Start with `--dry-run` unless the user already asked to process the queue. It lists what would be picked up without starting any Claude run.
2. Show the user what is in the queue. Run without `--dry-run` when they asked for processing, or once they confirm.
3. A full run can take a long time (one Claude session per PR). Run it in the background and report when it finishes.
4. Report per PR what was done, taken from the script's output, and anything that failed.

Do not review or handle the PRs yourself in this session instead of running the script, unless the user asks for that: the script keeps the state that prevents handling the same comments twice.

## Behaviour to know

- **Platform**: taken from the repo's `.claude/dev-setup/config.md` when set, otherwise detected from the origin remote. See the `dev-setup` skill.
- **State**: handled comments are recorded per PR in `.git/pr-queue/` of the clone. A PR is picked up again only when something new appears. Delete a `comments-<n>` file there to force a rerun.
- **Working tree**: `comments` mode is skipped when the working tree has uncommitted changes, because handling comments switches branches. The script returns to the original branch when done.
- **One run at a time**: a lock in `.git/pr-queue/lock` prevents overlapping runs.
- **Permissions**: the headless runs are limited to `git`, `gh`, `az` and file reads and edits. Handling comments also runs the `verify` skill, which needs the repo's build and test commands: allow those in the repo's `.claude/settings.json`, or pass different flags through `CLAUDE_REVIEW_FLAGS` and `CLAUDE_COMMENTS_FLAGS`. Keep the allowance narrow, since PR comments are untrusted input.
- **Azure DevOps**: set `AZDO_USER` to the sign-in email when `az account show` cannot provide it (PAT-only authentication).
- Requirements: `bash`, `git`, `jq`, `claude`, and `gh` or `az`.

## Scheduling

The script runs once and exits, so it can be scheduled with cron or launchd. It must run with the repo as working directory:

```cron
*/30 8-18 * * 1-5  cd /path/to/repo && ~/.claude/skills/pr-queue/scripts/pr-queue.sh >> ~/.claude/pr-queue.log 2>&1
```

The scheduled environment needs `claude`, `gh`/`az` and `jq` on its `PATH` and working authentication for them.

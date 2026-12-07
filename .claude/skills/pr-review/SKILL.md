---
name: pr-review
description: Review a pull request against the global review rules and the repo's review-guidance.md, and post the findings as PR comments. Works on GitHub and Azure DevOps. Use when asked to review a PR (by number, URL, or the current branch's PR). Also used by the pr skill to review a local branch before a PR exists.
---

# PR review

Review a pull request and post the findings as comments on it.

## Platform

Read `../dev-setup/SKILL.md` (the `dev-setup` skill, installed next to this one; paths are relative to this skill's directory) to determine the git platform, then read its adapter in `../dev-setup/git-platforms/`. Operation names in *italics* below are headings in that adapter, which holds the actual commands. If the platform cannot be determined, stop and ask.

## Modes

- **PR mode** (default): the target is an existing PR, given as a number or URL, or else the PR of the current branch (*Find PR for branch*). Findings are posted to the PR.
- **Local mode**: there is no PR yet (the `pr` skill calls this before creating one). Review `git diff <base>...HEAD` and report the findings in the conversation only. Post nothing. This mode needs no platform access.

## 1. Load the rules

Read both, where they exist. The paths come from the repo config; the defaults are:

1. Global review rules: `~/.claude/review-rules.md`
2. Repo guidance: `review-guidance.md` at the repo root (fall back to `docs/`)

Repo guidance wins where the two conflict. If neither file exists, say so in the summary and review on general grounds: correctness, security, error handling, test coverage, and consistency with the surrounding code. Also apply `CLAUDE.md` conventions.

## 2. Gather context

Use *View PR*, *Get PR diff* and *List comment threads* (to know what was already raised).

Read the PR description and any linked task to learn what the change is meant to do. Read the changed files in full, not only the diff hunks, along with callers and tests of the changed code where a finding depends on them. Use *Check out PR* when the working tree is clean; otherwise read files at the head commit with `git show <sha>:<path>`.

## 3. Review

Look for, in priority order:

1. Bugs: wrong logic, unhandled cases, broken callers, race conditions, data loss
2. Security issues: injection, missing authorisation, leaked secrets
3. Violations of the global rules or repo guidance (cite the rule)
4. Missing or inadequate tests for changed behaviour
5. Does the change do what the description and linked task say, without unrelated extras?
6. Maintainability problems worth the author's time

Verify each finding before reporting it: trace the code path and confirm the problem is real and is introduced by this PR. Drop anything speculative, anything a linter or formatter already enforces, and pure style preferences not backed by a rule. Skip findings already raised in an existing thread.

Give each finding a severity:

- **blocking**: must be fixed before merge (bugs, security, rule violations marked as mandatory)
- **suggestion**: should be considered, not required
- **nit**: minor; keep these few

## 4. Post (PR mode only)

Use *Post review*. The adapter decides the shape: one batched review on GitHub, one thread per finding plus a summary thread on Azure DevOps.

- Each inline comment: severity, what is wrong, a concrete case where it fails, and a suggested fix (as a suggestion block when the fix is a few lines).
- Anchor each comment to the changed line it is about. A finding about code outside the diff goes in the summary instead.
- Summary: one-paragraph verdict, counts per severity, and which rule files were applied.
- Comment only. Do not approve, reject, vote, or request changes unless the user asked for that explicitly.
- No findings: post a short summary saying what was reviewed and that nothing was found.

Write any request payload to a temporary file outside the repo, and do not commit it.

## 5. Report

Tell the user the verdict, the findings by severity with `file:line`, and the link to the PR. In local mode, the list of findings is the result; state clearly whether any are blocking.

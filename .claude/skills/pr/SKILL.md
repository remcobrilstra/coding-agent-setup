---
name: pr
description: Create a pull request for the current branch using the repo's PR description template, after the verify and pr-review skills have both run cleanly. Works on GitHub and Azure DevOps. Use when asked to open, create, or raise a PR.
---

# PR

Create a pull request for the current branch. A PR is only created once the change is verified and reviewed.

## Platform

Read `../dev-setup/SKILL.md` (the `dev-setup` skill, installed next to this one; paths are relative to this skill's directory) to determine the git platform and the task tracker, then read the adapter for each (`../dev-setup/git-platforms/`, `../dev-setup/task-trackers/`). Operation names in *italics* below are headings in those adapters, which hold the actual commands. If the platform cannot be determined, stop and ask.

## 1. Preconditions

- The current branch is not the default branch (*Default branch*). If it is, create a feature branch first and move the work there.
- All intended work is committed. Commit outstanding changes that belong to the task; ask about anything that looks unrelated.
- No PR exists yet for this branch (*Find PR for branch*). If one does, use *Update PR* instead of creating a second one.
- The base branch is the default branch unless the user named another.

## 2. Gates

Both gates must pass on the commits that will be in the PR. A run from earlier in the session only counts if no commits were added since.

1. **Verify**: run the `verify` skill. Continue only on a **Verified** result. On **Failed**, fix and rerun. On **Incomplete**, stop and ask the user whether to go ahead, and record the steps that did not run in the PR description.
2. **Review**: run the `pr-review` skill in local mode against the base branch. Fix every blocking finding, and apply suggestions that are clearly right. If fixes were made, rerun `verify`, then review the new changes.

Do not create the PR while a gate is failing. If a gate cannot be satisfied, report why and stop.

## 3. Write the description

Find the template, first match wins:

1. The platform's template (*PR template location*)
2. `template.md` in this skill's directory

Fill in every section from the actual diff and commits (`git log <base>..HEAD`, `git diff <base>...HEAD`). Keep the template's headings and checklists; write "N/A" with a reason rather than deleting a section. Describe what changed and why, how it was tested (taken from the verify result), and anything a reviewer should look at closely.

When the work belongs to a task, link it the way the tracker adapter prescribes (*Link PR to task*). That can mean a keyword in the description, a flag on PR creation, the task key in the title, or a combination.

Title: short and imperative, following the repo's convention as seen in *Recent merged PRs*.

Respect platform limits noted in the adapter (for example the description length limit on Azure DevOps): shorten the description rather than letting it be cut off.

## 4. Create

Push the branch and use *Create PR*. Write the description to a temporary file outside the repo. Create the PR as ready for review unless the user asked for a draft. Add labels, reviewers, or other metadata only when the repo's conventions or the user call for them.

If there is a task, finish with the tracker's *Set in review*.

## 5. Report

Give the PR URL, the verify verdict, and a one-line summary of the review outcome, including any suggestion that was deliberately not applied.

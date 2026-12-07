---
name: dev-setup
description: Shared reference for the dev workflow skills (verify, pr-review, pr, handle-pr-comments, task-completion, pr-queue) - determines which git platform (GitHub, Azure DevOps) and task tracker (GitHub Issues, Azure Boards, Jira, custom) a repo uses and holds the adapter with the concrete commands for each. Read by those skills before any platform or tracker call. Invoke directly to show what is detected for the current repo or to create the repo's config file.
---

# Dev setup

The workflow skills are written against two abstractions: a **git platform** (where pull requests live) and a **task tracker** (where the backlog lives). This skill resolves which ones the current repo uses and points to the adapter holding the commands.

All paths below are relative to this skill's directory unless they start with `.claude/`, which means the repo being worked on.

## 1. Read the repo config, if there is one

`.claude/dev-setup/config.md` in the repo. It is optional. Without it, every setting is `auto` and the defaults below apply. `config.template.md` in this skill's directory is the template for it.

Settings it can hold: `git_platform`, `task_tracker`, `global_review_rules` (default `~/.claude/review-rules.md`), `repo_review_guidance` (default `review-guidance.md`), and tracker details such as project keys and status names.

## 2. Resolve the git platform

Use `git_platform` from the repo config when it is not `auto`. Otherwise look at `git remote get-url origin`:

| Remote host contains | Platform | Adapter |
|---|---|---|
| `github.com` (or a GitHub Enterprise host) | `github` | `git-platforms/github.md` |
| `dev.azure.com`, `visualstudio.com` | `azure-devops` | `git-platforms/azure-devops.md` |

## 3. Resolve the task tracker

Use `task_tracker` from the repo config when it is not `auto`. Otherwise it is the tracker native to the git platform: `github-issues` on GitHub, `azure-boards` on Azure DevOps. Jira and custom trackers are never auto-detected.

| Tracker | Adapter |
|---|---|
| `github-issues` | `task-trackers/github-issues.md` |
| `azure-boards` | `task-trackers/azure-boards.md` |
| `jira` | `task-trackers/jira.md` |
| `custom` | `.claude/dev-setup/task-trackers/custom.md` in the repo |

A custom tracker is specific to a repo, so its adapter lives in the repo. Create it from `task-trackers/custom.template.md`.

## 4. Read the adapter

Read the resolved adapter file in full. The calling skill names operations in *italics*; each is a heading in the adapter.

If the platform or tracker cannot be determined (no remote, unknown host, missing adapter, blank operation in a custom adapter), stop and ask the user. Do not fall back to GitHub and do not improvise against an unknown system.

## When invoked directly

Report the resolved git platform and task tracker for the current repo and how each was determined (config or detection), and whether the needed CLI (`gh`, `az`) is installed and authenticated. If the user wants settings that differ from the defaults, create `.claude/dev-setup/config.md` in the repo from `config.template.md`, and the custom tracker adapter when the tracker is `custom`.

## Adding a platform or tracker

Copy an existing adapter into `git-platforms/` or `task-trackers/`, keep the same operation headings, replace the commands, and add a row to the table above. Skills refer to operations by heading name, so the headings are the contract.

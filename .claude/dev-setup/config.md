# Dev setup configuration

The skills in `.claude/skills/` are written against two abstractions: a **git platform** (where pull requests live) and a **task tracker** (where the backlog lives). This file says which ones this repo uses. Each skill reads it first, then loads the matching adapter file for the concrete commands.

## Settings

```yaml
git_platform: auto        # auto | github | azure-devops
task_tracker: auto        # auto | github-issues | azure-boards | jira | custom
global_review_rules: ~/.claude/review-rules.md
repo_review_guidance: review-guidance.md
```

## Resolving `auto`

**git_platform**: look at `git remote get-url origin`.

| Remote host contains | Platform | Adapter |
|---|---|---|
| `github.com` (or a GitHub Enterprise host) | `github` | `git-platforms/github.md` |
| `dev.azure.com`, `visualstudio.com` | `azure-devops` | `git-platforms/azure-devops.md` |

**task_tracker**: `auto` means the tracker native to the git platform: `github-issues` on GitHub, `azure-boards` on Azure DevOps. Jira and custom trackers are never auto-detected and must be set here.

| Tracker | Adapter |
|---|---|
| `github-issues` | `task-trackers/github-issues.md` |
| `azure-boards` | `task-trackers/azure-boards.md` |
| `jira` | `task-trackers/jira.md` |
| `custom` | `task-trackers/custom.md` |

If the platform or tracker cannot be determined (no remote, unknown host, adapter missing), stop and ask the user rather than guessing. Do not fall back to GitHub.

## Tracker details

Fill in what applies. Skills use these instead of guessing.

```yaml
# azure-boards
# organization: https://dev.azure.com/<org>
# project: <project>
# area_path:
# states: { ready: "New", in_progress: "Active", in_review: "Resolved" }

# jira
# base_url: https://<site>.atlassian.net
# project_key: ABC
# statuses: { ready: "To Do", in_progress: "In Progress", in_review: "In Review" }

# github-issues
# labels: { in_progress: "in-progress", needs_input: "needs-input", blocked: "blocked" }
```

## Adding a platform or tracker

Copy an existing adapter, keep the same operation headings, and replace the commands. Skills refer to operations by heading name, so the headings are the contract.

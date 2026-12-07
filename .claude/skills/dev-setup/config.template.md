# Dev setup configuration

Per-repo settings for the dev workflow skills. Copy this file to `.claude/dev-setup/config.md` in the repo and change what differs from the defaults. The file is optional: without it everything is `auto`. The `dev-setup` skill explains how the values are resolved.

## Settings

```yaml
git_platform: auto        # auto | github | azure-devops
task_tracker: auto        # auto | github-issues | azure-boards | jira | custom
global_review_rules: ~/.claude/review-rules.md
repo_review_guidance: review-guidance.md
```

`auto` detects the git platform from the origin remote and uses the platform's own tracker. Jira and custom trackers must be set explicitly. For `custom`, also create `.claude/dev-setup/task-trackers/custom.md` from the template in the `dev-setup` skill.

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

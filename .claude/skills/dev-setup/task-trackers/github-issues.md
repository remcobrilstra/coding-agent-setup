# Task tracker adapter: GitHub Issues

Tool: the `gh` CLI. Status is expressed with assignment and labels. Label names come from the repo config when set; the defaults are `in-progress`, `needs-input` and `blocked`. Create a missing label with `gh label create <name>` instead of skipping the status update. If the repo also uses a Project board with a Status field, update that field too (`gh project item-edit`).

## Task reference format

`#<n>`, for example `#123`.

## List ready tasks

```bash
gh issue list --state open --search "no:assignee -label:in-progress -label:blocked -label:needs-input sort:created-asc" \
  --json number,title,labels,milestone,createdAt
```

Priority: priority labels first (`P0`, `priority:high` and similar), then milestone due date, then oldest.

## Read task

```bash
gh issue view <n> --json number,title,body,author,labels,assignees,milestone,comments
```

## Set in progress

```bash
gh issue edit <n> --add-assignee @me --add-label in-progress
```

## Post comment

```bash
gh issue comment <n> --body-file <file>
```

Mention with `@<login>`.

## Flag needs input

```bash
gh issue edit <n> --add-label needs-input        # clear with --remove-label needs-input
```

## Link PR to task

Put `Closes #<n>` in the PR description. The issue then shows the PR and closes when it merges.

## Set in review

Nothing to do beyond the link: an open PR with `Closes #<n>` is the in-review state. Remove `in-progress` only if the repo uses a separate review label.

## Mark blocked or release

```bash
gh issue edit <n> --add-label blocked --remove-label in-progress
gh issue edit <n> --remove-assignee @me --remove-label in-progress      # give the task back
```

## Create follow-up task

```bash
gh issue create --title "<title>" --body-file <file>
```

# Task tracker adapter: Azure Boards

Tool: the `az` CLI with the `azure-devops` extension. Organization and project come from the repo config, or from the git remote when the repo is hosted on Azure DevOps:

```bash
az devops configure --defaults organization=https://dev.azure.com/<org> project=<project>
```

State names depend on the project's process template, so take them from the repo config when set. Otherwise read the states of an existing work item of the same type and map them:

| Process | Ready | In progress | In review |
|---|---|---|---|
| Agile | New | Active | Resolved |
| Scrum | New / Approved | Committed | Committed (no review state) |
| Basic | To Do | Doing | Doing (no review state) |

There is no built-in "needs input" or "blocked" state. Use the tags `needs-input` and `blocked`.

## Task reference format

`AB#<id>`, for example `AB#123`. This form creates a link when used in a commit message or PR description.

## List ready tasks

```bash
az boards query --wiql "SELECT [System.Id], [System.Title], [Microsoft.VSTS.Common.Priority] FROM WorkItems
  WHERE [System.TeamProject] = @project AND [System.State] = '<ready state>' AND [System.AssignedTo] = ''
  AND [System.WorkItemType] IN ('User Story','Product Backlog Item','Task','Bug','Issue')
  AND NOT [System.Tags] CONTAINS 'blocked' AND NOT [System.Tags] CONTAINS 'needs-input'
  ORDER BY [Microsoft.VSTS.Common.Priority] ASC, [Microsoft.VSTS.Common.StackRank] ASC" -o json
```

Add `AND [System.IterationPath] = @currentIteration('<team>')` to stay within the current sprint, and an `[System.AreaPath] UNDER` clause when the repo config sets an area path. The result order is the priority order.

## Read task

```bash
az boards work-item show --id <id> --expand all -o json
```

The description is `fields["System.Description"]`, acceptance criteria are `fields["Microsoft.VSTS.Common.AcceptanceCriteria"]`. Both are HTML. Discussion comments need the REST API:

```bash
az devops invoke --area wit --resource comments --route-parameters project=<project> workItemId=<id> \
  --api-version 7.1-preview --http-method GET -o json
```

## Set in progress

```bash
az boards work-item update --id <id> --state "<in-progress state>" --assigned-to "<current user email>"
```

## Post comment

```bash
az boards work-item update --id <id> --discussion "<text>"
```

The text is HTML. A mention only notifies in the form `<a href="#" data-vss-mention="version:2.0,<user GUID>">@Display Name</a>`; a plain `@name` notifies nobody.

## Flag needs input

Tags are replaced as a whole, so read the current value of `System.Tags` first and write back the full list:

```bash
az boards work-item update --id <id> --fields "System.Tags=<existing tags>; needs-input"
```

## Link PR to task

- PR on Azure Repos: pass `--work-items <id>` to `az repos pr create`, or afterwards `az repos pr work-item add --id <pr> --work-items <id>`.
- PR on GitHub (with the Azure Boards GitHub app installed): put `AB#<id>` in the PR description. `Fixes AB#<id>` also transitions the work item when the PR merges.

## Set in review

```bash
az boards work-item update --id <id> --state "<in-review state>"
```

Skip this when the process has no review state or when the project completes work items automatically on PR merge.

## Mark blocked or release

Add the `blocked` tag as under "Flag needs input". To give the task back:

```bash
az boards work-item update --id <id> --state "<ready state>" --assigned-to ""
```

## Create follow-up task

```bash
az boards work-item create --type "<type>" --title "<title>" --description "<html>"
az boards work-item relation add --id <new id> --relation-type related --target-id <id>
```

# Task tracker adapter: Jira

Access, first one available:

1. **Atlassian MCP tools**, when the session has them connected. Use their search, read, transition and comment tools for the operations below.
2. **REST API** with `curl`, using `JIRA_BASE_URL`, `JIRA_EMAIL` and `JIRA_API_TOKEN` from the environment (`-u "$JIRA_EMAIL:$JIRA_API_TOKEN"`). The examples below use this form.

If neither is available, stop and tell the user what is missing. Never write a token into a file or a command that gets committed.

Project key and status names come from the repo config. Workflows differ per project, so look up the real transitions rather than assuming names.

## Task reference format

The issue key, for example `ABC-123`.

## List ready tasks

```bash
curl -s -u "$JIRA_EMAIL:$JIRA_API_TOKEN" -G "$JIRA_BASE_URL/rest/api/3/search/jql" \
  --data-urlencode 'jql=project = ABC AND status = "To Do" AND assignee IS EMPTY AND (labels IS EMPTY OR labels NOT IN (blocked, needs-input)) ORDER BY Rank ASC' \
  --data-urlencode 'fields=summary,priority,issuetype,labels'
```

`ORDER BY Rank ASC` is the backlog order. Add `AND sprint IN openSprints()` to stay within the active sprint.

## Read task

```bash
curl -s -u "$JIRA_EMAIL:$JIRA_API_TOKEN" "$JIRA_BASE_URL/rest/api/2/issue/ABC-123?fields=summary,description,status,assignee,reporter,labels,issuelinks,comment"
```

API v2 returns the description and comments as plain wiki text; v3 returns Atlassian Document Format JSON. Check `issuelinks` for "is blocked by" links.

## Set in progress

Assign, then transition. Transition ids differ per workflow, so list them first:

```bash
curl -s -u ... "$JIRA_BASE_URL/rest/api/3/myself"                                  # your accountId
curl -s -u ... -X PUT -H 'Content-Type: application/json' \
  "$JIRA_BASE_URL/rest/api/3/issue/ABC-123/assignee" -d '{"accountId":"<id>"}'

curl -s -u ... "$JIRA_BASE_URL/rest/api/3/issue/ABC-123/transitions"               # find the id for "In Progress"
curl -s -u ... -X POST -H 'Content-Type: application/json' \
  "$JIRA_BASE_URL/rest/api/3/issue/ABC-123/transitions" -d '{"transition":{"id":"<id>"}}'
```

## Post comment

```bash
curl -s -u ... -X POST -H 'Content-Type: application/json' \
  "$JIRA_BASE_URL/rest/api/2/issue/ABC-123/comment" -d '{"body":"<text>"}'
```

Mention with `[~accountid:<accountId>]` in v2 text. The reporter's account id is in the task's `reporter` field.

## Flag needs input

Add the label `needs-input` (remove it the same way with `"remove"`):

```bash
curl -s -u ... -X PUT -H 'Content-Type: application/json' \
  "$JIRA_BASE_URL/rest/api/3/issue/ABC-123" -d '{"update":{"labels":[{"add":"needs-input"}]}}'
```

If the workflow has a dedicated status for this ("Blocked", "Waiting for input"), transition to it instead.

## Link PR to task

Jira links development work by issue key. Put the key in all three places: the branch name (`ABC-123-short-slug`), the PR title (`ABC-123: <title>`) and the PR description. With the GitHub or Azure DevOps integration installed, the PR then appears on the issue. Without it, also post the PR URL as a comment on the issue.

## Set in review

Transition to the review status ("In Review", "Code Review") as under "Set in progress", when the workflow has one. Skip it when an automation rule already moves the issue on PR creation.

## Mark blocked or release

Add the `blocked` label or transition to the blocked status. To give the task back, transition to the ready status and unassign (`{"accountId": null}`).

## Create follow-up task

```bash
curl -s -u ... -X POST -H 'Content-Type: application/json' "$JIRA_BASE_URL/rest/api/2/issue" \
  -d '{"fields":{"project":{"key":"ABC"},"summary":"<title>","description":"<text>","issuetype":{"name":"Task"}}}'
```

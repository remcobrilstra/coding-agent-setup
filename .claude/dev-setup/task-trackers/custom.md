# Task tracker adapter: custom

Template for a tracker that has no adapter yet (Linear, Notion, a markdown backlog in the repo, an internal tool). Fill in each operation with the command, MCP tool, or manual step that performs it. Keep the headings: the skills refer to operations by these names.

Until an operation is filled in, a skill that needs it must stop and ask the user how to perform it. It must not improvise against an unknown system.

## Access

<!-- CLI, MCP server, or API used, and how authentication works. -->

## Task reference format

<!-- How a task is referred to in branch names, commits and PR descriptions, e.g. TASK-123. -->

## List ready tasks

<!-- How to list tasks that are ready to start and unclaimed, and what determines priority. -->

## Read task

<!-- How to get the description, acceptance criteria, comments and dependencies. -->

## Set in progress

<!-- How to claim the task and mark it as being worked on. -->

## Post comment

<!-- How to post a comment or question, and how to mention a person so they are notified. -->

## Flag needs input

<!-- How to mark a task as waiting on a human answer, and how to clear that. -->

## Link PR to task

<!-- What makes the PR show up on the task, and whether merging closes the task. -->

## Set in review

<!-- How to mark the task as in review once the PR exists, or "not applicable". -->

## Mark blocked or release

<!-- How to mark the task blocked, and how to give it back to the backlog. -->

## Create follow-up task

<!-- How to create a new task for work discovered along the way. -->

---

Example for a markdown backlog kept in the repo (`BACKLOG.md`, one `## TASK-<n>: <title>` section per task with a `Status:` line):

- List ready tasks: sections with `Status: ready`, in file order.
- Set in progress: change the line to `Status: in progress (<name>)` and commit it on the task branch.
- Post comment: append to a `### Questions` list in the task's section, then tell the user directly, since nobody is notified by a file change.
- Link PR to task: add `PR: <url>` to the section and mention `TASK-<n>` in the PR title.

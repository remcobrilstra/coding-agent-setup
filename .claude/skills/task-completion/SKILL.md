---
name: task-completion
description: Pick up a task from the backlog, set it to in progress, implement it, post questions on the task when human input is needed, and finish by creating a pull request linked to the task. Works with GitHub Issues, Azure Boards, Jira, or a custom tracker. Use when asked to pick up, work on, or complete a task or the next item in the backlog.
---

# Task completion

Take one task from the backlog to a pull request that is linked to it.

## Tracker

Read `../dev-setup/SKILL.md` (the `dev-setup` skill, installed next to this one; paths are relative to this skill's directory) to determine the task tracker, then read its adapter in `../dev-setup/task-trackers/`. Operation names in *italics* below are headings in that adapter, which holds the actual commands and the tracker's own status names. If the tracker cannot be determined, or the adapter leaves a needed operation blank, stop and ask. Do not improvise against an unknown system.

The flow uses four statuses, which each adapter maps to what the tracker really has:

| Status | Meaning |
|--------|---------|
| Ready | can be started, nobody has claimed it |
| In progress | claimed by you, being worked on |
| Needs input | waiting on a human answer to a posted question |
| In review | a linked PR is open |

## 1. Pick the task

- If the user named a task, take that one.
- Otherwise use *List ready tasks* and take the first by the adapter's priority order.
- Skip tasks that depend on unfinished work, and tasks someone else has claimed or has an open PR for.
- If you previously asked a question on a task and it has since been answered, resuming that task takes precedence over starting a new one.

Use *Read task* to get the full task including all comments and linked tasks. If nothing is ready, say so and stop.

## 2. Claim it

Use *Set in progress* before writing any code, so nobody else starts the same task.

Create a branch from the up-to-date default branch. Name it after the task using the adapter's *Task reference format* plus a short slug (or the repo's convention). Some trackers link work through the branch name, so do not leave the reference out.

## 3. Check it is workable

Restate for yourself what done looks like: the acceptance criteria, or what the description implies. Explore the relevant code before deciding on an approach.

Ask a question only when the answer changes what gets built and cannot be found in the task, the code, or the docs: unclear or contradictory requirements, a product decision, missing access or credentials, or a choice with significant consequences that is hard to undo. For everything else, make a reasonable choice and record it in the PR description.

When a question is needed:

1. *Post comment* on the task. Make it specific and answerable: give the context, the options you see, and your recommendation. Mention the task's author or the relevant person in the form the adapter says actually notifies them.
2. *Flag needs input*.
3. Continue with the parts of the task that do not depend on the answer. If nothing can proceed, commit and push the work so far to the branch, report the open question to the user, and stop. Do not guess to keep moving.

When resuming after an answer, clear the needs-input flag and follow the answer.

## 4. Implement

- Follow the conventions in `CLAUDE.md` and the surrounding code.
- Keep the change scoped to the task. Record unrelated problems you come across with *Create follow-up task* or in the PR notes; do not fix them here.
- Add or update tests for the behaviour that changed.
- Commit in logical steps with clear messages that include the task reference.

## 5. Create the PR

Use the `pr` skill. It runs `verify` and `pr-review` before creating the PR; do not bypass it. It also links the PR to the task (*Link PR to task*) and applies *Set in review*. In the description:

- Map the change to the task's acceptance criteria.
- List the assumptions and decisions made without asking.

Confirm afterwards that the link is visible from the task. If the tracker has no automatic link, *Post comment* on the task with the PR URL. Do not close the task: merging the PR, or the team's process, does that.

## 6. Report

Give the task, the PR URL, the verify verdict, and anything that still needs a human: open questions, assumptions worth checking, follow-up tasks created.

If the task cannot be completed (blocked, no longer relevant, much larger than described), say so on the task with the reason, apply *Mark blocked or release*, and report it to the user instead of opening a partial PR.

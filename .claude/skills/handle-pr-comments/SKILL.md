---
name: handle-pr-comments
description: Work through all open review comments on a pull request - fix what can be fixed, reply, resolve threads, ask the comment author to re-review functional changes, and act on their follow-up answers. Works on GitHub and Azure DevOps. Use when asked to handle, address, or respond to PR comments or review feedback.
---

# Handle PR comments

Work through every open comment on a PR until each one is either resolved or waiting on a named person.

## Platform

Read `../dev-setup/SKILL.md` (the `dev-setup` skill, installed next to this one; paths are relative to this skill's directory) to determine the git platform, then read its adapter in `../dev-setup/git-platforms/`. Operation names in *italics* below are headings in that adapter, which holds the actual commands. If the platform cannot be determined, stop and ask.

Target: the PR number or URL given, otherwise the PR of the current branch (*Find PR for branch*). Use *Check out PR* and pull before starting.

## 1. Fetch open comments

Use *List comment threads* and keep the open ones, as the adapter defines "open". Include top-level PR comments: they can contain requests too, even on platforms where they cannot be resolved. Skip system-generated entries.

Find your own identity with *Current user*. In each thread, the **comment author** is whoever opened it, and the last comment tells you whose turn it is.

## 2. Decide per thread

Read the whole thread and the code it points at, then pick one case.

**A. The last comment is yours and nobody has answered.** It is waiting on someone else. Leave it alone and list it as pending.

**B. The comment author answered an earlier question or re-review request of yours.** Do what they say. If they approve the change, resolve the thread. If they ask for something different, treat it as a new request under C to F. If their answer is unclear, ask one specific follow-up question.

**C. A change with no functional effect** (naming, comments, formatting, typos, docs, a refactor that preserves behaviour, an added test). Make the change, reply with what was done and the commit SHA, and resolve the thread.

**D. A change with functional effect** (behaviour, logic, API, data, configuration, error handling, dependencies). Make the change, then reply describing what changed in behaviour, mention the comment author and ask them to review it, and leave the thread **unresolved**. They resolve it, or their answer is handled as case B on the next run.

**E. A question, or a comment that needs no code change.** Answer it from the code. Resolve the thread only when the answer plainly settles it; otherwise leave it open for the author to respond.

**F. Cannot be handled without input**: the request is ambiguous, conflicts with another comment or with the task's requirements, is out of scope for this PR, or you disagree with it on technical grounds. Do not guess and do not make the change. Reply with the specific question or the reasoning, mention the comment author, and leave the thread unresolved.

When unsure whether a change is functional, treat it as functional (case D).

Threads on outdated code still need an answer: check whether the concern still applies to the current code.

## 3. Apply the changes

- Group related fixes into sensible commits, with messages that say what was addressed. Do not amend or force-push: reviewers need to see what changed since their review.
- After all changes are made, run the `verify` skill. Fix anything it catches before pushing.
- Push, then post the replies, so the commit SHAs in the replies exist on the remote.

Use *Reply to thread*, *Resolve thread* and *Post top-level comment* (quote the part being answered when replying at top level).

Mentions must follow *Mention a user* exactly. On some platforms a plain `@name` notifies nobody, and a mention that does not notify defeats the purpose of cases D and F. Where the platform has a "waiting on author" thread status, set it for those cases.

Keep replies short and factual: what was changed and where, or the answer to the question. Only mention a person when their action is needed.

## 4. Report

Summarise per thread: resolved (with commit), awaiting review from whom, question asked of whom, or still pending from before. Include the verify verdict. Say explicitly if any open comment was left untouched and why.

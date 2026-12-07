# Git platform adapter: Azure DevOps

Tool: the `az` CLI with the `azure-devops` extension (`az extension add --name azure-devops`). Authentication is `az login` or the `AZURE_DEVOPS_EXT_PAT` environment variable.

Set the defaults once per session so the commands below need no `--org`/`--project`:

```bash
az devops configure --defaults organization=https://dev.azure.com/<org> project=<project>
```

Take `<org>`, `<project>` and `<repo>` from the remote URL (`https://dev.azure.com/<org>/<project>/_git/<repo>`). Run `az repos pr <command> --help` when a flag below is rejected: the extension changes between versions.

Threads have no dedicated CLI command, so they go through the REST API with `az devops invoke`. All thread calls share these arguments, referred to below as `<thread-args>`:

```
--area git --route-parameters project=<project> repositoryId=<repo> pullRequestId=<n> --api-version 7.1
```

## Current user

```bash
az devops user show --user me --query user.principalName -o tsv    # or: az account show --query user.name -o tsv
```

## Default branch

```bash
az repos show --repository <repo> --query defaultBranch -o tsv      # returns refs/heads/<name>
```

## Find PR for branch

```bash
az repos pr list --repository <repo> --source-branch <branch> --status active -o json    # empty list when there is none
```

## View PR

```bash
az repos pr show --id <n> -o json
```

Useful fields: `title`, `description`, `createdBy`, `sourceRefName`, `targetRefName`, `lastMergeSourceCommit.commitId`, `isDraft`.

## Get PR diff

There is no diff command. Use git with the PR's branches:

```bash
git fetch origin <target> <source>
git diff origin/<target>...origin/<source>
```

## Check out PR

```bash
az repos pr checkout --id <n>
```

## List comment threads

```bash
az devops invoke <thread-args> --resource pullRequestThreads --http-method GET -o json
```

Each thread has `id`, `status`, `threadContext.filePath` with line positions, and `comments[]` (`id`, `author`, `content`, `commentType`).

- Open threads: `status` is `active` or `pending`. Everything else (`fixed`, `wontFix`, `closed`, `byDesign`) counts as resolved.
- Ignore threads whose comments all have `commentType: "system"` (vote changes, pushes, policy updates) and threads with `isDeleted: true`.
- Threads without `threadContext` are top-level PR comments. Unlike on GitHub, they do have a status and can be resolved.

## Post review

There is no batched review. Post one thread per finding, then one top-level thread with the summary:

```bash
az devops invoke <thread-args> --resource pullRequestThreads --http-method POST --in-file thread.json
```

```json
{
  "comments": [{ "parentCommentId": 0, "content": "...", "commentType": 1 }],
  "status": 1,
  "threadContext": {
    "filePath": "/src/x.ts",
    "rightFileStart": { "line": 42, "offset": 1 },
    "rightFileEnd": { "line": 42, "offset": 1 }
  }
}
```

`filePath` starts with `/`. Leave out `threadContext` for the summary thread, and create the summary with `"status": 4` (closed) so it does not block completion under a "comments must be resolved" policy. Suggested fixes use a ` ```suggestion ` block.

Do not vote (`az repos pr set-vote`) unless the user explicitly asked for an approval or rejection.

## Reply to thread

```bash
az devops invoke <thread-args> threadId=<thread id> --resource pullRequestThreadComments --http-method POST --in-file reply.json
```

```json
{ "content": "...", "parentCommentId": 1, "commentType": 1 }
```

`threadId=<thread id>` is an extra entry in `--route-parameters`.

## Resolve thread

```bash
az devops invoke <thread-args> threadId=<thread id> --resource pullRequestThreads --http-method PATCH --in-file status.json
```

```json
{ "status": 2 }
```

Status values: 1 active, 2 fixed, 3 wontFix, 4 closed, 5 byDesign, 6 pending. Use 2 for a fix that was made and 4 for an answered question. Use 6 (pending) for a thread that waits on the comment author.

## Post top-level comment

Same as posting a thread under "Post review", without `threadContext`.

## Mention a user

A mention only notifies when it uses the identity id: `@<GUID>` in the comment content, where the GUID is the `id` of the user (available as `author.id` on their comments and `createdBy.id` on the PR). Writing `@Display Name` renders as plain text and notifies nobody.

## PR template location

First match: `.azuredevops/pull_request_template.md`, `.vsts/pull_request_template.md`, `docs/pull_request_template.md`, `pull_request_template.md` at the root. Branch-specific templates live in a `pull_request_template/branches/` folder under the same locations.

## Recent merged PRs

```bash
az repos pr list --repository <repo> --status completed --top 10 --query "[].{id:pullRequestId,title:title}"
```

## Create PR

```bash
git push -u origin HEAD
az repos pr create --repository <repo> --source-branch <branch> --target-branch <base> \
  --title "<title>" --description "$(cat <file>)" --work-items <id>      # add --draft true for a draft
```

`--work-items` links Azure Boards work items; omit it when the task lives in another tracker. The description is limited to 4000 characters.

## Update PR

```bash
az repos pr update --id <n> --title "<title>" --description "$(cat <file>)"
```

## CI definition

`azure-pipelines.yml` at the root, plus any YAML it references (`.azure-pipelines/`, `pipelines/`, `templates/`). Branch policies can also require builds that are configured in the web UI only.

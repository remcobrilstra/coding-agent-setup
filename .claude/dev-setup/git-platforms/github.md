# Git platform adapter: GitHub

Tool: the `gh` CLI. `{owner}` and `{repo}` in `gh api` paths are filled in automatically from the current repo.

## Current user

```bash
gh api user -q .login
```

## Default branch

```bash
gh repo view --json defaultBranchRef -q .defaultBranchRef.name
```

## Find PR for branch

```bash
gh pr view --json number,url,state        # PR of the current branch; non-zero exit when there is none
```

## View PR

```bash
gh pr view <n> --json number,title,body,author,baseRefName,headRefName,headRefOid,files,isDraft,url
```

## Get PR diff

```bash
gh pr diff <n>
```

## Check out PR

```bash
gh pr checkout <n>
```

## List comment threads

The resolved state is only available through GraphQL:

```bash
gh api graphql -f owner=<owner> -f repo=<repo> -F pr=<n> -f query='
query($owner:String!,$repo:String!,$pr:Int!){
  repository(owner:$owner,name:$repo){
    pullRequest(number:$pr){
      author{login}
      reviewThreads(first:100){nodes{
        id isResolved isOutdated path line
        comments(first:50){nodes{databaseId author{login} body createdAt}}
      }}
    }
  }
}'
```

Open threads are those with `isResolved: false`. Top-level conversation comments and review bodies are separate and have no resolved state:

```bash
gh pr view <n> --json comments,reviews
```

## Post review

One review carrying all inline comments, so the author gets a single notification:

```bash
gh api repos/{owner}/{repo}/pulls/<n>/reviews --method POST --input review.json
```

```json
{
  "commit_id": "<headRefOid>",
  "event": "COMMENT",
  "body": "<summary>",
  "comments": [
    { "path": "src/x.ts", "line": 42, "side": "RIGHT", "body": "..." }
  ]
}
```

An inline comment must anchor to a line that is part of the diff; otherwise the whole request is rejected. Suggested fixes can use a ` ```suggestion ` block. `event` is `COMMENT` unless the user explicitly asked for `APPROVE` or `REQUEST_CHANGES`.

## Reply to thread

```bash
gh api repos/{owner}/{repo}/pulls/<n>/comments/<databaseId of the thread's first comment>/replies -f body='...'
```

## Resolve thread

```bash
gh api graphql -f id=<thread id> -f query='
mutation($id:ID!){resolveReviewThread(input:{threadId:$id}){thread{isResolved}}}'
```

## Post top-level comment

```bash
gh pr comment <n> --body-file <file>
```

## Mention a user

`@<login>` in any comment body notifies that user.

## PR template location

First match: `.github/pull_request_template.md`, `.github/PULL_REQUEST_TEMPLATE/*.md`, `pull_request_template.md` at the root, `docs/pull_request_template.md`.

## Recent merged PRs

```bash
gh pr list --state merged --limit 10 --json number,title
```

## Create PR

```bash
git push -u origin HEAD
gh pr create --base <base> --title "<title>" --body-file <file>     # add --draft for a draft
```

## Update PR

```bash
gh pr edit <n> --title "<title>" --body-file <file>
```

## CI definition

`.github/workflows/*.yml`

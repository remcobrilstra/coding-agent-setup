---
name: verify
description: Run the repo's full validation flow (install, lint, typecheck, build, unit tests, e2e) and report a pass/fail result per step. Use when asked to verify, validate, or "check everything passes", and before creating a pull request.
---

# Verify

Run every validation step the repo defines and report honestly what passed, failed, or could not run. The result is a gate for other skills (`pr`, `task-completion`), so a step that did not run is never reported as passing.

## 1. Find the commands

Use the first source that defines them, in this order:

1. A "Verify" or "Validation" section in `CLAUDE.md` or `AGENTS.md`. If it exists, it is authoritative: run exactly those commands.
2. The CI definition: `.github/workflows/*.yml` on GitHub, `azure-pipelines.yml` and the templates it references on Azure DevOps (see *CI definition* in the adapter under `.claude/dev-setup/git-platforms/`). What CI runs is what must pass.
3. Project manifests: `package.json` scripts, `Makefile`/`justfile` targets, `pyproject.toml`, `Cargo.toml`, `go.mod`, `*.sln`, and so on.

In a monorepo, cover every package the current changes touch, plus the root-level checks.

## 2. Run the steps in order

Run the steps that exist, cheapest first, so failures surface early:

1. Install dependencies (only if missing or the lockfile changed)
2. Format check and lint
3. Typecheck
4. Build
5. Unit and integration tests
6. End-to-end tests

Keep going after a failure when later steps can still run meaningfully (a lint failure does not block tests; a build failure usually blocks e2e). Run the real commands in full: no narrowed test filters, no skipped suites.

If a step needs something unavailable (a running service, credentials, a browser), try to start it the way the repo documents. If that is not possible, mark the step as **not run** with the reason.

## 3. Handle failures

- Failure caused by the current changes: fix it, then rerun the failed step and everything after it.
- Failure that exists on the base branch too: do not fix it here. Confirm it by checking the base branch, then report it as pre-existing.
- Never make a check pass by weakening it: no deleted or skipped tests, loosened assertions, lint-disable comments, or `--no-verify`.
- Rerun a flaky test at most twice, and report it as flaky if it passed on retry.

## 4. Report

End with a table of every step, followed by an overall verdict:

| Step | Command | Result |
|------|---------|--------|
| Lint | `npm run lint` | pass |
| E2E | `npm run test:e2e` | not run: no browser available |

- **Verified**: every step that exists ran and passed.
- **Failed**: at least one step failed. Include the relevant error output.
- **Incomplete**: nothing failed, but at least one step did not run. Name what is missing.

Also list any fixes made along the way, and any step type the repo has no command for (for example "no e2e suite exists").

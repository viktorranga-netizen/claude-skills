---
name: backlinks-gh-status
description: Read-only GitHub status checks for BACKLINK-MANAGER — (1) the CI check runs (branch-policy, frontend-quality, backend-quality) for the commit currently checked out, to confirm every row passed before merging a PR, and (2) the last staging-deploy workflow runs, to confirm a merged PR's staging Cloud Build + deploy succeeded. Use this instead of hand-rolling curl/gh calls whenever the user asks whether a PR's checks are green, whether it is safe to merge, or whether the staging deploy after a merge worked. Never merges, never writes. Script here is a symlink to the canonical copy in /opt/scripts/backlinks-mgr — edit that, not this.
---

# Backlinks GitHub status

## Why this exists

CLAUDE.md requires two things around every merge: never merge with failing GitHub
checks (check them yourself, every row must say `pass`), and after the merge verify
the staging Cloud Build succeeded. Both answers are one GitHub REST call each, so this
wraps them in two functions instead of re-deriving the URLs and JSON parsing every time.
No `gcloud` login is needed for either.

## Workflow

Source the script — it only defines functions:

```bash
source scripts/backlinks-gh-status
```

1. **Before merging: are this branch's checks green?**
   `github_pr_action_status`
   - Prints one row per check run for `git rev-parse HEAD`: `name  status  conclusion`.
   - Run it **from the checkout of the branch that is making the PR**, after the
     commit has been pushed. Merge only when every row reads `completed  success`.
   - `in_progress` / `queued` with conclusion `-` means not finished: wait, do not merge.
   ```
   branch-policy        completed  success
   frontend-quality     completed  success
   backend-quality      completed  success
   ```

2. **After merging: did staging deploy?**
   `github_staging_post_pr_deployment_check`
   - Prints the last 3 runs of `staging-deploy.yml`: title, status, conclusion. That
     workflow runs on every push to `staging`, so the merged PR shows up as
     `Merge pull request #N from ...`. Find your PR's row and read its conclusion.
   ```
   Merge pull request #1768 from ParadiseMediaOrg/fix-sites-s   completed  success
   ```

## What "success" means

- The staging workflow runs `gcloud builds submit --config=cloudbuild.staging.yaml`,
  which waits for the build and fails the step if the build fails. That build creates the
  API and frontend images and deploys both services with `gcloud run deploy`, so a green
  row means the build and the deploy step finished.
- It is **not** a behavioural check. Last read of `cloudbuild.staging.yaml`, no smoke test
  was confirmed. After a UI change, a quick browser check on staging is still the real test.
- `staging-deploy.yml` is staging only. `production-deploy.yml` is a separate workflow and
  is not covered here (agents do not lead staging -> main work, see CLAUDE.md).

## Gotchas

- **Empty output means something is wrong, not "no problem".** The functions print
  `Error: GITHUB_API_TOKEN is not set`, `GitHub error: <message>` (expired or too-narrow
  token, 404 on a private repo) or `No check runs for this commit (is it pushed?)`
  instead of nothing. If you still see nothing, check you are on the right branch and that
  the token can read repo + Actions.
- **Unpushed commits have no checks.** `github_pr_action_status` looks up `HEAD` on GitHub;
  a local-only commit returns the "is it pushed?" message. A newer push re-runs CI, so
  re-run the function after pushing again.
- **A merged branch.** If the branch was already merged and then you pushed more commits,
  those commits need their own PR (this happened with #1767 -> #1768); the checks shown
  belong to the pushed HEAD, not to the old PR.
- **The token.** `GITHUB_API_TOKEN` comes from `~/.bashrc_vars` (sourced automatically when
  `_BASHRC_SOURCED` is not set) and is sent only to `api.github.com`. Never print it.
- **Dependencies.** `curl` and `perl` (core `JSON::PP`); no `jq` or `gh` needed.
- Titles in the deploy output are cut to 58 characters and non-ASCII characters are dropped.

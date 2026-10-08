---
name: backlinks-mgr-branch
description: Create a correctly-named BACKLINK-MANAGER branch off latest staging (fix/chore/feat/bug/test prefix, optional ClickUp ID, auto-slugified), or switch back to an existing branch and merge in latest staging. Use this whenever starting new work in a BACKLINK-MANAGER test env, instead of running git checkout/branch by hand. Only runs inside a disposable /opt/test/* checkout — refuses to touch any other working directory. Script here is a symlink to the canonical copy in /opt/scripts/backlinks-mgr — edit that, not this.
---

# Backlinks branch management

## Why this exists

Enforces this repo's branch-naming convention
(`<fix|chore|feat|bug|test>-<clickup-id?>-<description>`, all kebab-case) and
the "always branch off latest staging" rule from this project's
`CLAUDE.md`, instead of relying on typing it correctly by hand every time.
Refuses to run anywhere outside a disposable `/opt/test/*` checkout.

## Workflow

Source the script — it only defines functions, doesn't execute them directly:

```bash
source scripts/backlinks-mgr-branch
```

1. **Create a new branch.**
   `bl_create_new_branch <prefix> <description> [clickup_id]`
   - `prefix` must be one of `fix`, `chore`, `feat`, `bug`, `test`.
   - `description` and `clickup_id` are both slugified automatically
     (lowercased, non-alphanumeric runs collapsed to a single `-`), so
     `"Weird Bug In CSV Import"` becomes `weird-bug-in-csv-import` — pass the
     human-readable version, don't pre-format it yourself.
   - The assembled name is validated against
     `^(fix|chore|feat|bug|test)(-[a-z0-9]+)?-[a-z0-9-]+$` before anything
     touches git or GitHub; a bad prefix/description exits with status 1 and
     nothing happens.
   - On success: checks out and pulls latest `staging` in the current repo,
     fetches staging's HEAD SHA from the GitHub API and verifies it's a real
     40-char SHA (exits 1 if not — covers API/auth failures before anything
     is created), creates the new branch ref on GitHub via that SHA (requires
     `GITHUB_API_TOKEN` in `~/.bashrc_vars`), then `git fetch`es and checks
     out the new branch locally with `--track` so it's born with its
     upstream already set — no local branch is left dangling without a
     matching, tracked remote.
   ```bash
   bl_create_new_branch fix "weird bug in csv import" 86akk8r7b
   # -> fix-86akk8r7b-weird-bug-in-csv-import
   bl_create_new_branch chore "remove dead workers"
   # -> chore-remove-dead-workers
   ```

2. **Switch back to an existing branch.**
   `bl_switch_to_old_branch <branch_name>` checks out and pulls latest
   `staging`, then checks out `<branch_name>` and merges `staging` into it —
   use this to pick a branch back up with staging's latest changes merged in.
   Both the checkout and the merge are checked: an unknown branch name or a
   merge conflict fails loudly with a clear message on stderr instead of
   continuing silently. A conflict leaves the repo mid-merge on
   `<branch_name>` for you to resolve by hand (or `git merge --abort`).
   ```bash
   bl_switch_to_old_branch fix-86akk8r7b-weird-bug-in-csv-import
   ```

## Guardrails

- Both functions call `bl_is_workspace_disposable`, which exits 1 unless the
  current working directory path contains `/opt/test` — this will never run
  against the real (read-only) clone at `$HOME/Documents/git/BACKLINK-MANAGER`
  or any other checkout.
- Both functions call `bl_pwd_is_git_repo` first and exit 1 if the cwd isn't a
  git repo at all.
- `bl_create_new_branch` validates the branch name *before* running any git or
  GitHub calls — nothing is created or checked out on a naming failure — and
  validates the staging SHA it got back from GitHub before using it, so a
  bad API response can't silently produce a broken/empty branch ref.
- `bl_switch_to_old_branch` checks the exit status of both the branch checkout
  and the `staging` merge, failing loudly on either instead of leaving you
  on the wrong branch or silently mid-conflict.

## Requirements

- `GITHUB_API_TOKEN` set in `~/.bashrc_vars` (sourced automatically if
  `_BASHRC_SOURCED` isn't already set) — a GitHub PAT with repo access to
  `ParadiseMediaOrg/BACKLINK-MANAGER`, used only for the `git/refs` create
  call in `bl_create_new_branch`.
- Must be run from inside an existing `/opt/test/*/BACKLINK-MANAGER` checkout
  (see the `backlinks-test-env` skill to create one).

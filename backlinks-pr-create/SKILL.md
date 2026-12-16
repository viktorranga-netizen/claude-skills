---
name: backlinks-pr-create
description: Open a BACKLINK-MANAGER PR into staging from the pushed, checked-out branch. Holds the bugfix/other PR templates and checks the description, branch and title before posting. Use when the user asks to open or create a PR; it publishes, so only on request. Script is a symlink into /opt/scripts/backlinks-mgr; edit that.
---

# Backlinks PR creator

## Why this exists

PR descriptions were being written from memory and posted ad hoc, which is how headings drifted
(`Potential Impacts & Risks` vs `Potential Impacts / Risks`) and how the local checks and the
contract line got skipped. This puts the mechanical part in a script and leaves the thinking to you.
The body is sent with a Perl `encode_json` pipeline into `curl`, so quotes, backticks, `$VARS`,
emoji and newlines in the Markdown survive unchanged (round-trip tested).

## Templates (owned by this skill)

`templates/bugfix.md` and `templates/other.md` in this skill's directory are the source of truth for
the PR body. The script takes the mandatory headings from their `## ` lines, not from any doc.

- `bugfix`: Root Cause Analysis, Proposed Fix, Reasoning behind changes, Potential Impacts / Risks,
  Testing Strategy. Use it for `fix-` branches.
- `other`: Summary of Changes, Testing Strategy. For features and chores; whether the short form is
  acceptable is the maintainer's call.

To change a heading, edit the template here; the check follows it. The repo docs
(`docs/HANDOVER_RULES.md` section 6.2, `dev-work/Github.md`, `CLAUDE.md`) no longer carry the
templates, they point at this skill (PR #1769), so this directory is the only copy. A contributor
without the skill has to ask the maintainer for one.

## Before running it (the part the script cannot check)

Read `dev-work/Github.md` first. Then, on the branch that makes the PR, with everything committed
and pushed:

1. **Local checks for the surface you changed** (Github.md, "Local GitHub Checks Before Push"):
   frontend: `npm ci && npm run lint && NEXT_TELEMETRY_DISABLED=1 npm run build` in `frontend/`;
   backend: `make backend-check`; migrations: `bash .github/scripts/check_migration_numbering.sh`.
   Targeted checks (a single `tsc`/`eslint` run) do not count.
2. **`/security-review`** on the diff. Skip only if the user says so and states why.
3. **Contract impact** against `models/api/`: `Added` / `Changed` / `Removed` / `None`. The templates
   have a prompt for it. FE changes that call an endpoint: `bash .github/scripts/check_frontend_routes.sh`.
4. **Write the body** from the template:
   `bl_pr_new_body bugfix <description_file>` copies it, **replacing whatever is in that file**, so
   point it at a fresh path (a new file in the scratchpad, not the repo) and never re-run it on a
   description you have started filling in. Replace every `<fill in: ...>` line. Link the ClickUp
   task if there is one.
   Say what was not tested. When Claude writes the body, end it with the attribution line from the
   session's system reminder.

## Workflow

```bash
source scripts/backlinks-pr-create

bl_pr_new_body bugfix /path/to/body.md                    # or: other
# ...fill it in...
bl_create_pr bugfix "fix: <short title>" /path/to/body.md            # head = current branch
bl_create_pr other  "feat: <short title>" /path/to/body.md <branch>  # or name the head explicitly
```

Argument order: `<bugfix|other> <title> <description_file> [head_branch]`. It prints the PR URL on
success, or `GitHub error: <message>` plus the per-field errors on failure. There is no dry run:
a call that passes every check opens a real PR. Opening one and not merging it is harmless, and a
PR can be closed afterwards, but only run it when the user asked for the PR.

## What the script checks

Each of these stops it with an error and posts nothing:

- inside a git repo, and the working directory starts with `/opt/test`;
- `GITHUB_API_TOKEN` set (from `~/.bashrc_vars`);
- head is not `main` or `staging`; base is hard-coded to `staging`;
- the description file is non-empty, has every heading of the chosen template as a whole line, and
  has no `<fill in` placeholder left (GitHub would render it as an invisible tag). This is checked
  first, before the branch is looked at;
- `origin/<head>` exists and, for the checked-out branch, `HEAD` equals it (nothing unpushed);
- `.github/scripts/check_branch_policy.sh` passes (the same check CI runs);
- a title that starts with neither a type (`feat|fix|refactor|chore|docs|test`) nor a ClickUp task
  id (lowercase letters and digits with at least one digit, e.g. `17u59njay7j`) followed by `: `
  only warns. Both `fix: <title>` and `17u59njay7j: <title>` pass.

If a PR is already open for the head branch it prints the URL and exits 0 without creating another.

## Gotchas

- **Never into `main`.** The script has no way to target it. The staging to main promotion is the
  maintainer's, never an agent's (CLAUDE.md, Github.md).
- **Commits pushed after a merge need their own PR.** A branch that was merged and then got more
  commits can be opened again against `staging`; the merged part is already an ancestor, so the
  new PR shows only the new commits (this is how #1767 then #1768 happened).
- **A created PR is not a green PR.** After opening it, use the `backlinks-gh-status` skill and
  read every check row before anyone merges.
- **Tested:** every refusal path (unfilled placeholders, wrong heading, bad kind, missing template
  dir, head = staging, branch not on origin, short `other` body) and the body JSON encoding.
  A review also found and fixed lowercase/uppercase variable mix-ups (a missing `HEAD` on the
  default current-branch path, the unpushed-commits comparison, the title check, the owner name in
  the duplicate-PR lookup). **First live run:** PR #1769 (`other` kind, head = current branch, a
  `docs:` title) was created correctly. **Still not tested:** the "already open" branch and a
  failed POST; if a POST fails, the `GitHub error:` text is the first thing to read.
- **The token** is sent only to `api.github.com`. Never print it.
- Needs `curl`, `perl` (core `JSON::PP`) and `git`; no `gh` or `jq`.

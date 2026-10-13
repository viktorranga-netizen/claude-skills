---
name: daily-report
description: Generate the "what I did yesterday" recap into /opt/for_claude/daily.txt from BACKLINK-MANAGER git history, instead of guessing what "yesterday" means from memory. Use this whenever the user asks for their daily recap, standup update, or wants to update daily.txt.
---

# Daily recap

## Why this exists

"What did I do yesterday?" is ambiguous from memory alone — local uncommitted work, which repo, which branch, and what counts as "yesterday" (calendar day vs. last working session) all need a concrete anchor. `scripts/yesterday-changes-git.sh` pins that down deterministically: it always checks the BACKLINK-MANAGER repo on `staging`, pulled fresh, scoped to commits authored by the current git user between yesterday midnight and today midnight.

## Workflow

1. **Get yesterday's commits.** Source the script — don't execute it directly, since `daily_check_yesterday_changes_in_git` only exists in the current shell after sourcing:
   ```bash
   source scripts/yesterday-changes-git.sh
   daily_check_yesterday_changes_in_git
   ```
   This finds the BACKLINK-MANAGER checkout under `/opt/test`, checks out and pulls `staging`, then prints `git log -p` for commits authored by `$(git config user.name)` between yesterday midnight and today midnight.

2. **Summarize into the recap format.** Parse the commit log output into a TL;DR and write (overwrite) `/opt/for_claude/daily.txt` using this exact structure, matching the existing file's style:
   ```
   <MON> <DAY> RECAP:

   * :white_check_mark: Done

   <one paragraph per distinct piece of work — what changed and why it mattered, not a commit-message list>

   * :construction: Blockers

   <blockers, or "None">

   * :question: Needs a decision

   <open decisions, or "None">

   * :hammer: Doing today

   <carry-forward or next steps — infer from the most recent/incomplete work if nothing else is known>
   ```
   Write for a human reading a standup update, not a changelog: explain the *impact* of a change (performance, risk, scope reduction) the way the existing entries do, not just "did X to Y".

3. **Confirm before overwriting.** `daily.txt` has no history/versioning — show the user the drafted recap before writing it, or write it and tell them what changed, so a bad parse doesn't silently clobber the file.

## Requirements

- A `BACKLINK-MANAGER` git checkout must exist somewhere under `/opt/test` — the script searches for it and exits with an error if none is found.
- Must be run as a user with a configured `git config user.name` matching the commit author name used in the repo, and with pull access to `staging`.

## Gotchas

- **The script has a hard-coded handoff point, not an automatic one.** It only prints the raw `git log -p`; turning that into the Done/Blockers/Needs a decision/Doing today recap is the AI's job every time, not something the script does.
- **"Yesterday" means last working day, not strictly calendar-day.** On a Monday run, the script shifts its window back to cover Friday instead of Sunday (weekends are skipped). Every other day it's a plain previous-calendar-day window. Don't silently extend the range further (e.g. after a holiday) without telling the user — the script only special-cases Monday.
- **The script switches branches.** `daily_check_yesterday_changes_in_git` runs `git checkout staging` in whatever BACKLINK-MANAGER checkout it finds — if that checkout has uncommitted work on another branch, this will fail or (if there's nothing uncommitted) silently change what branch is checked out. Check `git status` first if unsure which checkout is being used.

---
name: weekly-clickup-review
description: Determine which ClickUp tickets in the Isla (Backlinks Manager) list are safe to close after a staging->main merge, by cross-referencing review-status ticket IDs against the merged commit log instead of reading every ticket's comment history by hand. Use this whenever the user asks which ClickUp review tickets can close, wants a post-merge ClickUp review, or mentions "Isla review tickets", "Backlinks Manager tickets in review", or checking ClickUp against a staging->main promotion.
---

# Weekly ClickUp review

## Why this exists

Answering "which review tickets can close after this merge?" by reading every review ticket's full comment history by hand is slow and token-heavy (one early run: 168,821 tokens, 57 tool calls, ~3.5 minutes). The two scripts here turn it into 2 tool calls: one shell command that pulls review tickets plus the merged commit range, and one reasoning pass that cross-references ticket IDs against commit subjects.

## Workflow

1. **Get review-status tickets.** Source `scripts/clickup-tasks.sh` and call its functions — don't execute it directly, since the functions it defines (`clickup_get_tasks`, `clickup_get_comments_for_tasks`, `clickup_get_single_desc`) only exist in the current shell after sourcing:
   ```bash
   source scripts/clickup-tasks.sh
   clickup_get_tasks                      # id;;name for every review-status ticket in the Isla list
   clickup_get_comments_for_tasks         # id;;date;;user;;text, latest 3 comments per ticket
   clickup_get_single_desc <task_id>      # full description of one ticket — use when a ticket has
                                           # acceptance criteria and "shipped" might not mean "done"
   ```

2. **Get the merged commit range.** Run `scripts/latest-staging-commits.sh` as a plain executable (not sourced) — it prints the commit SHAs from the most recent staging->main merge to stdout, and logs which merge commit it picked to stderr:
   ```bash
   ./scripts/latest-staging-commits.sh
   ```
   This script auto-advances its own checkpoint file (`/opt/rundir/weekly-clickup-review/.last-reported-merge`) every time it runs, so each run reports only commits merged since the last time it was invoked. That's intentional — this skill is meant to run right after a staging->main promotion, so the checkpoint always reflects the review you're doing right now. Don't reset or work around the checkpoint unless the user asks for a specific past range.

3. **Cross-reference.** Ticket IDs usually appear directly in commit subjects or branch names (e.g. `[86akp4qy6]`, `fix/86ak5vm66-...`). Match each review-ticket ID from step 1 against the commit log from step 2 to see whether its fix actually shipped in the merge.

4. **Make the call — but don't make it alone.** "In review" is not the same as "ready to close": a ticket can be a design/product decision, mid-flight, or blocked on something unrelated to code. For tickets whose IDs clearly appear in the shipped commit range, it's reasonable to report them as ready to close. For anything ambiguous (ID doesn't appear in commits but the ticket *feels* done, or the match is only partial), surface it to the human with your reasoning rather than deciding unilaterally — that judgment call belongs to them.

## Requirements

- `CLICKUP_API_KEY`, `CLICKUP_API`, and `ISLA_LIST` must be **exported** (not just set) in the environment before sourcing `clickup-tasks.sh` — a plain shell variable won't be visible to it even if it was set via `source ~/.bashrc`. No default API key ships with this skill; `clickup-tasks.sh` will error out immediately if `CLICKUP_API_KEY` or `ISLA_LIST` isn't exported, telling you which one is missing.
- `latest-staging-commits.sh` expects a `BACKLINK-MANAGER` git checkout to exist somewhere under `/opt/test` (it searches for it) and a writable `/opt/rundir/weekly-clickup-review` directory for its checkpoint state file. If either is missing on the machine you're running on, the script will fail with a clear error.

## Gotchas

- **Never hand-roll JSON parsing against the ClickUp API.** An earlier version of `clickup-tasks.sh` used a regex-based `grep`/`awk` parser and silently dropped half the real tickets — the ID-matching regex also matched unrelated `task_id`/`link_id` fields nested inside `linked_tasks`, and the tokenizer broke on apostrophes/quotes inside free-text descriptions. Neither failure raised an error; both just produced an incomplete list. If you need to parse ClickUp API responses yourself (e.g. for a one-off query not covered by the bundled functions), always use a real parser — `perl -MJSON::PP`, `jq`, or `python3 -c` — never regex.
- **List-scope, don't team-scope.** Hitting ClickUp's `team/{team_id}/task` endpoint with a status filter searches the *entire* workspace, not just Isla, and pulls in unrelated tickets from other spaces. The bundled functions already use `list/$ISLA_LIST/task`, which is scoped correctly — keep it that way if you extend them.
- **Output separator is `;;`, not a tab or comma.** Ticket names routinely contain commas, quotes, and colons; `;;` hasn't collided with real ticket text so far.

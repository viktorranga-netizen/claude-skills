# claude-skills

Shared Claude Code skills.

## Installing a skill

Cloning this repo alone doesn't make Claude Code pick up a skill — it only looks for skills in specific locations: `~/.claude/skills/` (user-level) or a project's own `.claude/skills/` (project-level). After cloning, copy or symlink the skill folder you want into one of those, e.g.:

```bash
git clone <this-repo-url>
cp -r claude-skills/weekly-clickup-review ~/.claude/skills/
# or, to keep it in sync with future `git pull`s:
ln -s "$(pwd)/claude-skills/weekly-clickup-review" ~/.claude/skills/weekly-clickup-review
```

## A note on `weekly-clickup-review`

Its `latest-staging-commits.sh` script has a couple of absolute paths (`/opt/test`, `/opt/rundir/...`) baked in from the original machine it was written on. If your setup doesn't match, the script will fail with a clear "directory not found" error rather than silently doing the wrong thing — just point it at wherever your checkout actually lives.

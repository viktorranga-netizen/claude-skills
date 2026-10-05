#!/usr/bin/env bash

# AI AGENTS: Report commits from staging -> main merges not reported previously.

OLD_CWD="$PWD"
CWD="$(find /opt/test -maxdepth 2 -type d -name BACKLINK-MANAGER -print | sed 1q)"
RUN_DIR=/opt/rundir/weekly-clickup-review

mkdir -p ${RUN_DIR}

STATE_FILE="${RUN_DIR}/.last-reported-merge"
OLD_STATE_FILE="${RUN_DIR}/.latest-reported-merge.old"

LAST_REPORTED=""

if [ ! -s $STATE_FILE ]; then
    if [ -s $OLD_STATE_FILE ]; then
    cat $OLD_STATE_FILE > $STATE_FILE
  fi
fi

if [[ -z "$CWD" ]]; then
    echo "BACKLINK-MANAGER directory not found." >&2
    exit 1
fi

cd "$CWD"
trap 'cd "$OLD_CWD"' EXIT

if ! git rev-parse --is-inside-work-tree > /dev/null 2>&1; then
    echo "Error: Not a Git repository." >&2
    exit 1
fi

REM="${1:-origin}"

git fetch "$REM" main staging || exit 1

if [[ -f "$STATE_FILE" ]]; then
    IFS= read -r LAST_REPORTED < "$STATE_FILE" || true
fi

if [[ -n "$LAST_REPORTED" ]]; then
    if ! git rev-list --first-parent "$REM/main" | awk -v target="$LAST_REPORTED" '$0 == target { found=1 } END { exit !found }'; then
        echo "Saved merge $LAST_REPORTED is not on $REM/main's first-parent history." >&2
        echo "Remove $STATE_FILE to reset the checkpoint." >&2
        exit 1
    fi
    REVISION_RANGE="${LAST_REPORTED}..${REM}/main"
else
    REVISION_RANGE="${REM}/main"
fi

# git rev-list returns newest first. MERGES[0] is the checkpoint to save.
MERGES=()
while IFS= read -r candidate; do
    if git show -s --format='%B' "$candidate" | grep -Eq 'from .*/staging(\s|$)'; then
        MERGES+=("$candidate")
        # With no checkpoint, go to latest merge only.
        if [[ -z "$LAST_REPORTED" ]]; then
            break
        fi
    fi
done < <(git rev-list --first-parent --merges "$REVISION_RANGE")

if (( ${#MERGES[@]} == 0 )); then
    echo "No new staging -> main merges, reporting the latest merge again." >&2

    while IFS= read -r candidate; do
        if git show -s --format='%B' "$candidate" | grep -Eq 'from .*/staging(\s|$)'; then
            MERGES+=("$candidate")
            break
        fi
    done < <(git rev-list --first-parent --merges "$REM/main")

    if (( ${#MERGES[@]} == 0 )); then
        echo "Could not find a staging -> main merge commit." >&2
        exit 1
    fi
fi

for ((i=${#MERGES[@]} - 1; i >= 0; i--)); do
    MC="${MERGES[$i]}"
    RANGE="${MC}^1..${MC}^2"
    echo "Staging merge: $MC" >&2
    echo "Commit range: $RANGE" >&2
    git rev-list --reverse --no-merges "${MC}^1..${MC}^2"
done

STATE_TMP="${STATE_FILE}.tmp.$$"
printf '%s\n' "${MERGES[0]}" > "$STATE_TMP"
cat "$STATE_FILE" > "$OLD_STATE_FILE"
mv "$STATE_TMP" "$STATE_FILE"

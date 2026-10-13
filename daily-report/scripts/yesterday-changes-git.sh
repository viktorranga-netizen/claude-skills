#!/usr/bin/env bash

function daily_go_to_any_git_repo() {

    CWD="$(find /opt/test -maxdepth 2 -type d -name BACKLINK-MANAGER -print | sed 1q)"
    cd $CWD || exit 1

}

function daily_are_we_in_git_repo() {

    if ! git rev-parse --is-inside-work-tree > /dev/null 2>&1; then
        echo "Error: Not a Git repository." >&2
        exit 1
    fi

}

function daily_check_yesterday_changes_in_git() {
    daily_go_to_any_git_repo
    daily_are_we_in_git_repo
    git checkout staging && git pull && if [ "$(date +%u)" -eq 1 ]; then days=3; else days=1; fi; git log --author="$(git config user.name)" --since="$days days ago 00:00:00" --until="$((days-1)) days ago 00:00:00" -p
    #HANDOFF POINT TO AI: parse the results for the TL;DR into /opt/for_claude/daily.txt
}

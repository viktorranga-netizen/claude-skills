#!/usr/bin/env bash

# AI AGENTS: Gets list of ClickUp tasks that are in review for ISLA/Backlinks Manager project. source this file for usage.
#

if [[ -z "${_BASHRC_SOURCED}" ]]; then
    source $HOME/.bashrc_vars
fi

function clickup_get_tasks() {
    curl -s -G -H "Authorization: $CLICKUP_API_KEY" "$CLICKUP_API/list/$ISLA_LIST/task" --data-urlencode "statuses[]=review" | perl -MJSON::PP -0777 -ne 'print "$_->{id};;$_->{name}\n" for @{decode_json($_)->{tasks}}'
}

function clickup_get_comments_for_tasks() {
    TMP=$(mktemp)
    clickup_get_tasks 2>/dev/null | awk 'BEGIN{FS=";;"}{print $1}' > $TMP
        FLEN=$(awk 'END{print NR}' $TMP)
        for (( x=1; x<=FLEN; x++ )); do
            id=$(sed -n "$x"p $TMP)
            curl -s -H "Authorization: $CLICKUP_API_KEY" "$CLICKUP_API/task/$id/comment" | perl -MJSON::PP -MPOSIX=strftime -0777 -ne '
            my @c = @{decode_json($_)->{comments}};
            for (@c[0 .. ($#c < 2 ? $#c : 2)]) {
                (my $t = $_->{comment_text}) =~ s/\s+/ /g;
                print "'"$id"';;", strftime("%Y-%m-%d", localtime($_->{date}/1000)),
                      ";;$_->{user}{username};;$t\n";
            }' 2>/dev/null
done
rm $TMP
}

function clickup_get_single_desc() {
TASK_ID=$1
    curl -s -G -H "Authorization: $CLICKUP_API_KEY" --data-urlencode "include_markdown_description=true" "$CLICKUP_API/task/$TASK_ID" | perl -MJSON::PP -0777 -ne '  my $data = JSON::PP->new->decode($_); print "ID: $data->{id}, Name: $data->{name}\n DESC: $data->{description}\n"'
}

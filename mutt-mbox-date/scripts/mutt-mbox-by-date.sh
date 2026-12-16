#!/usr/bin/env bash
# Extract full messages from a plain mbox file whose envelope "From " line matches a given date. 
# Keys off the mbox delimiter line itself e.g. "From viktor.ranga@paradisemedia.com Tue Oct 19 11:00:07 2026"), not the Date: header.
#
# Usage: mutt-mbox-by-date.sh [-c 0/1] <Mon> <Day> <Year> <mbox-file>
#   -c <param: a number>  optional flag: print only a count of matching messages, not their contents
#
# Example: mutt-mbox-by-date.sh Oct 19 2026

count_only=0

while getopts "c:" OPT; do
    case $OPT in
        c) count_only="$OPTARG"
    esac
done

shift $((OPTIND - 1))

if [[ $# -lt 3 ]]; then
    echo "Usage: $0 <Mon> <Day> <Year> <mbox> [-c]" >&2
    echo "       For month it expects \"Aug\", not \"08\" and not \"8\""
else
    mon="$1"
    day="$2"
    year="$3"
    mbox="${4:-$HOME/.mutt/info.mbox}"

    if [[ ! -f "$mbox" ]]; then
        echo "mbox file not found: $mbox" >&2
        exit 1
    else

    # Tested with:
    # awk '{if($0 ~ /^From /) {if ($4 == "Oct" && $5 == "19" && $7 == "2026") {print_msg = 1; print "=== Message Start ===";} else {print_msg = 0}} if(print_msg == 1) { print $0 }}' $HOME/.mutt/info.mbox
    awk -v mon="$mon" -v day="$day" -v year="$year" -v count_only="$count_only" '
      $0 ~ /^From / {
        if ($4 == mon && $5 == day && $7 == year) {
          print_msg = 1
          msg_count++
          if (count_only == 0) print "=== Message Start ==="
        } else {
          print_msg = 0
        }
      }
      print_msg == 1 && count_only == 0 { print }
      END {
        if (count_only > 0) print msg_count+0
      }' "$mbox"
    fi
fi

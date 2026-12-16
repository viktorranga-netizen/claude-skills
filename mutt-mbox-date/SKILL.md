---
name: mutt-mbox-date
description: Extract or count messages from a given calendar date in a plain mbox file (e.g. ~/.mutt/info.mbox), keyed off the mbox envelope line rather than the Date: header. Use this whenever the user asks what's in their mutt mailbox for a specific day, instead of hand-rolling grep/awk against Date: headers (which can be skewed by mixed timezones across messages).
---

# Mutt mbox date lookup

## Why this exists

`~/.mutt/info.mbox` (and its rotated `.bak-*` backups) accumulate mail from
several sources at different sending timezones (seen: `+0200`, `+0000`,
`-0700`). Matching on the `Date:` header can put a message in the wrong
calendar day depending on which zone it was sent in. The mbox envelope
delimiter line — e.g. `From viktor.ranga@paradisemedia.com Tue Oct 19
11:00:07 2026` — is always in the local time the message was appended, and
is also the one line awk can reliably use as a message boundary. Keying off
field positions on that line (`$4`=month, `$5`=day, `$7`=year) avoids both
problems at once.

## Workflow

Run `scripts/mutt-mbox-by-date.sh`:

```bash
# Full matching messages, printed with a "=== Message Start ===" separator
# (defaults to ~/.mutt/info.mbox when no mbox path is given)
scripts/mutt-mbox-by-date.sh Oct 19 2026

# Count only -- -c takes a value (any non-zero number enables count mode)
# and, as a getopts flag, must come before the positional args
scripts/mutt-mbox-by-date.sh -c 1 Oct 19 2026 ~/.mutt/info.mbox

# Against a different mbox file (e.g. a rotated .bak-* backup)
scripts/mutt-mbox-by-date.sh Oct 19 2026 ~/.mutt/info.mbox.bak-20261019-163429
```

Argument order is `[-c <0/1>] <Mon> <Day> <Year> [<mbox-file>]` — the `-c`
flag (if used) must precede the positional month/day/year/mbox args, since
it's parsed with `getopts`.

- `-c` is not a bare flag — it requires a value (`-c 1` to enable count-only
  mode, `-c 0` or omitted for full output).
- `<Mon>` must match the three-letter month abbreviation as it appears in
  the mbox envelope line (`Oct`, not `October` or `10`).
- `<Day>` is unpadded (`9`, not `09`) — this is how `date`/mail agents write
  the envelope line, and awk's default whitespace field-splitting handles
  the extra space before single-digit days without any special-casing.
- `<mbox-file>` defaults to `~/.mutt/info.mbox` if omitted. Pass a different
  path to search another mbox file, e.g. a `.bak-*` rotation for older mail.

Script here is a symlink to the canonical copy in `/opt/scripts/misc` —
edit that, not this.

## Gotchas

- Only tested against self-generated/local mail where `^From ` only ever
  appears as a real envelope line. A message body containing a line
  starting with literal `From ` that wasn't mbox-escaped (`>From `) would
  be misread as a new message boundary — not expected in these mailboxes,
  but worth knowing if pointed at a less controlled mbox file.
- Matches full calendar dates only; it does not support time-of-day
  ranges, relative dates ("yesterday"), or searching across multiple
  years in one invocation.

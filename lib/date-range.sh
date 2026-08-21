#!/usr/bin/env bash
# Compute tz-anchored date-range bounds for the daily report (issue #11).
# Emits one TAB-separated line:  <DAY>\t<SINCE>\t<UNTIL>
#   DAY   = YYYY-MM-DD — the report's calendar day (in <tz>)
#   SINCE = "<DAY> 00:00:00"      — local midnight, wall-clock in <tz>
#   UNTIL = "<DAY+1> 00:00:00"
#
# Bounds are BARE local-midnight strings with NO %z offset, on purpose: BSD
# `find -newermt` ignores offsets. They become tz-anchored by being CONSUMED
# under the same zone — callers run `TZ="<tz>" find -newermt "$SINCE"` and
# `TZ="<tz>" git log --since="$SINCE" --until="$UNTIL"`. Producer and consumer
# agree on <tz>, so "today" is the user's CONFIGURED day regardless of the
# process's ambient tz (a contributor on UTC scanning Athens work gets the
# Athens day, not a machine-local one).
#
# Usage: date-range.sh <today|yesterday|YYYY-MM-DD> [tz] [reference-date]
#   tz             default: ambient. Used only to resolve "today" when no
#                  reference-date is injected.
#   reference-date YYYY-MM-DD injected "now" day → deterministic output (tests).
set -eu
token="${1:?usage: date-range.sh <today|yesterday|YYYY-MM-DD> [tz] [reference-date]}"
tz="${2:-}"
ref="${3:-}"

# resolve the reference "today" — in <tz> unless an explicit reference-date is injected
if [ -z "$ref" ]; then
  if [ -n "$tz" ]; then ref="$(TZ="$tz" date '+%Y-%m-%d')"; else ref="$(date '+%Y-%m-%d')"; fi
fi

addday() { date -j -v"$1"d -f '%Y-%m-%d' "$2" '+%Y-%m-%d' 2>/dev/null; }

case "$token" in
  today)     day="$ref" ;;
  yesterday) day="$(addday -1 "$ref")" || { echo "date-range.sh: invalid reference date '$ref'" >&2; exit 1; } ;;
  [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]) day="$token" ;;
  *) echo "date-range.sh: bad token '$token' (expected today|yesterday|YYYY-MM-DD)" >&2; exit 1 ;;
esac

# +1d both validates DAY (BSD date errors on a non-real date) and gives UNTIL's date
next="$(addday +1 "$day")" || { echo "date-range.sh: invalid date '$day'" >&2; exit 1; }
printf '%s\t%s 00:00:00\t%s 00:00:00\n' "$day" "$day" "$next"

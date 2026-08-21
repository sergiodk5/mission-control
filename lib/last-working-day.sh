#!/usr/bin/env bash
set -eu
# Print the last working day strictly before the given date.
# Working days come from config (working_days, default Mon-Fri).
# Usage: last-working-day.sh YYYY-MM-DD
here="$(cd "$(dirname "$0")" && pwd)"
d="${1:?usage: last-working-day.sh YYYY-MM-DD}"
work_nums="$(bash "$here/config.sh" working_days | jq -r '
  def dow($s): ({"mon":1,"tue":2,"wed":3,"thu":4,"fri":5,"sat":6,"sun":7})[$s|ascii_downcase[0:3]];
  [ .[] | dow(.) ] | map(select(. != null)) | join(" ")')"
[ -n "$work_nums" ] || work_nums="1 2 3 4 5"
cur="$d"
while :; do
  cur="$(date -j -v-1d -f '%Y-%m-%d' "$cur" '+%Y-%m-%d')"
  dow="$(date -j -f '%Y-%m-%d' "$cur" '+%u')"   # 1=Mon .. 7=Sun
  case " $work_nums " in *" $dow "*) break ;; esac
done
echo "$cur"

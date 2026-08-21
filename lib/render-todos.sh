#!/usr/bin/env bash
set -eu
day="${1:-$(date '+%Y-%m-%d')}"
home="${MC_HOME:-$HOME/.mission-control}"
store="$home/todos.json"
[ -f "$store" ] || { echo "_No open todos._"; exit 0; }

jq -r --arg day "$day" '
  # Working days elapsed AFTER $from, up to AND INCLUDING $to: weekdays in
  # the interval ($from, $to]. ⚠️ fires at >= 1 (any prior working day —
  # e.g. a Friday todo is stale on Monday morning).
  def wd_since($from; $to):
    ($from|strptime("%Y-%m-%d")|mktime) as $f
    | ($to|strptime("%Y-%m-%d")|mktime) as $t
    | (($t - $f)/86400 | floor) as $cal
    | (if $cal <= 0 then 0
       else [range(1; $cal + 1)]
            | map((($f + . * 86400) | gmtime | strftime("%u") | tonumber))
            | map(select(. < 6)) | length
       end);
  [ .[] | select((.done // false) == false and (.promoted // false) == false) ]
  | sort_by(.created_at)
  | if length == 0 then "_No open todos._"
    else
      map(
        . as $t
        | ((($day|strptime("%Y-%m-%d")|mktime) - ($t.created_at|strptime("%Y-%m-%d")|mktime))/86400 | floor) as $cal
        | wd_since($t.created_at; $day) as $wd
        | "• \($t.text)"
          + " (jotted " + (if $cal <= 0 then "today" else "\($cal)d ago" end) + ")"
          + (if $wd >= 1 then " ⚠️" else "" end)
          + (if ($t.context != null and $t.context != "") then " · \($t.context)" else "" end)
          + (if ($t.linear_issue != null and $t.linear_issue != "") then " → tracked in \($t.linear_issue)" else "" end)
      ) | join("\n")
    end
' "$store"

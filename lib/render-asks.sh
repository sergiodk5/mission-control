#!/usr/bin/env bash
set -eu
day="${1:-$(date '+%Y-%m-%d')}"
dir="${2:-inbound}"
home="${MC_HOME:-$HOME/.mission-control}"
store="$home/inbound-asks.json"
[ -f "$store" ] || { echo "_No open asks._"; exit 0; }

jq -r --arg day "$day" --arg dir "$dir" '
  # Working days elapsed AFTER $from, up to AND INCLUDING $to: weekdays in
  # the interval ($from, $to]. ⚠️ fires at >= 1 (any prior working day —
  # e.g. a Friday ask is stale on Monday morning).
  def wd_since($from; $to):
    ($from|strptime("%Y-%m-%d")|mktime) as $f
    | ($to|strptime("%Y-%m-%d")|mktime) as $t
    | (($t - $f)/86400 | floor) as $cal
    | (if $cal <= 0 then 0
       else [range(1; $cal + 1)]
            | map((($f + . * 86400) | gmtime | strftime("%u") | tonumber))
            | map(select(. < 6)) | length
       end);
  [ .[] | select((.responded // false) == false and (.done // false) == false and ((.direction // "inbound") == $dir)) ]
  | sort_by(.asked_at)
  | if length == 0 then (if $dir == "outbound" then "_No one awaiting you._" else "_No open asks._" end)
    else
      map(
        . as $a
        | ((($day|strptime("%Y-%m-%d")|mktime) - ($a.asked_at|strptime("%Y-%m-%d")|mktime))/86400 | floor) as $cal
        | wd_since($a.asked_at; $day) as $wd
        | "• *\($a.from)* — \($a.gist)"
          + " (" + (if $dir == "outbound" then "you asked " else "asked " end)
          + (if $cal <= 0 then "today" else "\($cal)d ago" end) + ")"
          + (if $wd >= 1 then (if $dir == "outbound" then " ⚠️ — consider a nudge" else " ⚠️" end) else "" end)
          + (if ($a.linear_issue != null and $a.linear_issue != "") then " → tracked in \($a.linear_issue)" else "" end)
          + (if ($a.link != null and $a.link != "") then " · \($a.link)" else "" end)
      ) | join("\n")
    end
' "$store"

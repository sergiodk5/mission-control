#!/usr/bin/env bash
set -eu
day="${1:-$(date '+%Y-%m-%d')}"
home="${MC_HOME:-$HOME/.mission-control}"
store="$home/work-items.json"
[ -f "$store" ] || { echo "_No work-item store yet._"; exit 0; }

jq -r --arg day "$day" '
  [ .[] | select(.status != "done") ]
  | sort_by(.last_touched)
  | if length == 0 then "_No open work items._"
    else
      map(
        . as $w
        | ((($day|strptime("%Y-%m-%d")|mktime) - ($w.last_touched|strptime("%Y-%m-%d")|mktime))/86400 | floor) as $stale
        | ((($day|strptime("%Y-%m-%d")|mktime) - ($w.started_at|strptime("%Y-%m-%d")|mktime))/86400 | floor) as $age
        | "• *\($w.id)* \($w.title) (\(($w.repos // [])|join(",")))"
          + " — started \($age)d ago, "
          + (if $stale <= 0 then "touched today ✅" else "⚠️ untouched \($stale)d" end)
          + " · \($w.status)"
          + (if (($w.exit_criteria // []) | length) > 0 then " · ⚠️ remaining: " + (($w.exit_criteria) | join(", "))
             elif ($w.all_prs_merged == true) then " · ⚠️ all PRs merged — likely needs closing"
             else "" end)
          + (if ($w.next_action != null and $w.next_action != "") then " · next: \($w.next_action)" else "" end)
      ) | join("\n")
    end
' "$store"

#!/usr/bin/env bash
set -eu
day="${1:?usage: upsert-todos.sh <YYYY-MM-DD> <todos.json>}"
input="${2:?usage: upsert-todos.sh <YYYY-MM-DD> <todos.json>}"
home="${MC_HOME:-$HOME/.mission-control}"
store="$home/todos.json"
mkdir -p "$home"
[ -f "$store" ] || echo '{}' > "$store"

jq --arg day "$day" --slurpfile items "$input" '
  reduce $items[0][] as $it (.;
    ($it.id) as $id
    | if (.[$id] // null) == null then
        .[$id] = {
          id: $id,
          text: ($it.text // ""),
          created_at: $day,
          context: ($it.context // ""),
          done: ($it.done // false),
          promoted: ($it.promoted // false),
          linear_issue: ($it.linear_issue // null),
          work_item_id: ($it.work_item_id // null),
          source: ($it.source // "manual")
        }
      else
        .[$id] = (.[$id]
          | .text = (if ($it.text // "") != "" then $it.text else .text end)
          | .done = (if ($it|has("done")) then $it.done else .done end)
          | .promoted = (if ($it|has("promoted")) then $it.promoted else .promoted end)
          | .linear_issue = ($it.linear_issue // .linear_issue)
          | .work_item_id = ($it.work_item_id // .work_item_id)
          | .context = ($it.context // .context)
        )
      end)
' "$store" > "$store.tmp" && mv "$store.tmp" "$store"
echo "upserted $(jq 'length' "$input") todo(s) for $day into $store"

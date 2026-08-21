#!/usr/bin/env bash
set -eu
day="${1:?usage: upsert-asks.sh <YYYY-MM-DD> <asks.json>}"
input="${2:?usage: upsert-asks.sh <YYYY-MM-DD> <asks.json>}"
home="${MC_HOME:-$HOME/.mission-control}"
store="$home/inbound-asks.json"
mkdir -p "$home"
[ -f "$store" ] || echo '{}' > "$store"

jq --arg day "$day" --slurpfile items "$input" '
  reduce $items[0][] as $it (.;
    ($it.id // (($it.channel_id // "") + ":" + ($it.message_ts // ""))) as $id
    | if (.[$id] // null) == null then
        .[$id] = {
          id: $id,
          source: ($it.source // "slack"),
          from: ($it.from // ""),
          asked_at: ($it.asked_at // $day),
          gist: ($it.gist // ""),
          link: ($it.link // null),
          channel_id: ($it.channel_id // null),
          message_ts: ($it.message_ts // null),
          responded: ($it.responded // false),
          done: ($it.done // false),
          work_item_id: ($it.work_item_id // null),
          direction: ($it.direction // "inbound"),
          linear_issue: ($it.linear_issue // null),
          first_seen: $day,
          last_seen: $day
        }
      else
        .[$id] = (.[$id]
          | .gist = (if ($it.gist // "") != "" then $it.gist else .gist end)
          | .from = (if ($it.from // "") != "" then $it.from else .from end)
          | .link = ($it.link // .link)
          | .work_item_id = ($it.work_item_id // .work_item_id)
          | .direction = ($it.direction // .direction)
          | .linear_issue = ($it.linear_issue // .linear_issue)
          | .responded = (if ($it|has("responded")) then $it.responded else .responded end)
          | .done = (if ($it|has("done")) then $it.done else .done end)
          | .last_seen = $day
        )
      end)
' "$store" > "$store.tmp" && mv "$store.tmp" "$store"
echo "upserted $(jq 'length' "$input") ask(s) for $day into $store"

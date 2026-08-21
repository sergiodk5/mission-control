#!/usr/bin/env bash
set -eu
day="${1:?usage: upsert-work-items.sh <YYYY-MM-DD> <today-items.json>}"
input="${2:?usage: upsert-work-items.sh <YYYY-MM-DD> <today-items.json>}"
home="${MC_HOME:-$HOME/.mission-control}"
store="$home/work-items.json"
mkdir -p "$home"
[ -f "$store" ] || echo '{}' > "$store"

jq --arg day "$day" --slurpfile items "$input" '
  reduce $items[0][] as $it (.;
    ($it.id) as $id
    | if (.[$id] // null) == null then
        .[$id] = {
          id: $id,
          title: ($it.title // ""),
          repos: ($it.repos // []),
          branch: ($it.branch // null),
          prs: ($it.prs // []),
          commits: ($it.commits // []),
          requested_at: ($it.requested_at // $day),
          started_at: ($it.started_at // $day),
          touched_on: [$day],
          last_touched: $day,
          status: ($it.status // "in_progress"),
          done_at: (if ($it.status // "") == "done" then $day else null end),
          next_action: ($it.next_action // null),
          key_paths: ($it.key_paths // []),
          decisions: ($it.decisions // []),
          open_questions: ($it.open_questions // []),
          exit_criteria: ($it.exit_criteria // []),
          all_prs_merged: (if ($it|has("all_prs_merged")) then $it.all_prs_merged else false end),
          sources: ($it.sources // [])
        }
      else
        .[$id] = (.[$id]
          | .title = (if ($it.title // "") != "" then $it.title else .title end)
          | .repos = ((.repos + ($it.repos // [])) | unique)
          | .prs = ((.prs + ($it.prs // [])) | unique)
          | .commits = ((.commits + ($it.commits // [])) | unique)
          | .branch = ($it.branch // .branch)
          | .touched_on = ((.touched_on + [$day]) | unique)
          | .last_touched = (if .last_touched < $day then $day else .last_touched end)
          | .sources = ((.sources + ($it.sources // [])) | unique)
          | .status = ($it.status // .status)
          | .done_at = (if ($it.status // "") == "done" then (.done_at // $day)
                        elif ($it.status // "") != "" then null
                        else .done_at end)
          | .next_action = ($it.next_action // .next_action)
          | .key_paths = (if (($it.key_paths // []) | length) > 0 then ($it.key_paths) else .key_paths end)
          | .decisions = (if (($it.decisions // []) | length) > 0 then ($it.decisions) else .decisions end)
          | .open_questions = (if (($it.open_questions // []) | length) > 0 then ($it.open_questions) else .open_questions end)
          | .exit_criteria = (if (($it.exit_criteria // []) | length) > 0 then ($it.exit_criteria) else (.exit_criteria // []) end)
          | .all_prs_merged = (if ($it|has("all_prs_merged")) then $it.all_prs_merged else (.all_prs_merged // false) end)
        )
      end)
' "$store" > "$store.tmp" && mv "$store.tmp" "$store"
echo "upserted $(jq 'length' "$input") item(s) for $day into $store"

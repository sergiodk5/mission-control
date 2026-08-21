#!/usr/bin/env bash
set -eu
input="${1:?usage: upsert-decisions.sh <decisions.json>}"
home="${MC_HOME:-$HOME/.mission-control}"
store="$home/decisions.json"
here="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$home"
[ -f "$store" ] || echo '{}' > "$store"

# Stamp each item with a stable id (via decision-id.sh) when missing.
stamped="$(mktemp "${TMPDIR:-/tmp}/mc-dec-stamp-XXXXXX")"
jq -c '.[]' "$input" | while IFS= read -r row; do
  id="$(printf '%s' "$row" | jq -r '.id // empty')"
  [ -n "$id" ] || id="$(printf '%s' "$row" | bash "$here/decision-id.sh")"
  printf '%s' "$row" | jq -c --arg id "$id" '. + {id:$id}'
done | jq -s '.' > "$stamped"

# Warn (don't reject) when a real decision is stored without a rationale — empty rationale guts why-mode.
jq -c '.[] | select((.decision // "") != "" and (.rationale // "") == "")' "$input" | while IFS= read -r _row; do
  echo "WARN: a decision is being stored with an EMPTY rationale — why-mode will show no reason; re-capture with a one-line rationale" >&2
done

# Warn (don't reject) when a decision has NO id, NO source_link AND NO work_item_id — its dedup id then
# anchors on topic-slug+date, so another link-less/work-item-less decision the same day whose first ~8
# words match would collide into this entry. Nudge --work-item / --link to disambiguate.
jq -c '.[] | select((.id // "") == "" and (.source_link // "") == "" and (.work_item_id // null) == null and (.decision // "") != "")' "$input" | while IFS= read -r _row; do
  echo "WARN: a decision has no source_link and no work_item_id — its dedup id anchors on topic-slug+date and may collide with a same-day same-topic decision; add --work-item <id> or --link <url> to disambiguate" >&2
done

jq --slurpfile items "$stamped" '
  reduce $items[0][] as $it (.;
    ($it.id) as $id
    | if (.[$id] // null) == null then
        .[$id] = {
          id: $id,
          decision: ($it.decision // ""),
          rationale: ($it.rationale // ""),
          with: ($it.with // null),
          source_type: ($it.source_type // "session"),
          source_link: ($it.source_link // null),
          date: ($it.date // ""),
          work_item_id: ($it.work_item_id // null),
          linear_issue: ($it.linear_issue // null)
        }
      else
        .[$id] = (.[$id]
          | .decision = (if ($it.decision // "") != "" then $it.decision else .decision end)
          | .rationale = (if ($it.rationale // "") != "" then $it.rationale else .rationale end)
          | .with = ($it.with // .with)
          | .source_link = ($it.source_link // .source_link)
          | .work_item_id = ($it.work_item_id // .work_item_id)
          | .linear_issue = ($it.linear_issue // .linear_issue)
        )
      end)
' "$store" > "$store.tmp" && mv "$store.tmp" "$store"
n="$(jq 'length' "$input")"
rm -f "$stamped"
echo "upserted $n decision(s) into $store"

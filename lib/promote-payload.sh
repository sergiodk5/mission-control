#!/usr/bin/env bash
set -eu
kind="${1:?usage: promote-payload.sh <asks|decisions|todos> <id>}"
id="${2:?id}"
home="${MC_HOME:-$HOME/.mission-control}"
case "$kind" in
  asks)      store="$home/inbound-asks.json" ;;
  decisions) store="$home/decisions.json" ;;
  todos)     store="$home/todos.json" ;;
  *) echo "unknown kind: $kind" >&2; exit 2 ;;
esac
[ -f "$store" ] || { echo '{}'; exit 0; }

if [ "$kind" = "asks" ]; then
  # link only for channel sources (C…); D/G DMs omitted as non-resolvable (private permalinks won't open for others)
  jq -c --arg id "$id" '
    (.[$id] // null) as $r
    | if $r == null then {} else
        ($r.gist // "") as $text
        | ($text | ascii_downcase) as $lower
        | (($lower | test("\\breview\\b")) and
           (($lower | test("#[0-9]+")) or ($lower | test("\\bpr\\b")) or ($lower | test("pull request")) or ($lower | test("https?://[^ ]+")))
           or ($lower | test("review my"))
           or ($lower | test("/pull/[0-9]+"))
           or ($lower | test("/issues/[0-9]+"))) as $is_review
        | { kind: "ask",
            source_id: $id,
            title_raw: $text,
            is_review_request: $is_review,
            description: (
              "Source: discussion with " + ($r.from // "someone") + ", " + ($r.asked_at // "")
              + " — " + $text
              + (if (($r.link // "") != "") and (($r.channel_id // "") | startswith("C"))
                 then "\nLink: " + $r.link else "" end)
            ) }
      end' "$store"
elif [ "$kind" = "todos" ]; then
  # todos are self-sourced: no provenance/link line
  jq -c --arg id "$id" '
    (.[$id] // null) as $r
    | if $r == null then {} else
        ($r.text // "") as $text
        | ($text | ascii_downcase) as $lower
        | (($lower | test("\\breview\\b")) and
           (($lower | test("#[0-9]+")) or ($lower | test("\\bpr\\b")) or ($lower | test("pull request")) or ($lower | test("https?://[^ ]+")))
           or ($lower | test("review my"))
           or ($lower | test("/pull/[0-9]+"))
           or ($lower | test("/issues/[0-9]+"))) as $is_review
        | { kind: "todo",
            source_id: $id,
            title_raw: $text,
            is_review_request: $is_review,
            description: (
              "To-do: " + $text
              + (if (($r.context // "") != "") then "\nContext: " + $r.context else "" end)
              + (if (($r.created_at // "") != "") then "\nJotted: " + $r.created_at else "" end)
            ) }
      end' "$store"
else
  jq -c --arg id "$id" '
    (.[$id] // null) as $r
    | if $r == null then {} else
        ($r.decision // "") as $text
        | ($text | ascii_downcase) as $lower
        | (($lower | test("\\breview\\b")) and
           (($lower | test("#[0-9]+")) or ($lower | test("\\bpr\\b")) or ($lower | test("pull request")) or ($lower | test("https?://[^ ]+")))
           or ($lower | test("review my"))
           or ($lower | test("/pull/[0-9]+"))
           or ($lower | test("/issues/[0-9]+"))) as $is_review
        | { kind: "decision",
            source_id: $id,
            title_raw: $text,
            is_review_request: $is_review,
            description: (
              "Decision: " + $text
              + (if (($r.rationale // "") != "") then "\nRationale: " + $r.rationale else "" end)
              + "\nSource: discussion with " + ($r.with // "someone") + ", " + ($r.date // "")
              + (if (($r.source_link // "") != "") and (($r.source_type // "") != "slack_dm")
                 then "\nLink: " + $r.source_link else "" end)
            ) }
      end' "$store"
fi

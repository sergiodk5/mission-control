#!/usr/bin/env bash
# Validate shaped Slack candidates BEFORE detect-open-loops.sh, so a bad shaping
# (the markdown→candidate step in SKILL.md §A) fails loud instead of corrupting the store.
# Reads a candidates JSON array from stdin or a file arg; on success echoes it back
# unchanged (so it can sit inline in the pipeline); on the FIRST malformed candidate
# prints "validate-candidates: candidate[<i>] <field> <problem>" to stderr and exits 1.
#
# Contract (the schema detect-open-loops.sh consumes — keep in sync with it):
#   required: channel_id (string), message_ts (numeric string|number),
#             ask_text (string), ask_from_id (string)
#   optional: ask_from (string), link, messages (array), direction, *_ack_reaction
set -eu
input="${1:--}"
if [ "$input" = "-" ]; then data="$(cat)"; else data="$(cat "$input")"; fi

# jq emits the first error message (or nothing when valid). Invalid JSON -> jq fails -> caught below.
err="$(printf '%s' "$data" | jq -r '
  def ts_ok($v): ($v|type) as $t
    | ($t == "number") or ($t == "string" and ($v|tostring|test("^[0-9]+(\\.[0-9]+)?$")));
  if type != "array" then "top-level: input is not a JSON array"
  else
    [ to_entries[]
      | .key as $i | .value as $c
      | if ($c|type) != "object"                 then "candidate[\($i)]: not an object"
        elif ($c.channel_id // null) == null      then "candidate[\($i)] channel_id: missing"
        elif ($c.channel_id|type) != "string"     then "candidate[\($i)] channel_id: must be a string"
        elif ($c.message_ts // null) == null      then "candidate[\($i)] message_ts: missing"
        elif (ts_ok($c.message_ts) | not)         then "candidate[\($i)] message_ts: must be a numeric Slack ts (string or number)"
        elif ($c.ask_text // null) == null        then "candidate[\($i)] ask_text: missing"
        elif ($c.ask_text|type) != "string"       then "candidate[\($i)] ask_text: must be a string"
        elif ($c.ask_from_id // null) == null     then "candidate[\($i)] ask_from_id: missing"
        elif ($c.ask_from_id|type) != "string"    then "candidate[\($i)] ask_from_id: must be a string"
        elif (($c|has("messages")) and ($c.messages != null) and ($c.messages|type) != "array")
                                                  then "candidate[\($i)] messages: must be an array"
        else empty end
    ] | (.[0] // "")
  end' 2>/dev/null)" || { echo "validate-candidates: input is not valid JSON" >&2; exit 1; }

if [ -n "$err" ]; then
  echo "validate-candidates: $err" >&2
  exit 1
fi

# valid — pass through unchanged
printf '%s' "$data"

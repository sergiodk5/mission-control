#!/usr/bin/env bash
set -eu
query="${1:?usage: search-decisions.sh <id|topic>}"
home="${MC_HOME:-$HOME/.mission-control}"
store="$home/decisions.json"
[ -f "$store" ] || { echo '[]'; exit 0; }

jq -c --arg q "$query" '
  [ .[] ] as $all
  | (if ($q | test("^[A-Z]{2,5}-[0-9]+$"))
     then [ $all[] | select(.work_item_id == $q or .linear_issue == $q) ]
     else ($q | ascii_downcase) as $ql
          # prefix-normalize like done/promote: try the bare arg, then with the dec- prefix,
          # so the dec-… id `why` prints round-trips whether or not the user includes the prefix.
          | (if ($q | startswith("dec-")) then $q else "dec-" + $q end) as $qd
          | [ $all[] | select(
                (.id == $q) or (.id == $qd)
             or ((.decision  // "") | ascii_downcase | contains($ql))
             or ((.rationale // "") | ascii_downcase | contains($ql))
             or ((.with      // "") | ascii_downcase | contains($ql)) ) ]
     end)
  | sort_by(.date) | reverse
' "$store"

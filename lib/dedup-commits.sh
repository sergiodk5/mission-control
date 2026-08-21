#!/usr/bin/env bash
# dedup-commits.sh — filter rebased commits by subject
#
# Usage: git log ... | bash dedup-commits.sh '[<seen-subjects-json-array>]'
#
# Reads stdin: one line per commit, format: <sha><TAB><subject>
# Arg $1: JSON array of already-attributed subject strings (default: [])
# Emits to stdout: only lines whose subject is NOT in the seen set.
# Order is preserved. No git calls inside.
set -eu

seen_json="${1:-[]}"

jq -rRn --argjson seen "$seen_json" '
  # Build a set for O(1) lookup: {"subject": true, ...}
  ($seen | map({key: ., value: true}) | from_entries) as $seen_set
  | [inputs]   # slurp all stdin lines into an array
  | .[]        # stream them
  | . as $line
  # Split on the first tab only: everything after is the subject
  | (($line | index("\t")) // -1) as $tab_pos
  | if $tab_pos < 0 then empty  # malformed line: skip
    else
      $line[$tab_pos+1:] as $subject
      | if $seen_set[$subject] then empty
        else $line
        end
    end
'

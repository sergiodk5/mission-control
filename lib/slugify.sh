#!/usr/bin/env bash
# Canonical slug for note ids (todo:<DAY>:<slug>, manual:<DAY>:<slug>) so a hand-typed
# `done <slug>` resolves to the same id `note` printed (issue #36). One source of truth.
# Rules: lowercase → non-alphanumeric runs become a single "-" → trim leading/trailing "-"
#        → bound to the first 8 words (joined by "-").
# Mirrors lib/decision-id.sh's inline slug algorithm byte-for-byte. decision-id.sh is
# deliberately NOT refactored to call this — its slug is the decision-log dedup anchor and
# must never byte-shift, so the two are kept independent on purpose.
# Usage: slugify.sh "<text>"   -> prints the slug (possibly empty for all-punctuation input)
set -eu
text="${1?usage: slugify.sh <text>}"
jq -nr --arg t "$text" '
  $t | ascii_downcase | gsub("[^a-z0-9]+";"-") | gsub("^-+";"") | gsub("-+$";"")
     | split("-")[0:8] | join("-")'

#!/usr/bin/env bash
set -eu
# stdin: decision JSON object -> prints stable id. NEVER keys on free-text gist
# except as the last-resort normalized slug.
obj="$(cat)"
anchor="$(printf '%s' "$obj" | jq -r '
  (((.decision // "") | ascii_downcase | gsub("[^a-z0-9]+";"-")
      | gsub("^-+";"") | gsub("-+$";"") | split("-")[0:8] | join("-"))) as $slug
  | if (.source_link // "") != "" then .source_link
    elif (.work_item_id // "") != "" then (.work_item_id + ":" + $slug)
    else ($slug + ":" + (.date // ""))
    end')"
hash="$(printf '%s' "$anchor" | shasum -a 1 | cut -c1-12)"
echo "dec-$hash"

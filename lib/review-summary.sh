#!/usr/bin/env bash
# review-summary.sh — classify the user's own PR reviews for the report's
# Collaboration section.
#
# Usage: gh ... | bash review-summary.sh [<since> <until>]
#
# Reads stdin: a JSON array of the user's OWN review submissions. Each element:
#   { repo, number, url, title, state, submittedAt }
#   state is a GitHub review state (APPROVED | CHANGES_REQUESTED | COMMENTED |
#   DISMISSED | PENDING | other); submittedAt is ISO8601 (e.g. 2026-06-20T10:00:00Z).
# Args $1/$2: optional inclusive YYYY-MM-DD bounds. If omitted, no date filtering.
#   Date filter compares submittedAt[0:10] >= since and <= until (string compare).
# Emits to stdout: one compact JSON object:
#   { counts: {approved,changes_requested,commented,other,total},
#     items: [ {repo,number,url,title,state,submittedAt} sorted by submittedAt ],
#     markdown: "<markdown for the report>" }
# Pure jq; no MCP, no network, no store files.
set -eu

since="${1:-}"
until="${2:-}"

jq -c --arg since "$since" --arg until "$until" '
  # Map a GitHub review state to one of our category keys.
  def category($state):
    if $state == "APPROVED" then "approved"
    elif $state == "CHANGES_REQUESTED" then "changes_requested"
    elif $state == "COMMENTED" then "commented"
    else "other" end;

  # Keep items inside the optional [since, until] date window (inclusive).
  [ .[]
    | . as $r
    | (($r.submittedAt // "")[0:10]) as $d
    | select(($since == "") or ($d >= $since))
    | select(($until == "") or ($d <= $until))
  ]
  | sort_by(.submittedAt) as $items
  | ($items | map(category(.state // ""))) as $cats
  | {
      approved:          ($cats | map(select(. == "approved"))          | length),
      changes_requested: ($cats | map(select(. == "changes_requested")) | length),
      commented:         ($cats | map(select(. == "commented"))         | length),
      other:             ($cats | map(select(. == "other"))             | length),
      total:             ($items | length)
    } as $counts
  | {
      counts: $counts,
      items: $items,
      markdown: (
        if $counts.total == 0 then "_No PR reviews in range._"
        else
          ("Reviewed \($counts.total) PR(s): "
            + "\($counts.approved) approved, "
            + "\($counts.changes_requested) changes-requested, "
            + "\($counts.commented) commented")
          + "\n"
          + ($items
             | map("• \(.repo)#\(.number) \(.title) — \(.state) (\((.submittedAt // "")[0:10]))")
             | join("\n"))
        end
      )
    }
'

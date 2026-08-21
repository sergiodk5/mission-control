#!/usr/bin/env bash
# Resolve the effective set of Linear team ids for cross-squad cycle priorities (issue #22).
#   linear-teams.sh            -> JSON array of team ids (compact), or [] when none configured
#   linear-teams.sh --require  -> same, but error to stderr + exit 1 when the set is empty
#                                 (strict model — points to install, like config.sh --require)
#
# Resolution (UNION — issue #22): the primary `linear_team_id` first, then every `linear_teams`
# entry that isn't already the primary (order-preserving dedupe). `linear_teams` is therefore
# "extra squads on top of your home team" — the primary can NEVER be dropped, even if a user
# (or a hand-edited config) leaves it out of the list. A user with only `linear_team_id` set
# resolves to a one-element set and behaves exactly as before; only `linear_teams` set (no
# primary) resolves to that list verbatim; neither set -> [].
set -eu
require=0
if [ "${1:-}" = "--require" ] || [ "${1:-}" = "-r" ]; then require=1; shift; fi
here="$(cd "$(dirname "$0")" && pwd)"

teams="$(bash "$here/config.sh" linear_teams)"
id="$(bash "$here/config.sh" linear_team_id)"
[ -n "$teams" ] && [ "$(printf '%s' "$teams" | jq 'length' 2>/dev/null || echo 0)" -gt 0 ] || teams='[]'

# [id] + (teams - [id]): array subtraction drops the primary from the list before prepending
# it, so there are no duplicates and the primary stays first. Empty id is not injected.
set="$(printf '%s' "$teams" | jq -c --arg id "$id" '
  if ($id | length) > 0 then ([$id] + (. - [$id])) else . end
')"

if [ "$set" = '[]' ] && [ "$require" = "1" ]; then
  echo "mission-control: no Linear team configured — run /mission-control install" >&2
  exit 1
fi
echo "$set"

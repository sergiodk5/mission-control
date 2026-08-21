#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/linear-teams.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export MC_HOME="$tmp"

# neither set -> empty resolved set
[ "$(bash "$S")" = '[]' ] || { echo "FAIL: neither set should resolve to []"; exit 1; }

# only linear_team_id -> [that id] (back-compat: behaves exactly as today)
echo '{"linear_team_id":"TEAM-X"}' > "$tmp/config.json"
[ "$(bash "$S")" = '["TEAM-X"]' ] || { echo "FAIL: only linear_team_id should resolve to [\"TEAM-X\"]"; exit 1; }

# only linear_teams (no primary) -> that list verbatim
echo '{"linear_teams":["A","B"]}' > "$tmp/config.json"
[ "$(bash "$S")" = '["A","B"]' ] || { echo "FAIL: only linear_teams should resolve to the list"; exit 1; }

# both set -> UNION, primary first (linear_teams are EXTRA squads on top of the home team;
# the primary can never be lost — see #22 union fix)
echo '{"linear_team_id":"TEAM-X","linear_teams":["A","B"]}' > "$tmp/config.json"
[ "$(bash "$S")" = '["TEAM-X","A","B"]' ] || { echo "FAIL: should be union with primary first"; exit 1; }

# primary already present in linear_teams -> no duplicate, primary stays first, others keep order
echo '{"linear_team_id":"TEAM-X","linear_teams":["A","TEAM-X","B"]}' > "$tmp/config.json"
[ "$(bash "$S")" = '["TEAM-X","A","B"]' ] || { echo "FAIL: primary in list should not duplicate"; exit 1; }

# linear_teams present but EMPTY -> fall back to [linear_team_id]
echo '{"linear_team_id":"TEAM-X","linear_teams":[]}' > "$tmp/config.json"
[ "$(bash "$S")" = '["TEAM-X"]' ] || { echo "FAIL: empty linear_teams should fall back to [linear_team_id]"; exit 1; }

# --require: succeeds (prints set, exit 0) when resolvable
[ "$(bash "$S" --require)" = '["TEAM-X"]' ] || { echo "FAIL: --require with a value present"; exit 1; }

# --require: errors (exit 1) + points to install when the set is empty
echo '{}' > "$tmp/config.json"
if bash "$S" --require >/dev/null 2>"$tmp/err"; then echo "FAIL: --require should exit nonzero when empty"; exit 1; fi
grep -qi "install" "$tmp/err" || { echo "FAIL: --require error should mention install"; exit 1; }

echo "PASS: linear-teams"

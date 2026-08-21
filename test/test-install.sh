#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/install.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export MC_HOME="$tmp"

# 1. scaffold + set: dirs created, config written, stamps present, exits 0 (both ids present)
bash "$S" slack_user_id=UTEST linear_team_id=TEAMTEST >/dev/null
[ -d "$tmp/reports/daily" ] || { echo "FAIL: reports/daily not scaffolded"; exit 1; }
[ -d "$tmp/standup" ]       || { echo "FAIL: standup not scaffolded"; exit 1; }
[ -f "$tmp/config.json" ]   || { echo "FAIL: config.json not created"; exit 1; }
[ "$(jq -r .slack_user_id  "$tmp/config.json")" = "UTEST" ]     || { echo "FAIL: slack_user_id not set"; exit 1; }
[ "$(jq -r .linear_team_id "$tmp/config.json")" = "TEAMTEST" ]  || { echo "FAIL: linear_team_id not set"; exit 1; }
[ -n "$(jq -r '.version // empty'      "$tmp/config.json")" ]   || { echo "FAIL: version not stamped"; exit 1; }
[ -n "$(jq -r '.installed_at // empty' "$tmp/config.json")" ]   || { echo "FAIL: installed_at not stamped"; exit 1; }
inst="$(jq -r .installed_at "$tmp/config.json")"

# 2. merge preserves existing keys (a manual override is not clobbered) + re-run is idempotent
jq '.ignored_senders=["custombot"]' "$tmp/config.json" > "$tmp/c2" && mv "$tmp/c2" "$tmp/config.json"
bash "$S" slack_user_id=UTEST2 >/dev/null
[ "$(jq -rc .ignored_senders "$tmp/config.json")" = '["custombot"]' ] || { echo "FAIL: existing key clobbered"; exit 1; }
[ "$(jq -r .slack_user_id  "$tmp/config.json")" = "UTEST2" ]   || { echo "FAIL: passed key not updated"; exit 1; }
[ "$(jq -r .linear_team_id "$tmp/config.json")" = "TEAMTEST" ] || { echo "FAIL: untouched id not preserved"; exit 1; }
[ "$(jq -r .installed_at   "$tmp/config.json")" = "$inst" ]    || { echo "FAIL: installed_at changed on re-run"; exit 1; }

# 2b. a value that parses as a JSON array/object is stored as JSON, not a string (issue #22:
#     install persists linear_teams as a real list). Plain string values stay strings.
bash "$S" 'linear_teams=["A","B"]' >/dev/null
[ "$(jq -rc .linear_teams "$tmp/config.json")" = '["A","B"]' ] || { echo "FAIL: linear_teams should persist as a JSON array"; exit 1; }
[ "$(jq -r '.linear_teams | type' "$tmp/config.json")" = "array" ] || { echo "FAIL: linear_teams should be an array, not a string"; exit 1; }
[ "$(jq -r .slack_user_id "$tmp/config.json")" = "UTEST2" ] || { echo "FAIL: scalar value must still store as string"; exit 1; }

# 3. doctor is read-only (does not mutate config) and exits 0 when fully configured
before="$(cat "$tmp/config.json")"
bash "$S" doctor >/dev/null
[ "$(cat "$tmp/config.json")" = "$before" ] || { echo "FAIL: doctor mutated config"; exit 1; }

# 4. STRICT: missing required ids -> config still scaffolded/stamped, but exit is NON-ZERO
tmp2="$(mktemp -d)"
if MC_HOME="$tmp2" bash "$S" >/dev/null 2>&1; then echo "FAIL: no-id install must exit non-zero (strict)"; rm -rf "$tmp2"; exit 1; fi
[ -f "$tmp2/config.json" ] || { echo "FAIL: strict run did not create config.json"; rm -rf "$tmp2"; exit 1; }
[ -n "$(jq -r '.version // empty' "$tmp2/config.json")" ] || { echo "FAIL: strict run did not stamp version"; rm -rf "$tmp2"; exit 1; }
# 4b. STRICT: doctor on an unconfigured home exits non-zero
if MC_HOME="$tmp2" bash "$S" doctor >/dev/null 2>&1; then echo "FAIL: doctor on unconfigured home must exit non-zero"; rm -rf "$tmp2"; exit 1; fi
# 4c. once both ids are supplied, exit returns to 0
MC_HOME="$tmp2" bash "$S" slack_user_id=UX linear_team_id=TX >/dev/null || { echo "FAIL: full install should exit 0"; rm -rf "$tmp2"; exit 1; }
rm -rf "$tmp2"

echo "PASS: install"

#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/config.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export MC_HOME="$tmp"

# identifying values have NO built-in default (per-user; set by install) -> empty
[ -z "$(bash "$S" slack_user_id)" ]  || { echo "FAIL: slack_user_id must not default"; exit 1; }
[ -z "$(bash "$S" linear_team_id)" ] || { echo "FAIL: linear_team_id must not default"; exit 1; }
[ -z "$(bash "$S" nope)" ]           || { echo "FAIL: unknown key should be empty"; exit 1; }

# behavioral defaults survive (generic, overridable)
[ "$(bash "$S" response_reactions)" = '["approved","white_check_mark","heavy_check_mark","+1","thumbsup","done"]' ] || { echo "FAIL: response_reactions default"; exit 1; }
[ "$(bash "$S" ignored_senders)" = '["automation-bot","daily update","reminder","digest"]' ] || { echo "FAIL: ignored_senders default"; exit 1; }
[ "$(bash "$S" ask_words)" = '["can","could","would","please","pls","plz","need","kindly"]' ] || { echo "FAIL: ask_words default"; exit 1; }
[ "$(bash "$S" ignored_meetings)" = '[]' ] || { echo "FAIL: ignored_meetings default"; exit 1; }
[ "$(bash "$S" repo_layers)" = '{}' ] || { echo "FAIL: repo_layers default"; exit 1; }
[ "$(bash "$S" working_days)" = '["Mon","Tue","Wed","Thu","Fri"]' ] || { echo "FAIL: working_days default"; exit 1; }
[ "$(bash "$S" standup_eod_hour)" = '15' ] || { echo "FAIL: standup_eod_hour default"; exit 1; }

# --require errors (exit 1) and points to install when the value is missing
if bash "$S" --require slack_user_id >/dev/null 2>"$tmp/err"; then echo "FAIL: --require should exit nonzero when unset"; exit 1; fi
grep -qi "install" "$tmp/err" || { echo "FAIL: --require error should mention install"; exit 1; }

# config.json values win, including for identifying keys
echo '{"slack_user_id":"UOVERRIDE","linear_team_id":"TEAM-X"}' > "$tmp/config.json"
[ "$(bash "$S" slack_user_id)" = "UOVERRIDE" ]  || { echo "FAIL: file value for slack_user_id"; exit 1; }
[ "$(bash "$S" linear_team_id)" = "TEAM-X" ]    || { echo "FAIL: file value for linear_team_id"; exit 1; }
# behavioral default still applies when not overridden in the file
[ "$(bash "$S" ignored_senders)" = '["automation-bot","daily update","reminder","digest"]' ] || { echo "FAIL: default still applies alongside file"; exit 1; }
# --require succeeds (prints value, exit 0) once configured
[ "$(bash "$S" --require slack_user_id)" = "UOVERRIDE" ] || { echo "FAIL: --require with value present"; exit 1; }

echo "PASS: config"

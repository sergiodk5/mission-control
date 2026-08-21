#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/ignore-add.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export MC_HOME="$tmp"

# each kind writes to its own ignored_<kind>s list (meeting/sender/repo/channel)
bash "$S" meeting "Lunch" >/dev/null
[ "$(jq -rc '.ignored_meetings' "$tmp/config.json")" = '["Lunch"]' ] || { echo "FAIL: meeting -> ignored_meetings"; exit 1; }
bash "$S" sender "automation-bot" >/dev/null
[ "$(jq -rc '.ignored_senders' "$tmp/config.json")" = '["automation-bot"]' ] || { echo "FAIL: sender -> ignored_senders"; exit 1; }
bash "$S" repo "sandbox" >/dev/null
[ "$(jq -rc '.ignored_repos' "$tmp/config.json")" = '["sandbox"]' ] || { echo "FAIL: repo -> ignored_repos"; exit 1; }
bash "$S" channel "#random" >/dev/null
[ "$(jq -rc '.ignored_channels' "$tmp/config.json")" = '["#random"]' ] || { echo "FAIL: channel -> ignored_channels"; exit 1; }

# case-insensitive idempotent dedupe within a list
bash "$S" meeting "lunch" >/dev/null
[ "$(jq -rc '.ignored_meetings | length' "$tmp/config.json")" = "1" ] || { echo "FAIL: case-insensitive dedupe"; exit 1; }
# a second distinct entry in the same list
bash "$S" meeting "1:1 with Bob" >/dev/null
[ "$(jq -rc '.ignored_meetings | length' "$tmp/config.json")" = "2" ] || { echo "FAIL: second add"; exit 1; }

# writing one list never clobbers the others, nor unrelated keys
jq '.slack_user_id="UME"' "$tmp/config.json" > "$tmp/c2" && mv "$tmp/c2" "$tmp/config.json"
bash "$S" repo "another" >/dev/null
[ "$(jq -r '.slack_user_id' "$tmp/config.json")" = "UME" ] || { echo "FAIL: clobbered an unrelated key"; exit 1; }
[ "$(jq -rc '.ignored_meetings | length' "$tmp/config.json")" = "2" ] || { echo "FAIL: clobbered another list"; exit 1; }
[ "$(jq -rc '.ignored_senders' "$tmp/config.json")" = '["automation-bot"]' ] || { echo "FAIL: clobbered ignored_senders"; exit 1; }

# the term is actually present (membership, order-independent, case-folded)
[ "$(jq -rc '.ignored_meetings | map(ascii_downcase) | index("1:1 with bob") != null' "$tmp/config.json")" = "true" ] || { echo "FAIL: term not stored"; exit 1; }

# unknown kind is rejected (non-zero) and writes nothing
before="$(cat "$tmp/config.json")"
if bash "$S" team "Eng" >/dev/null 2>&1; then echo "FAIL: unknown kind should exit non-zero"; exit 1; fi
[ "$(cat "$tmp/config.json")" = "$before" ] || { echo "FAIL: unknown kind mutated config"; exit 1; }

# missing value is rejected (non-zero)
if bash "$S" meeting >/dev/null 2>&1; then echo "FAIL: missing value should exit non-zero"; exit 1; fi

echo "PASS: ignore-add"

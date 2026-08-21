#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/run-state.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export MC_HOME="$tmp"
# unset key -> due
[ "$(bash "$S" due slack_scan 14400)" = "yes" ] || { echo "FAIL: unset should be due"; exit 1; }
[ "$(bash "$S" get slack_scan)" = "0" ]          || { echo "FAIL: unset get should be 0"; exit 1; }
# mark, then within window -> not due
bash "$S" mark slack_scan
[ "$(bash "$S" get slack_scan)" != "0" ]         || { echo "FAIL: get after mark should be epoch"; exit 1; }
[ "$(bash "$S" due slack_scan 14400)" = "no" ]   || { echo "FAIL: just-marked should not be due"; exit 1; }
# zero window -> always due
[ "$(bash "$S" due slack_scan 0)" = "yes" ]      || { echo "FAIL: zero window should be due"; exit 1; }
echo "PASS: run-state"

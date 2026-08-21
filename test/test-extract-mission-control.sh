#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/extract-session.sh"
out="$(bash "$S" "$HERE/test/fixtures/mission-control-session.jsonl")"
j(){ printf '%s' "$out" | jq -rc "$1"; }
[ "$(j '.is_mission_control')" = "true" ]  || { echo "FAIL: is_mission_control should be true"; exit 1; }
[ "$(j '.is_tooling')" = "true" ]     || { echo "FAIL: mission-control run should be tooling"; exit 1; }
[ "$(j '.high_signal')" = "false" ]   || { echo "FAIL: mission-control run must not be high_signal"; exit 1; }
echo "PASS: extract-mission-control"

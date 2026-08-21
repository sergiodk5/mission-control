#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/extract-session.sh"
out="$(bash "$S" "$HERE/test/fixtures/product-mentions-mc.jsonl")"
j(){ printf '%s' "$out" | jq -rc "$1"; }
[ "$(j '.is_mission_control')" = "false" ] || { echo "FAIL: is_mission_control should be false (mere mention, not invocation)"; exit 1; }
[ "$(j '.is_tooling')" = "false" ]   || { echo "FAIL: is_tooling should be false (edit is under repo path)"; exit 1; }
[ "$(j '.high_signal')" = "true" ]   || { echo "FAIL: high_signal should be true (has Edit tool_use)"; exit 1; }
echo "PASS: extract-product-mentions"

#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/render-todos.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export MC_HOME="$tmp"
store="$tmp/todos.json"
seed(){ printf '%s' "$1" > "$store"; }

# missing store -> graceful
rm -f "$store"
[ "$(bash "$S" 2026-06-23)" = "_No open todos._" ] || { echo "FAIL: missing store should output _No open todos._"; exit 1; }

# Verified weekdays: 2026-06-19 Fri, 20 Sat, 21 Sun, 22 Mon, 23 Tue

# open todo shows text and age
seed '{
  "T1":{"id":"T1","text":"Write release notes","created_at":"2026-06-19","context":"PROJ-844","done":false,"promoted":false,"linear_issue":null,"work_item_id":null,"source":"manual"},
  "T2":{"id":"T2","text":"Replied already","created_at":"2026-06-19","context":"","done":true,"promoted":false,"linear_issue":null,"work_item_id":null,"source":"manual"}
}'

# open todo shown with age
out="$(bash "$S" 2026-06-23)"
printf '%s' "$out" | grep -q "Write release notes" || { echo "FAIL: open todo not shown"; exit 1; }
# done todo hidden
printf '%s' "$out" | grep -q "Replied already" && { echo "FAIL: done todo shown"; exit 1; }
# context rendered
printf '%s' "$out" | grep -q "PROJ-844" || { echo "FAIL: context not shown"; exit 1; }

# Friday-jotted (2026-06-19) viewed Monday (2026-06-22) -> 1 working day -> WARN
mon="$(bash "$S" 2026-06-22)"
printf '%s' "$mon" | grep -q "⚠️" || { echo "FAIL: Fri todo viewed Mon should warn (1 wd)"; exit 1; }

# Friday-jotted (2026-06-19) viewed Saturday/Sunday (2026-06-20/21) -> 0 working days -> NO warn
sat="$(bash "$S" 2026-06-20)"
printf '%s' "$sat" | grep -q "⚠️" && { echo "FAIL: Fri todo viewed Sat should NOT warn (0 wd)"; exit 1; }
sun="$(bash "$S" 2026-06-21)"
printf '%s' "$sun" | grep -q "⚠️" && { echo "FAIL: Fri todo viewed Sun should NOT warn (0 wd)"; exit 1; }

# Friday-jotted (2026-06-19) viewed Tuesday (2026-06-23) -> 2 working days -> WARN
tue="$(bash "$S" 2026-06-23)"
printf '%s' "$tue" | grep -q "⚠️" || { echo "FAIL: Fri todo viewed Tue should warn (2 wd)"; exit 1; }

# linear_issue set -> shows "-> tracked in"
seed '{"T3":{"id":"T3","text":"Track PR","created_at":"2026-06-23","context":"","done":false,"promoted":false,"linear_issue":"PROJ-999","work_item_id":null,"source":"manual"}}'
prom="$(bash "$S" 2026-06-23)"
printf '%s' "$prom" | grep -q "→ tracked in PROJ-999" || { echo "FAIL: linear_issue not rendered"; exit 1; }

# all done -> empty output
seed '{"T4":{"id":"T4","text":"Done thing","created_at":"2026-06-19","context":"","done":true,"promoted":false,"linear_issue":null,"work_item_id":null,"source":"manual"}}'
[ "$(bash "$S" 2026-06-23)" = "_No open todos._" ] || { echo "FAIL: all-done should output _No open todos._"; exit 1; }

echo "PASS: render-todos"

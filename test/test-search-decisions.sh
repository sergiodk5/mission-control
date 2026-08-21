#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/search-decisions.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export MC_HOME="$tmp"
store="$tmp/decisions.json"

# missing store -> []
[ "$(bash "$S" PROJ-1409)" = "[]" ] || { echo "FAIL: missing store should be []"; exit 1; }

cat > "$store" <<'JSON'
{
 "dec-a": {"id":"dec-a","decision":"use option A not option B","rationale":"grace call","with":"Grace","work_item_id":"PROJ-1409","linear_issue":null,"date":"2026-06-15"},
 "dec-b": {"id":"dec-b","decision":"gate behind flag","rationale":"","with":"Alice","work_item_id":null,"linear_issue":"PROJ-1409","date":"2026-06-20"},
 "dec-c": {"id":"dec-c","decision":"dropped experimental_flag","rationale":"honest","with":"Self","work_item_id":"PROJ-1385","linear_issue":null,"date":"2026-06-10"},
 "dec-e40010ef8164": {"id":"dec-e40010ef8164","decision":"union primary into team set","rationale":"home team never dropped","with":"Self","work_item_id":null,"linear_issue":null,"date":"2026-06-26"}
}
JSON

# #30: looking up a decision by its OWN id round-trips (the id `why` prints is searchable)
[ "$(bash "$S" dec-e40010ef8164 | jq -r '.[0].id')" = "dec-e40010ef8164" ] || { echo "FAIL: exact dec- id should round-trip"; exit 1; }
[ "$(bash "$S" dec-e40010ef8164 | jq 'length')" = "1" ] || { echo "FAIL: exact dec- id should match exactly one"; exit 1; }
# #30: bare slug (no dec- prefix) is prefix-normalized like done/promote
[ "$(bash "$S" e40010ef8164 | jq -r '.[0].id')" = "dec-e40010ef8164" ] || { echo "FAIL: bare slug should resolve via dec- prefix"; exit 1; }

# id query -> matches BOTH work_item_id and linear_issue; newest first (dec-b before dec-a)
out="$(bash "$S" PROJ-1409)"
[ "$(printf '%s' "$out" | jq 'length')" = "2" ] || { echo "FAIL: PROJ-1409 should match 2"; exit 1; }
[ "$(printf '%s' "$out" | jq -r '.[0].id')" = "dec-b" ] || { echo "FAIL: newest-first ordering"; exit 1; }

# topic substring, case-insensitive
[ "$(bash "$S" option a | jq 'length')" = "1" ] || { echo "FAIL: 'option a' should match 1"; exit 1; }
[ "$(bash "$S" OPTION | jq -r '.[0].id')" = "dec-a" ] || { echo "FAIL: case-insensitive topic"; exit 1; }
# substring over 'with'
[ "$(bash "$S" alice | jq -r '.[0].id')" = "dec-b" ] || { echo "FAIL: 'with' substring"; exit 1; }

# no match -> []
[ "$(bash "$S" nonexistent)" = "[]" ] || { echo "FAIL: no match should be []"; exit 1; }
echo "PASS: search-decisions"

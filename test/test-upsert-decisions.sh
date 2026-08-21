#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/upsert-decisions.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export MC_HOME="$tmp"
store="$tmp/decisions.json"
# two distinct decisions -> 2 entries
cat > "$tmp/d.json" <<'JSON'
[{"decision":"use option a","source_link":"https://s/x","date":"2026-06-23","with":"Grace","source_type":"slack_dm"},
 {"decision":"drop experimental_flag","work_item_id":"PROJ-1385","date":"2026-06-15"}]
JSON
bash "$S" "$tmp/d.json" >/dev/null
[ "$(jq 'length' "$store")" = "2" ] || { echo "FAIL: expected 2 entries"; exit 1; }
# re-add first, re-summarized text, same link -> still 2 (no dup)
echo '[{"decision":"settled on option a over option b","source_link":"https://s/x","date":"2026-06-23"}]' > "$tmp/d2.json"
bash "$S" "$tmp/d2.json" >/dev/null
[ "$(jq 'length' "$store")" = "2" ] || { echo "FAIL: re-summary must not duplicate"; exit 1; }
id="$(jq -r 'to_entries[]|select(.value.source_link=="https://s/x")|.key' "$store")"
# linear_issue write-back, then preserved when omitted
echo "[{\"decision\":\"use option a\",\"source_link\":\"https://s/x\",\"date\":\"2026-06-23\",\"linear_issue\":\"PROJ-1409\"}]" > "$tmp/d3.json"
bash "$S" "$tmp/d3.json" >/dev/null
[ "$(jq -r --arg id "$id" '.[$id].linear_issue' "$store")" = "PROJ-1409" ] || { echo "FAIL: linear_issue not set"; exit 1; }
echo '[{"decision":"use option a","source_link":"https://s/x","date":"2026-06-23"}]' > "$tmp/d4.json"
bash "$S" "$tmp/d4.json" >/dev/null
[ "$(jq -r --arg id "$id" '.[$id].linear_issue' "$store")" = "PROJ-1409" ] || { echo "FAIL: linear_issue not preserved"; exit 1; }
# empty rationale on a real decision -> stderr WARN (still stored)
echo '[{"decision":"a decision with no why","source_link":"https://s/z","date":"2026-06-24","rationale":""}]' > "$tmp/er.json"
bash "$S" "$tmp/er.json" 2>"$tmp/er.stderr" >/dev/null
grep -q "EMPTY rationale" "$tmp/er.stderr" || { echo "FAIL: empty rationale should warn"; exit 1; }
[ "$(jq 'length' "$store")" -ge 1 ] || { echo "FAIL: empty-rationale decision should still be stored"; exit 1; }
# a decision WITH rationale -> no warn
echo '[{"decision":"a sound decision","rationale":"because reasons","source_link":"https://s/w","date":"2026-06-24"}]' > "$tmp/ok.json"
bash "$S" "$tmp/ok.json" 2>"$tmp/ok.stderr" >/dev/null
grep -q "EMPTY rationale" "$tmp/ok.stderr" && { echo "FAIL: non-empty rationale must not warn"; exit 1; }
echo "PASS: upsert-decisions"

#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/upsert-asks.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export MC_HOME="$tmp"
store="$tmp/inbound-asks.json"
j(){ jq -rc "$1" "$store"; }
K='.["D123:1700000000.000100"]'
cat > "$tmp/a1.json" <<'JSON'
[{"channel_id":"D123","message_ts":"1700000000.000100","from":"Alice","gist":"review the lite email copy?","link":"https://slack/p1","source":"slack"}]
JSON
bash "$S" 2026-06-20 "$tmp/a1.json" >/dev/null
[ "$(j "$K.responded")" = "false" ] || { echo "FAIL: default responded"; exit 1; }
[ "$(j "$K.first_seen")" = "2026-06-20" ] || { echo "FAIL: first_seen"; exit 1; }
# re-upsert: flip responded; idempotent count; preserve gist; bump last_seen
echo '[{"channel_id":"D123","message_ts":"1700000000.000100","responded":true}]' > "$tmp/a2.json"
bash "$S" 2026-06-23 "$tmp/a2.json" >/dev/null
[ "$(jq 'length' "$store")" = "1" ] || { echo "FAIL: idempotent count"; exit 1; }
[ "$(j "$K.responded")" = "true" ] || { echo "FAIL: responded flip"; exit 1; }
[ "$(j "$K.gist")" = "review the lite email copy?" ] || { echo "FAIL: gist preserved"; exit 1; }
[ "$(j "$K.last_seen")" = "2026-06-23" ] || { echo "FAIL: last_seen bump"; exit 1; }
# explicit id (manual entry) honored
echo '[{"id":"manual:2026-06-23:call-with-dave","source":"manual","from":"Dave","gist":"sync option a scope"}]' > "$tmp/a3.json"
bash "$S" 2026-06-23 "$tmp/a3.json" >/dev/null
[ "$(jq -rc '.["manual:2026-06-23:call-with-dave"].source' "$store")" = "manual" ] || { echo "FAIL: explicit id"; exit 1; }
# linear_issue: set on re-upsert, preserved when omitted
echo '[{"channel_id":"D123","message_ts":"1700000000.000100","linear_issue":"PROJ-844"}]' > "$tmp/a4.json"
bash "$S" 2026-06-24 "$tmp/a4.json" >/dev/null
[ "$(j "$K.linear_issue")" = "PROJ-844" ] || { echo "FAIL: linear_issue not set"; exit 1; }
echo '[{"channel_id":"D123","message_ts":"1700000000.000100","responded":true}]' > "$tmp/a5.json"
bash "$S" 2026-06-24 "$tmp/a5.json" >/dev/null
[ "$(j "$K.linear_issue")" = "PROJ-844" ] || { echo "FAIL: linear_issue not preserved"; exit 1; }
[ "$(j "$K.responded")" = "true" ] || { echo "FAIL: responded should still flip alongside"; exit 1; }
# direction: outbound stored; default inbound; preserved on omit
echo '[{"channel_id":"D7","message_ts":"9.9","from":"me","gist":"confirm?","direction":"outbound"}]' > "$tmp/o1.json"
bash "$S" 2026-06-24 "$tmp/o1.json" >/dev/null
[ "$(j '.["D7:9.9"].direction')" = "outbound" ] || { echo "FAIL: direction not stored"; exit 1; }
[ "$(j "$K.direction")" = "inbound" ] || { echo "FAIL: existing ask should default inbound"; exit 1; }
echo '[{"channel_id":"D7","message_ts":"9.9","responded":true}]' > "$tmp/o2.json"
bash "$S" 2026-06-24 "$tmp/o2.json" >/dev/null
[ "$(j '.["D7:9.9"].direction')" = "outbound" ] || { echo "FAIL: direction not preserved"; exit 1; }
echo "PASS: upsert-asks"

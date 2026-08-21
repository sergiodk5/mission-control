#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/upsert-todos.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export MC_HOME="$tmp"
store="$tmp/todos.json"
j(){ jq -rc "$1" "$store"; }
K='.["todo:2026-06-20:write-release-notes"]'

cat > "$tmp/t1.json" <<'JSON'
[{"id":"todo:2026-06-20:write-release-notes","text":"Write release notes","context":"PROJ-844","source":"manual"}]
JSON

# CREATE: created_at set to day arg, done/promoted default false
bash "$S" 2026-06-20 "$tmp/t1.json" >/dev/null
[ "$(j "$K.created_at")" = "2026-06-20" ] || { echo "FAIL: created_at not set"; exit 1; }
[ "$(j "$K.done")" = "false" ] || { echo "FAIL: done default not false"; exit 1; }
[ "$(j "$K.promoted")" = "false" ] || { echo "FAIL: promoted default not false"; exit 1; }
[ "$(j "$K.text")" = "Write release notes" ] || { echo "FAIL: text not set"; exit 1; }
[ "$(j "$K.context")" = "PROJ-844" ] || { echo "FAIL: context not set"; exit 1; }

# UPDATE done:true -> flips
echo '[{"id":"todo:2026-06-20:write-release-notes","done":true}]' > "$tmp/t2.json"
bash "$S" 2026-06-23 "$tmp/t2.json" >/dev/null
[ "$(j "$K.done")" = "true" ] || { echo "FAIL: done did not flip to true"; exit 1; }

# UPDATE omitting text -> text preserved
echo '[{"id":"todo:2026-06-20:write-release-notes","done":true}]' > "$tmp/t3.json"
bash "$S" 2026-06-23 "$tmp/t3.json" >/dev/null
[ "$(j "$K.text")" = "Write release notes" ] || { echo "FAIL: text not preserved on empty update"; exit 1; }

# created_at NEVER changes on later-day re-upsert
[ "$(j "$K.created_at")" = "2026-06-20" ] || { echo "FAIL: created_at mutated on re-upsert"; exit 1; }

echo "PASS: upsert-todos"

#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/decision-id.sh"
id_of(){ printf '%s' "$1" | bash "$S"; }
# 1) THE guard: same source_link, re-summarized text -> SAME id (no dup)
a="$(id_of '{"decision":"use option a not option b","source_link":"https://slack/x","date":"2026-06-23"}')"
b="$(id_of '{"decision":"settled: option a over option b per grace","source_link":"https://slack/x","date":"2026-06-23"}')"
[ "$a" = "$b" ] || { echo "FAIL: same link must dedup regardless of gist text"; exit 1; }
# 2) different source_link -> different id
c="$(id_of '{"decision":"x","source_link":"https://slack/y","date":"2026-06-23"}')"
[ "$a" != "$c" ] || { echo "FAIL: different link must differ"; exit 1; }
# 3a) same work_item_id + SAME decision, DIFFERENT date -> SAME id (the dup-bug fix)
d=$(id_of '{"decision":"use option a not option b","work_item_id":"PROJ-1409","date":"2026-06-23"}')
e=$(id_of '{"decision":"use option a not option b","work_item_id":"PROJ-1409","date":"2026-06-24"}')
[ "$d" = "$e" ] || { echo "FAIL: same wi+decision, different date must dedup"; exit 1; }
# 3b) same work_item_id + DIFFERENT decision -> DIFFERENT id
f=$(id_of '{"decision":"drop experimental_flag flag","work_item_id":"PROJ-1409","date":"2026-06-23"}')
[ "$d" != "$f" ] || { echo "FAIL: different decision on same wi must differ"; exit 1; }
# 4) no link, no wi -> case-normalized slug+date is stable
f="$(id_of '{"decision":"Use option A instead of option B","date":"2026-06-23"}')"
g="$(id_of '{"decision":"use option a instead of option b","date":"2026-06-23"}')"
[ "$f" = "$g" ] || { echo "FAIL: slug must be case-normalized"; exit 1; }
# format
case "$a" in dec-*) ;; *) echo "FAIL: id format"; exit 1;; esac
echo "PASS: decision-id"

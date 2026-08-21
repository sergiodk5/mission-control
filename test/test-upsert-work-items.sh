#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/upsert-work-items.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export MC_HOME="$tmp"
store="$tmp/work-items.json"
j(){ jq -rc "$1" "$store"; }

# Day 1: create
cat > "$tmp/d1.json" <<'JSON'
[{"id":"PROJ-1333","title":"signup option a","repos":["service-b"],"branch":"feature/proj-1333","prs":[10807],"status":"in_progress","next_action":"merge application PR"}]
JSON
bash "$S" 2026-06-20 "$tmp/d1.json" >/dev/null
[ "$(j '.["PROJ-1333"].started_at')" = "2026-06-20" ] || { echo "FAIL: started_at"; exit 1; }
[ "$(j '.["PROJ-1333"].touched_on|length')" = "1" ]   || { echo "FAIL: touched_on len 1"; exit 1; }
[ "$(j '.["PROJ-1333"].status')" = "in_progress" ]    || { echo "FAIL: status"; exit 1; }
[ "$(j '.["PROJ-1333"].next_action')" = "merge application PR" ] || { echo "FAIL: next_action"; exit 1; }

# Day 2: touch + mark done
echo '[{"id":"PROJ-1333","prs":[10807],"status":"done"}]' > "$tmp/d2.json"
bash "$S" 2026-06-23 "$tmp/d2.json" >/dev/null
[ "$(j '.["PROJ-1333"].touched_on|length')" = "2" ] || { echo "FAIL: touched_on len 2"; exit 1; }
[ "$(j '.["PROJ-1333"].last_touched')" = "2026-06-23" ] || { echo "FAIL: last_touched"; exit 1; }
[ "$(j '.["PROJ-1333"].status')" = "done" ] || { echo "FAIL: status done"; exit 1; }
[ "$(j '.["PROJ-1333"].done_at')" = "2026-06-23" ] || { echo "FAIL: done_at"; exit 1; }
[ "$(j '.["PROJ-1333"].next_action')" = "merge application PR" ] || { echo "FAIL: next_action preserved"; exit 1; }

# Day 2 again: idempotent (no duplicate touched_on)
bash "$S" 2026-06-23 "$tmp/d2.json" >/dev/null
[ "$(j '.["PROJ-1333"].touched_on|length')" = "2" ] || { echo "FAIL: idempotency"; exit 1; }

# all_prs_merged: set true, then honor an explicit false on re-upsert
echo '[{"id":"PROJ-7","title":"merged-not-closed","status":"in_progress","all_prs_merged":true}]' > "$tmp/m1.json"
bash "$S" 2026-06-23 "$tmp/m1.json" >/dev/null
[ "$(j '.["PROJ-7"].all_prs_merged')" = "true" ] || { echo "FAIL: all_prs_merged not set"; exit 1; }
echo '[{"id":"PROJ-7","status":"in_progress","all_prs_merged":false}]' > "$tmp/m2.json"
bash "$S" 2026-06-24 "$tmp/m2.json" >/dev/null
[ "$(j '.["PROJ-7"].all_prs_merged')" = "false" ] || { echo "FAIL: explicit false not honored"; exit 1; }

# exit_criteria: set, then preserved on a re-upsert that omits it
echo '[{"id":"SEC-9","title":"x","status":"in_progress","exit_criteria":["test","report to #ch","handoff"]}]' > "$tmp/e1.json"
bash "$S" 2026-06-23 "$tmp/e1.json" >/dev/null
[ "$(j '.["SEC-9"].exit_criteria|length')" = "3" ] || { echo "FAIL: exit_criteria not set"; exit 1; }
echo '[{"id":"SEC-9","status":"in_progress"}]' > "$tmp/e2.json"
bash "$S" 2026-06-24 "$tmp/e2.json" >/dev/null
[ "$(j '.["SEC-9"].exit_criteria|length')" = "3" ] || { echo "FAIL: exit_criteria not preserved"; exit 1; }
# commits: stored on create
echo '[{"id":"FEAT-42","title":"add widget","status":"in_progress","commits":["feat: add widget","feat: add widget tests"]}]' > "$tmp/c1.json"
bash "$S" 2026-06-24 "$tmp/c1.json" >/dev/null
[ "$(j '.["FEAT-42"].commits|length')" = "2" ] || { echo "FAIL: commits not stored on create"; exit 1; }
[ "$(j '.["FEAT-42"].commits[0]')" = "feat: add widget" ] || { echo "FAIL: commits[0] wrong"; exit 1; }

# commits: union-merged (no dupes) on re-upsert
echo '[{"id":"FEAT-42","status":"in_progress","commits":["feat: add widget","feat: rename widget"]}]' > "$tmp/c2.json"
bash "$S" 2026-06-25 "$tmp/c2.json" >/dev/null
[ "$(j '.["FEAT-42"].commits|length')" = "3" ] || { echo "FAIL: commits union-merge wrong, expected 3 unique"; exit 1; }
echo "$(j '.["FEAT-42"].commits')" | grep -q "feat: rename widget" || { echo "FAIL: new commit missing after merge"; exit 1; }

# commits: create with no commits field → defaults to []
echo '[{"id":"FEAT-99","title":"no commits yet","status":"in_progress"}]' > "$tmp/c3.json"
bash "$S" 2026-06-24 "$tmp/c3.json" >/dev/null
[ "$(j '.["FEAT-99"].commits|length')" = "0" ] || { echo "FAIL: missing commits field should default to []"; exit 1; }

echo "PASS: upsert-work-items"

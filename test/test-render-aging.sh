#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/render-aging.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export MC_HOME="$tmp"
cat > "$tmp/work-items.json" <<'JSON'
{
  "A-1": {"id":"A-1","title":"fresh","repos":["service-a"],"started_at":"2026-06-22","last_touched":"2026-06-23","status":"in_progress","next_action":"merge"},
  "A-2": {"id":"A-2","title":"stale","repos":["service-b"],"started_at":"2026-06-17","last_touched":"2026-06-19","status":"in_progress","next_action":null},
  "A-3": {"id":"A-3","title":"finished","repos":["service-a"],"started_at":"2026-06-18","last_touched":"2026-06-20","status":"done","next_action":null},
  "A-4": {"id":"A-4","title":"all merged","repos":["service-a"],"started_at":"2026-06-21","last_touched":"2026-06-23","status":"in_progress","all_prs_merged":true,"next_action":null},
  "A-5": {"id":"A-5","title":"merged but exit-criteria","repos":["service-a"],"started_at":"2026-06-21","last_touched":"2026-06-23","status":"in_progress","all_prs_merged":true,"exit_criteria":["test on staging","report to #ch"],"next_action":null}
}
JSON
out="$(bash "$S" 2026-06-23)"
echo "$out" | grep -q "A-3" && { echo "FAIL: done item shown"; exit 1; }
echo "$out" | grep -q "all PRs merged — likely needs closing" || { echo "FAIL: all-PRs-merged nudge missing"; exit 1; }
echo "$out" | grep -q "remaining: test on staging, report to #ch" || { echo "FAIL: exit_criteria not rendered"; exit 1; }
# exit_criteria supersedes the generic nudge on A-5 (its line shows 'remaining:', not 'likely needs closing')
echo "$out" | grep "A-5" | grep -q "likely needs closing" && { echo "FAIL: generic nudge should be superseded by exit_criteria"; exit 1; }
echo "$out" | grep -q "A-1" || { echo "FAIL: open item A-1 missing"; exit 1; }
echo "$out" | grep -q "A-2" || { echo "FAIL: open item A-2 missing"; exit 1; }
echo "$out" | grep -q "touched today ✅" || { echo "FAIL: fresh not flagged today"; exit 1; }
echo "$out" | grep -q "⚠️ untouched 4d" || { echo "FAIL: stale staleness wrong"; exit 1; }
echo "$out" | grep -q "next: merge" || { echo "FAIL: next_action missing"; exit 1; }
# stalest first: A-2 (last_touched 06-19) must appear before A-1 (06-23)
[ "$(echo "$out" | grep -n 'A-2' | head -1 | cut -d: -f1)" -lt "$(echo "$out" | grep -n 'A-1' | head -1 | cut -d: -f1)" ] || { echo "FAIL: sort order"; exit 1; }
echo "PASS: render-aging"

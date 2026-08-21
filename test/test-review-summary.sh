#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/review-summary.sh"

# Fixture: 1 APPROVED, 1 CHANGES_REQUESTED, 1 COMMENTED (all on 2026-06-20),
# plus 1 APPROVED on 2026-06-25 that an earlier window must exclude.
fixture='[
  {"repo":"service-a","number":12089,"url":"https://gh/service-a/pull/12089","title":"consolidate crons","state":"APPROVED","submittedAt":"2026-06-20T10:00:00Z"},
  {"repo":"service-a","number":12088,"url":"https://gh/service-a/pull/12088","title":"bump oj","state":"CHANGES_REQUESTED","submittedAt":"2026-06-20T11:00:00Z"},
  {"repo":"service-b","number":4567,"url":"https://gh/service-b/pull/4567","title":"tweak copy","state":"COMMENTED","submittedAt":"2026-06-20T12:00:00Z"},
  {"repo":"service-a","number":12090,"url":"https://gh/service-a/pull/12090","title":"out of range","state":"APPROVED","submittedAt":"2026-06-25T09:00:00Z"}
]'

# 1. No date args: all 4 kept, category split correct.
out="$(printf '%s' "$fixture" | bash "$S")"
[ "$(printf '%s' "$out" | jq '.counts.total')" = "4" ]             || { echo "FAIL: total should be 4 with no filter"; exit 1; }
[ "$(printf '%s' "$out" | jq '.counts.approved')" = "2" ]          || { echo "FAIL: approved should be 2"; exit 1; }
[ "$(printf '%s' "$out" | jq '.counts.changes_requested')" = "1" ] || { echo "FAIL: changes_requested should be 1"; exit 1; }
[ "$(printf '%s' "$out" | jq '.counts.commented')" = "1" ]         || { echo "FAIL: commented should be 1"; exit 1; }
[ "$(printf '%s' "$out" | jq '.counts.other')" = "0" ]             || { echo "FAIL: other should be 0"; exit 1; }
# items sorted by submittedAt -> first is the earliest (12089)
[ "$(printf '%s' "$out" | jq '.items[0].number')" = "12089" ]      || { echo "FAIL: items not sorted by submittedAt"; exit 1; }

# 2. Date range excluding the 2026-06-25 item: total drops to 3.
out="$(printf '%s' "$fixture" | bash "$S" 2026-06-19 2026-06-21)"
[ "$(printf '%s' "$out" | jq '.counts.total')" = "3" ]    || { echo "FAIL: range should keep 3"; exit 1; }
[ "$(printf '%s' "$out" | jq '.counts.approved')" = "1" ] || { echo "FAIL: range approved should be 1"; exit 1; }

# 3. markdown contains the summary line and a #<number> bullet.
md="$(printf '%s' "$out" | jq -r '.markdown')"
printf '%s' "$md" | grep -q "Reviewed 3 PR(s):" || { echo "FAIL: markdown summary line missing"; exit 1; }
printf '%s' "$md" | grep -q "approved"          || { echo "FAIL: markdown should mention approved"; exit 1; }
printf '%s' "$md" | grep -q "#12089"            || { echo "FAIL: markdown should have #12089 bullet"; exit 1; }

# 4. Empty input array -> total 0 and the no-reviews message.
out="$(printf '%s' '[]' | bash "$S")"
[ "$(printf '%s' "$out" | jq '.counts.total')" = "0" ]                      || { echo "FAIL: empty input total should be 0"; exit 1; }
[ "$(printf '%s' "$out" | jq -r '.markdown')" = "_No PR reviews in range._" ] || { echo "FAIL: empty input markdown wrong"; exit 1; }

echo "PASS: review-summary"

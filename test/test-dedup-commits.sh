#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
DEDUP="$HERE/lib/dedup-commits.sh"

# Helper: pipe lines through dedup, capture output
run() {
  local seen="$1"
  shift
  printf '%s\n' "$@" | bash "$DEDUP" "$seen"
}

# 1. Two new subjects pass through; one already-seen subject is filtered
result=$(run '["feat: old","fix: boring"]' \
  "abc123	feat: new thing" \
  "def456	fix: boring" \
  "789012	chore: also new")
[ "$(echo "$result" | wc -l | tr -d ' ')" = "2" ] || { echo "FAIL: expected 2 lines, got: $result"; exit 1; }
echo "$result" | grep -q "abc123	feat: new thing"  || { echo "FAIL: first new commit missing"; exit 1; }
echo "$result" | grep -q "789012	chore: also new" || { echo "FAIL: second new commit missing"; exit 1; }
echo "$result" | grep -q "fix: boring" && { echo "FAIL: seen subject leaked through"; exit 1; } || true

# 2. Empty seen array: all lines pass through unchanged
result=$(run '[]' \
  "aaa111	feat: alpha" \
  "bbb222	fix: beta" \
  "ccc333	chore: gamma")
[ "$(echo "$result" | wc -l | tr -d ' ')" = "3" ] || { echo "FAIL: empty seen should pass all 3, got: $result"; exit 1; }

# 3. Subject with spaces and colons matches correctly
result=$(run '["fix: handle nil: edge case here"]' \
  "deadbe	fix: handle nil: edge case here" \
  "cafe01	feat: unrelated")
[ "$(echo "$result" | wc -l | tr -d ' ')" = "1" ] || { echo "FAIL: colon/space subject not deduped, got: $result"; exit 1; }
echo "$result" | grep -q "cafe01	feat: unrelated" || { echo "FAIL: unrelated commit missing"; exit 1; }
echo "$result" | grep -q "fix: handle nil" && { echo "FAIL: colon-subject leaked through"; exit 1; } || true

# 4. Default: no second arg → treated as empty seen (all pass through)
result=$(printf '%s\n' "sha1	feat: x" "sha2	fix: y" | bash "$DEDUP")
[ "$(echo "$result" | wc -l | tr -d ' ')" = "2" ] || { echo "FAIL: missing arg should default to [], got: $result"; exit 1; }

echo "PASS: dedup-commits"

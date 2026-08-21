#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/extract-session.sh"
FIX="$HERE/test/fixtures/tooling-session.jsonl"

out="$(bash "$S" "$FIX")"
check() { local got; got="$(echo "$out" | jq -rc "$2")"; [ "$got" = "$3" ] || { echo "FAIL: $1 — expected [$3] got [$got]"; exit 1; }; }

# cwd=/Users/test/Code/service-a, edits under ~/.claude/skills AND a SIBLING dir service-a-other.
# Neither is under the repo → is_tooling must be true. The sibling-dir edit guards the
# path-prefix bug (startswith must use repo_path + "/" so "service-a-other" != under "service-a").
check is_tooling   '.is_tooling'            'true'
check edited_count '.edited_paths | length' '2'
echo "PASS: extract-tooling"

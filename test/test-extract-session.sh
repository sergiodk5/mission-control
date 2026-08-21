#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT="$HERE/lib/extract-session.sh"
FIX="$HERE/test/fixtures/sample-session.jsonl"

out="$(bash "$SCRIPT" "$FIX")"
echo "$out" | jq -e . >/dev/null || { echo "FAIL: output is not valid JSON"; exit 1; }

check() { # field jq-expr expected
  local got; got="$(echo "$out" | jq -rc "$2")"
  [ "$got" = "$3" ] || { echo "FAIL: $1 — expected [$3] got [$got]"; exit 1; }
}

check session_id   '.session_id'        'test-sess-1'
check repo_path     '.repo_path'         '/Users/test/Code/service-a'
check branch        '.branch'            'feat/proj-1431-test'
check objective     '.objective'         'Fix the record deletion bug in PROJ-1431'
check obj_skips_noise '(.objective | test("command-name|tool_result")) | not' 'true'
check final_summary '.final_summary'     'Opened PR #11966 and committed the fix.'
check pr_number     '.pr_links[0].number' '11966'
check pr_count      '.pr_links | length'  '1'
check commit_count  '.git_commits | length' '1'
check has_skill     '.skills | index("committing-and-pushing") != null' 'true'
check write_count   '.tools.Write'       '1'
check high_signal   '.high_signal'       'true'
check edited_count  '.edited_paths | length' '1'
check edited_path   '.edited_paths[0]'   '/Users/test/Code/service-a/app/x.rb'
check not_tooling   '.is_tooling'        'false'
echo "PASS: extract-session"

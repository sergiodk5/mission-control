#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/promote-payload.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export MC_HOME="$tmp"

cat > "$tmp/inbound-asks.json" <<'JSON'
{
 "D1:1": {"id":"D1:1","from":"Alice","gist":"review the Lite email copy","asked_at":"2026-06-23","link":"https://slack/dm","channel_id":"D1","responded":false,"done":false},
 "C9:9": {"id":"C9:9","from":"Carol","gist":"check the gate","asked_at":"2026-06-23","link":"https://slack/ch","channel_id":"C9","responded":false,"done":false},
 "C1:1": {"id":"C1:1","from":"Frank","gist":"Hey, could you pls review californium#338?","asked_at":"2026-06-24","link":"https://slack/ch2","channel_id":"C1","responded":false,"done":false},
 "C2:2": {"id":"C2:2","from":"Bob","gist":"can you confirm the Q3 budget?","asked_at":"2026-06-24","link":"https://slack/ch3","channel_id":"C2","responded":false,"done":false},
 "C3:3": {"id":"C3:3","from":"Alice","gist":"can you take a look at github.com/org/repo/pull/5?","asked_at":"2026-06-24","link":"https://slack/ch4","channel_id":"C3","responded":false,"done":false}
}
JSON
cat > "$tmp/decisions.json" <<'JSON'
{
 "dec-a": {"id":"dec-a","decision":"use option A not option B","rationale":"agreed on call","with":"Grace","date":"2026-06-15","source_link":"https://slack/dm-x","source_type":"slack_dm"},
 "dec-b": {"id":"dec-b","decision":"gate behind flag","rationale":"","with":"Alice","date":"2026-06-20","source_link":"https://linear/PROJ-1","source_type":"linear"}
}
JSON

# DM ask: title_raw=gist, provenance with name+date, NO link line (DM)
dm="$(bash "$S" asks "D1:1")"
[ "$(printf '%s' "$dm" | jq -r '.kind')" = "ask" ] || { echo "FAIL: kind ask"; exit 1; }
[ "$(printf '%s' "$dm" | jq -r '.title_raw')" = "review the Lite email copy" ] || { echo "FAIL: ask title_raw"; exit 1; }
printf '%s' "$dm" | jq -r '.description' | grep -q "discussion with Alice, 2026-06-23" || { echo "FAIL: ask provenance"; exit 1; }
printf '%s' "$dm" | jq -r '.description' | grep -q "Link:" && { echo "FAIL: DM ask must NOT include link"; exit 1; }

# channel ask: DOES include link
ch="$(bash "$S" asks "C9:9")"
printf '%s' "$ch" | jq -r '.description' | grep -q "Link: https://slack/ch" || { echo "FAIL: channel ask should include link"; exit 1; }

# slack_dm decision: no link; linear decision: link
dd="$(bash "$S" decisions "dec-a")"
[ "$(printf '%s' "$dd" | jq -r '.kind')" = "decision" ] || { echo "FAIL: kind decision"; exit 1; }
printf '%s' "$dd" | jq -r '.description' | grep -q "Link:" && { echo "FAIL: slack_dm decision must NOT include link"; exit 1; }
printf '%s' "$dd" | jq -r '.description' | grep -q "Rationale: agreed on call" || { echo "FAIL: dec-a rationale line missing"; exit 1; }
db="$(bash "$S" decisions "dec-b")"
printf '%s' "$db" | jq -r '.description' | grep -q "Link: https://linear/PROJ-1" || { echo "FAIL: linear decision should include link"; exit 1; }
printf '%s' "$db" | jq -r '.description' | grep -q "Rationale:" && { echo "FAIL: empty rationale must be omitted"; exit 1; }

# is_review_request: PR/issue-number ask -> true
rv="$(bash "$S" asks "C1:1")"
[ "$(printf '%s' "$rv" | jq -r '.is_review_request')" = "true" ] || { echo "FAIL: PR review ask should be is_review_request=true"; exit 1; }

# is_review_request: budget question -> false
bq="$(bash "$S" asks "C2:2")"
[ "$(printf '%s' "$bq" | jq -r '.is_review_request')" = "false" ] || { echo "FAIL: budget ask should be is_review_request=false"; exit 1; }

# is_review_request: bare PR URL (no word "review") -> true
pu="$(bash "$S" asks "C3:3")"
[ "$(printf '%s' "$pu" | jq -r '.is_review_request')" = "true" ] || { echo "FAIL: bare PR URL ask should be is_review_request=true"; exit 1; }

# is_review_request: normal decision -> false
[ "$(printf '%s' "$dd" | jq -r '.is_review_request')" = "false" ] || { echo "FAIL: normal decision should be is_review_request=false"; exit 1; }

# unknown id -> {}
[ "$(bash "$S" asks "nope:0")" = "{}" ] || { echo "FAIL: unknown id should be {}"; exit 1; }

cat > "$tmp/todos.json" <<'JSON'
{
 "td-a": {"id":"td-a","text":"refactor the config loader","created_at":"2026-06-24","context":"lib/config.sh","done":false,"promoted":false,"linear_issue":null,"work_item_id":null,"source":"manual"},
 "td-b": {"id":"td-b","text":"review github.com/org/repo/pull/7","created_at":"2026-06-24","context":"","done":false,"promoted":false,"linear_issue":null,"work_item_id":null,"source":"manual"}
}
JSON

# plain todo: kind=todo, title_raw=text, not a review, description has To-do: and Context:
ta="$(bash "$S" todos "td-a")"
[ "$(printf '%s' "$ta" | jq -r '.kind')" = "todo" ] || { echo "FAIL: kind todo"; exit 1; }
[ "$(printf '%s' "$ta" | jq -r '.title_raw')" = "refactor the config loader" ] || { echo "FAIL: todo title_raw"; exit 1; }
[ "$(printf '%s' "$ta" | jq -r '.is_review_request')" = "false" ] || { echo "FAIL: plain todo should be is_review_request=false"; exit 1; }
printf '%s' "$ta" | jq -r '.description' | grep -q "To-do: refactor the config loader" || { echo "FAIL: todo description missing To-do line"; exit 1; }
printf '%s' "$ta" | jq -r '.description' | grep -q "Context: lib/config.sh" || { echo "FAIL: todo description missing Context line"; exit 1; }

# review-shaped todo -> is_review_request=true
tb="$(bash "$S" todos "td-b")"
[ "$(printf '%s' "$tb" | jq -r '.is_review_request')" = "true" ] || { echo "FAIL: review-shaped todo should be is_review_request=true"; exit 1; }

# unknown todo id -> {}
[ "$(bash "$S" todos "nope-0")" = "{}" ] || { echo "FAIL: unknown todo id should be {}"; exit 1; }

echo "PASS: promote-payload"

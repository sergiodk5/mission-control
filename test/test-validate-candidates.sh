#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/validate-candidates.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

# well-formed array -> passes through unchanged (exit 0)
valid='[{"channel_id":"D1","message_ts":"100.000100","ask_text":"can you review?","ask_from":"Alice","ask_from_id":"UALICE","messages":[{"ts":"100.000100","user_id":"UALICE","text":"can you review?"}]}]'
out="$(printf '%s' "$valid" | bash "$S")" || { echo "FAIL: valid input should pass (exit 0)"; exit 1; }
[ "$(printf '%s' "$out" | jq -S .)" = "$(printf '%s' "$valid" | jq -S .)" ] || { echo "FAIL: valid input must pass through unchanged"; exit 1; }

# accepts a file arg too; numeric message_ts + omitted (optional) messages are fine
printf '%s' '[{"channel_id":"C1","message_ts":1700000000.5,"ask_text":"please review","ask_from":"Bob","ask_from_id":"UBOB"}]' > "$tmp/ok.json"
bash "$S" "$tmp/ok.json" >/dev/null || { echo "FAIL: numeric ts + no messages should pass"; exit 1; }

# missing message_ts -> non-zero, error names message_ts
if printf '%s' '[{"channel_id":"D1","ask_text":"x?","ask_from_id":"UALICE"}]' | bash "$S" >/dev/null 2>"$tmp/e1"; then
  echo "FAIL: missing message_ts should exit non-zero"; exit 1; fi
grep -q "message_ts" "$tmp/e1" || { echo "FAIL: error should name message_ts (got: $(cat "$tmp/e1"))"; exit 1; }

# wrong-typed messages (string, not array) -> non-zero, error names messages
if printf '%s' '[{"channel_id":"D1","message_ts":"100.1","ask_text":"x?","ask_from_id":"UALICE","messages":"nope"}]' | bash "$S" >/dev/null 2>"$tmp/e2"; then
  echo "FAIL: wrong messages type should exit non-zero"; exit 1; fi
grep -q "messages" "$tmp/e2" || { echo "FAIL: error should name messages (got: $(cat "$tmp/e2"))"; exit 1; }

# non-numeric message_ts -> non-zero (detector does message_ts|tonumber)
if printf '%s' '[{"channel_id":"D1","message_ts":"abc","ask_text":"x?","ask_from_id":"UALICE"}]' | bash "$S" >/dev/null 2>"$tmp/e3"; then
  echo "FAIL: non-numeric message_ts should exit non-zero"; exit 1; fi
grep -q "message_ts" "$tmp/e3" || { echo "FAIL: error should name message_ts on bad ts"; exit 1; }

# non-array top-level -> non-zero
if printf '%s' '{}' | bash "$S" >/dev/null 2>"$tmp/e4"; then echo "FAIL: non-array should exit non-zero"; exit 1; fi

# invalid JSON -> non-zero
if printf '%s' 'not json' | bash "$S" >/dev/null 2>"$tmp/e5"; then echo "FAIL: invalid JSON should exit non-zero"; exit 1; fi

# the committed golden candidates validate (the contract reference)
bash "$S" "$HERE/test/fixtures/slack-detailed-candidates.json" >/dev/null || { echo "FAIL: golden candidates fixture must validate"; exit 1; }

echo "PASS: validate-candidates"

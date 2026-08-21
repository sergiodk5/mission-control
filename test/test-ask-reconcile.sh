#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
DETECT="$HERE/lib/detect-open-loops.sh"
UPSERT="$HERE/lib/upsert-asks.sh"
RENDER="$HERE/lib/render-asks.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export MC_HOME="$tmp"
ME="UME"

# ---------------------------------------------------------------------------
# Case 1: Reconcile-close (the Frank bug)
# Seed an OPEN ask (day 2026-06-23), then run detector on day 2026-06-24 with
# my_ack_reaction:true → upsert → assert responded:true AND render silent.
# ---------------------------------------------------------------------------
store="$tmp/inbound-asks.json"
# Seed open ask
printf '%s' '[{"channel_id":"D9","message_ts":"100.1","from":"Frank","gist":"could you pls review californium#338?","asked_at":"2026-06-23","responded":false}]' > "$tmp/seed1.json"
bash "$UPSERT" 2026-06-23 "$tmp/seed1.json" >/dev/null
[ "$(jq -rc '.["D9:100.1"].responded' "$store")" = "false" ] || { echo "FAIL [1a]: seeded ask should be responded:false"; exit 1; }

# Detector candidate: same channel_id/message_ts, my_ack_reaction:true, ask_text passes is_ask
cat > "$tmp/threads1.json" <<'JSON'
[{
  "channel_id": "D9",
  "message_ts": "100.1",
  "ask_from": "Frank",
  "ask_from_id": "UFRANK",
  "ask_text": "could you pls review californium#338?",
  "link": null,
  "my_ack_reaction": true,
  "messages": [
    {"ts": "100.1", "user_id": "UFRANK", "text": "could you pls review californium#338?"}
  ]
}]
JSON
bash "$DETECT" "$tmp/threads1.json" "$ME" > "$tmp/out1.json"
# Detector should emit responded:true (ack)
[ "$(jq -rc '.[0].responded' "$tmp/out1.json")" = "true" ] || { echo "FAIL [1b]: detector should emit responded:true for acked ask"; exit 1; }

# Upsert into store on day 2026-06-24
bash "$UPSERT" 2026-06-24 "$tmp/out1.json" >/dev/null
[ "$(jq -rc '.["D9:100.1"].responded' "$store")" = "true" ] || { echo "FAIL [1c]: stored ask should now be responded:true after reconcile"; exit 1; }

# Render should no longer list Frank
render1="$(bash "$RENDER" 2026-06-24)"
printf '%s' "$render1" | grep -qi "frank" && { echo "FAIL [1d]: render should not list Frank after reconcile-close (got: $render1)"; exit 1; }
[ "$render1" = "_No open asks._" ] || { echo "FAIL [1e]: render should be empty after reconcile-close (got: $render1)"; exit 1; }

# ---------------------------------------------------------------------------
# Case 2: done-stickiness
# Seed an open ask; mark it done:true; confirm it vanishes; then re-run the
# detector with responded:false for the SAME ask → upsert → assert STILL gone.
# ---------------------------------------------------------------------------

# Reset store
rm -f "$store"; echo '{}' > "$store"
printf '%s' '[{"channel_id":"D9","message_ts":"200.2","from":"Alice","gist":"could you review the lite email copy?","asked_at":"2026-06-23","responded":false}]' > "$tmp/seed2.json"
bash "$UPSERT" 2026-06-23 "$tmp/seed2.json" >/dev/null
DONE_ID="D9:200.2"

# Mark done:true
printf '%s' '[{"id":"D9:200.2","done":true}]' > "$tmp/done2.json"
bash "$UPSERT" 2026-06-23 "$tmp/done2.json" >/dev/null
[ "$(jq -rc '.["D9:200.2"].done' "$store")" = "true" ] || { echo "FAIL [2a]: done flag should be true"; exit 1; }

render2a="$(bash "$RENDER" 2026-06-23)"
printf '%s' "$render2a" | grep -qi "alice" && { echo "FAIL [2b]: done ask should not appear in render"; exit 1; }

# Detector re-scans the SAME ask with NO reply (responded:false)
cat > "$tmp/threads2.json" <<'JSON'
[{
  "channel_id": "D9",
  "message_ts": "200.2",
  "ask_from": "Alice",
  "ask_from_id": "UALICE",
  "ask_text": "could you review the lite email copy?",
  "link": null,
  "messages": [
    {"ts": "200.2", "user_id": "UALICE", "text": "could you review the lite email copy?"}
  ]
}]
JSON
bash "$DETECT" "$tmp/threads2.json" "$ME" > "$tmp/out2.json"
[ "$(jq -rc '.[0].responded' "$tmp/out2.json")" = "false" ] || { echo "FAIL [2c]: unanswered ask should be responded:false from detector"; exit 1; }

# Upsert the re-scan result (responded:false) into the store
bash "$UPSERT" 2026-06-24 "$tmp/out2.json" >/dev/null
# done must survive the responded:false re-upsert
[ "$(jq -rc '.["D9:200.2"].done' "$store")" = "true" ] || { echo "FAIL [2d]: done:true must survive a responded:false re-upsert"; exit 1; }

# Render should STILL not show Alice — done:true hides regardless of responded
render2b="$(bash "$RENDER" 2026-06-24)"
printf '%s' "$render2b" | grep -qi "alice" && { echo "FAIL [2e]: done ask must stay hidden after responded:false re-scan (got: $render2b)"; exit 1; }

echo "PASS: ask-reconcile"

#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/detect-open-loops.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
# Hermetic: empty MC_HOME (no config.json) -> config.sh returns built-in
# default ignored_senders (["automation-bot","integration","daily update","reminder","digest"]).
export MC_HOME="$tmp"
ME="UME"
cat > "$tmp/threads.json" <<'JSON'
[
 {"channel_id":"D1","message_ts":"100.000100","ask_from":"Alice","ask_from_id":"UALICE","ask_text":"can you review the copy?","link":"l1",
  "messages":[{"ts":"100.000100","user_id":"UALICE","text":"can you review the copy?"}]},
 {"channel_id":"D2","message_ts":"200.000100","ask_from":"Bob","ask_from_id":"UBOB","ask_text":"please check the gate","link":"l2",
  "messages":[{"ts":"200.000100","user_id":"UBOB","text":"please check the gate"},
              {"ts":"200.000200","user_id":"UME","text":"done, looks good"}]},
 {"channel_id":"C3","message_ts":"300.000100","ask_from":"Carol","ask_from_id":"UCAROL","ask_text":"heads up, deploy is done","link":"l3",
  "messages":[{"ts":"300.000100","user_id":"UCAROL","text":"heads up, deploy is done"}]},
 {"channel_id":"D4","message_ts":"400.000100","ask_from":"Me","ask_from_id":"UME","ask_text":"can someone confirm?","link":"l4",
  "messages":[{"ts":"400.000100","user_id":"UME","text":"can someone confirm?"}]},
 {"channel_id":"B1","message_ts":"600.000100","ask_from":"automation-bot-integration","ask_from_id":"B08N8NID","ask_text":"Your daily update is ready. Could you please verify?","link":"l6",
  "messages":[{"ts":"600.000100","user_id":"B08N8NID","text":"Your daily update is ready. Could you please verify?"}]},
 {"channel_id":"R1","message_ts":"900.000100","ask_from":"Frank","ask_from_id":"UFRANK","ask_text":"could you review californium#338?","link":"l9","my_ack_reaction":true,
  "messages":[{"ts":"900.000100","user_id":"UFRANK","text":"could you review californium#338?"}]},
 {"channel_id":"BNT1","message_ts":"950.000100","ask_from":"Dave","ask_from_id":"UDAVE","ask_text":"…would kill most work heavy skills","link":"l10",
  "messages":[{"ts":"950.000100","user_id":"UDAVE","text":"…would kill most work heavy skills"}]}
]
JSON
out="$(bash "$S" "$tmp/threads.json" "$ME")"
# OPEN (responded:false) is only D1 (genuinely unanswered)
open_ids="$(printf '%s' "$out" | jq -rc '[.[]|select(.responded==false)|.channel_id]|sort|join(",")')"
[ "$open_ids" = "D1" ] || { echo "FAIL: only D1 should be open, got [$open_ids]"; exit 1; }
# replied (D2) and acked (R1) are EMITTED with responded:true (so upsert closes the stored ask)
[ "$(printf '%s' "$out" | jq -rc 'map(select(.channel_id=="D2"))[0].responded')" = "true" ] || { echo "FAIL: replied D2 should be responded:true"; exit 1; }
[ "$(printf '%s' "$out" | jq -rc 'map(select(.channel_id=="R1"))[0].responded')" = "true" ] || { echo "FAIL: acked R1 should be responded:true"; exit 1; }
# non-asks (C3 FYI, D4 mine) and the ignored bot (B1) are still dropped entirely
[ "$(printf '%s' "$out" | jq -rc '[.[].channel_id] | map(select(.=="C3" or .=="D4" or .=="B1")) | length')" = "0" ] || { echo "FAIL: a non-ask/bot leaked into output"; exit 1; }
printf '%s' "$out" | grep -q "automation-bot-integration" && { echo "FAIL: ignored bot sender leaked"; exit 1; }
# #5.4: mid-sentence banter ("…would kill most work heavy skills") must NOT match — "would" is
# not sentence-initial and there's no "?", so the tightened is_ask drops it (the real false-positive).
[ "$(printf '%s' "$out" | jq -rc '[.[].channel_id] | map(select(.=="BNT1")) | length')" = "0" ] || { echo "FAIL: mid-sentence 'would' banter (BNT1) false-flagged as an ask"; exit 1; }

# no my_ack_reaction field on this thread -> stays open (the ack-reaction fix only closes when my_ack_reaction:true)
cat > "$tmp/react.json" <<'JSON'
[{"channel_id":"D5","message_ts":"500.000100","ask_from":"Alice","ask_from_id":"UALICE","ask_text":"can you confirm?","link":"l5",
  "messages":[{"ts":"500.000100","user_id":"UALICE","text":"can you confirm?"}]}]
JSON
r="$(bash "$S" "$tmp/react.json" "$ME")"
[ "$(printf '%s' "$r" | jq 'length')" = "1" ] || { echo "FAIL: open ask should be emitted"; exit 1; }
[ "$(printf '%s' "$r" | jq -rc '.[0].responded')" = "false" ] || { echo "FAIL: unanswered ask should be responded:false"; exit 1; }

# config-override path + exact user_id match: a custom ignored id from config.json
cfg="$(mktemp -d)"
echo '{"ignored_senders":["BOTID123"]}' > "$cfg/config.json"
cat > "$tmp/idbot.json" <<'JSON'
[
 {"channel_id":"K1","message_ts":"700.000100","ask_from":"Alice","ask_from_id":"UALICE","ask_text":"can you review?","link":"l7",
  "messages":[{"ts":"700.000100","user_id":"UALICE","text":"can you review?"}]},
 {"channel_id":"BB","message_ts":"800.000100","ask_from":"Random Integration","ask_from_id":"BOTID123","ask_text":"please approve?","link":"l8",
  "messages":[{"ts":"800.000100","user_id":"BOTID123","text":"please approve?"}]}
]
JSON
idout="$(MC_HOME="$cfg" bash "$S" "$tmp/idbot.json" "$ME")"
idids="$(printf '%s' "$idout" | jq -rc '[.[]|select(.responded==false)|.channel_id]|sort|join(",")')"
rm -rf "$cfg"
[ "$idids" = "K1" ] || { echo "FAIL: expected only K1 (BB dropped by exact id), got [$idids]"; exit 1; }

# --- #26 ignored_channels: a genuine ask in a muted channel is dropped (by id or name) ---
chcfg="$(mktemp -d)"
echo '{"ignored_channels":["C0NOISE","#random"]}' > "$chcfg/config.json"
cat > "$tmp/chan.json" <<'JSON'
[
 {"channel_id":"CKEEP","message_ts":"100.1","ask_from":"Alice","ask_from_id":"UALICE","ask_text":"can you review?","link":"k1",
  "messages":[{"ts":"100.1","user_id":"UALICE","text":"can you review?"}]},
 {"channel_id":"C0NOISE","message_ts":"200.1","ask_from":"Bob","ask_from_id":"UBOB","ask_text":"can you check this?","link":"k2",
  "messages":[{"ts":"200.1","user_id":"UBOB","text":"can you check this?"}]},
 {"channel_id":"CXYZ","channel_name":"#random","message_ts":"300.1","ask_from":"Carol","ask_from_id":"UCAROL","ask_text":"please look?","link":"k3",
  "messages":[{"ts":"300.1","user_id":"UCAROL","text":"please look?"}]}
]
JSON
chout="$(MC_HOME="$chcfg" bash "$S" "$tmp/chan.json" "$ME")"
rm -rf "$chcfg"
chids="$(printf '%s' "$chout" | jq -rc '[.[].channel_id]|sort|join(",")')"
[ "$chids" = "CKEEP" ] || { echo "FAIL: ignored_channels should drop C0NOISE (by id) and CXYZ (#random by name), got [$chids]"; exit 1; }

# --- #14 outbound (direction:outbound) ---
cat > "$tmp/out.json" <<'JSON'
[
 {"channel_id":"D7","message_ts":"100.1","ask_from":"me","ask_from_id":"UME","direction":"outbound","ask_text":"can you confirm the gate by EOD?",
  "messages":[{"ts":"100.1","user_id":"UME","text":"can you confirm the gate by EOD?"}]},
 {"channel_id":"D8","message_ts":"200.1","ask_from":"me","ask_from_id":"UME","direction":"outbound","ask_text":"could you review my PR?",
  "messages":[{"ts":"200.1","user_id":"UME","text":"could you review my PR?"},{"ts":"200.2","user_id":"UOTHER","text":"sure, done"}]},
 {"channel_id":"D9","message_ts":"300.1","ask_from":"me","ask_from_id":"UME","direction":"outbound","ask_text":"please approve when you can?","counterpart_ack_reaction":true,
  "messages":[{"ts":"300.1","user_id":"UME","text":"please approve when you can?"}]}
]
JSON
o="$(bash "$S" "$tmp/out.json" "$ME")"
# D7: my msg is last, no other reply, no counterpart ack -> OPEN (responded:false), and NOT self-dropped (outbound)
[ "$(printf '%s' "$o" | jq -rc 'map(select(.channel_id=="D7"))[0] | "\(.direction):\(.responded)"')" = "outbound:false" ] || { echo "FAIL: outbound unanswered should be open"; exit 1; }
# D8: someone else replied after my ask -> responded:true
[ "$(printf '%s' "$o" | jq -rc 'map(select(.channel_id=="D8"))[0].responded')" = "true" ] || { echo "FAIL: outbound w/ other-party reply should be responded"; exit 1; }
# D9: counterpart acked -> responded:true
[ "$(printf '%s' "$o" | jq -rc 'map(select(.channel_id=="D9"))[0].responded')" = "true" ] || { echo "FAIL: outbound w/ counterpart ack should be responded"; exit 1; }

# --- #5.4 localization: config-driven ask_words ---
cat > "$tmp/de.json" <<'JSON'
[{"channel_id":"DE1","message_ts":"110.1","ask_from":"Bob","ask_from_id":"UBOB","ask_text":"kannst du das reviewen",
  "messages":[{"ts":"110.1","user_id":"UBOB","text":"kannst du das reviewen"}]}]
JSON
# With the English DEFAULT ask_words, a German ask lacking "?" must NOT match (drops).
dedef="$(bash "$S" "$tmp/de.json" "$ME")"
[ "$(printf '%s' "$dedef" | jq 'length')" = "0" ] || { echo "FAIL: German ask must NOT match under English default ask_words"; exit 1; }
# With a localized ask_words (config.json adds German verbs), the same ask matches (sentence-initial 'kannst').
gcfg="$(mktemp -d)"
echo '{"ask_words":["can","could","would","please","pls","plz","need","kindly","kannst","könntest","bitte"]}' > "$gcfg/config.json"
deout="$(MC_HOME="$gcfg" bash "$S" "$tmp/de.json" "$ME")"
rm -rf "$gcfg"
[ "$(printf '%s' "$deout" | jq -rc '[.[]|select(.responded==false)|.channel_id]|join(",")')" = "DE1" ] || { echo "FAIL: German ask should match once ask_words is localized"; exit 1; }

echo "PASS: detect-open-loops"

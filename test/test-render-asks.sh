#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/render-asks.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export MC_HOME="$tmp"
store="$tmp/inbound-asks.json"
seed(){ printf '%s' "$1" > "$store"; }

# Verified weekdays: 2026-06-19 Fri, 20 Sat, 21 Sun, 22 Mon, 23 Tue, 24 Wed.
# Staleness rule: ⚠️ when ≥1 working day has elapsed AFTER asked_at, up to AND
# INCLUDING the rundown day (count weekdays in the interval (asked_at, day]).

# empty store (file absent) -> graceful
rm -f "$store"
[ "$(bash "$S" 2026-06-23)" = "_No open asks._" ] || { echo "FAIL: missing store"; exit 1; }

# main seed: Alice Fri open + Bob responded + Dave done + Carol same-day(Tue)
seed '{
 "D1:1":{"id":"D1:1","from":"Alice","gist":"review lite email copy","asked_at":"2026-06-19","link":"https://slack/p1","responded":false,"done":false},
 "D2:2":{"id":"D2:2","from":"Bob","gist":"already answered","asked_at":"2026-06-19","link":null,"responded":true,"done":false},
 "D3:3":{"id":"D3:3","from":"Dave","gist":"finished one","asked_at":"2026-06-19","link":null,"responded":false,"done":true},
 "D4:4":{"id":"D4:4","from":"Carol","gist":"just asked","asked_at":"2026-06-23","link":null,"responded":false,"done":false}
}'

# KEY CASE: Fri(19) ask viewed Mon(22) -> 1 working day elapsed -> WARN
mon="$(bash "$S" 2026-06-22)"
printf '%s' "$mon" | grep -q "Alice.*⚠️" || { echo "FAIL: Fri ask must WARN on Mon (1 working day)"; exit 1; }
printf '%s' "$mon" | grep -q "https://slack/p1" || { echo "FAIL: link not rendered"; exit 1; }
# excluded: responded + done asks never appear
printf '%s' "$mon" | grep -q "already answered" && { echo "FAIL: responded ask shown"; exit 1; }
printf '%s' "$mon" | grep -q "finished one" && { echo "FAIL: done ask shown"; exit 1; }

# Fri(19) viewed Tue(23) -> WARN; Carol same-day(Tue) listed 'today', no warn
tue="$(bash "$S" 2026-06-23)"
printf '%s' "$tue" | grep -q "Alice.*⚠️" || { echo "FAIL: Fri ask should warn on Tue"; exit 1; }
printf '%s' "$tue" | grep -q "Carol.*today" || { echo "FAIL: same-day ask not 'today'"; exit 1; }
printf '%s' "$tue" | grep -q "Carol.*⚠️" && { echo "FAIL: same-day ask must not warn"; exit 1; }

# Fri(19) ask viewed Sun(21) -> weekend only, 0 working days -> NO warn (still listed)
seed '{"W:1":{"id":"W:1","from":"Wknd","gist":"weekend ask","asked_at":"2026-06-19","link":null,"responded":false,"done":false}}'
sun="$(bash "$S" 2026-06-21)"
printf '%s' "$sun" | grep -q "Wknd" || { echo "FAIL: weekend ask should still be listed"; exit 1; }
printf '%s' "$sun" | grep -q "⚠️" && { echo "FAIL: Fri ask must NOT warn on Sun (0 working days)"; exit 1; }

# Mon(22) ask viewed Tue(23) -> 1 working day -> WARN
seed '{"M1:1":{"id":"M1:1","from":"Mona","gist":"check gate","asked_at":"2026-06-22","link":null,"responded":false,"done":false}}'
printf '%s' "$(bash "$S" 2026-06-23)" | grep -q "Mona.*⚠️" || { echo "FAIL: Mon ask should warn on Tue (1 working day)"; exit 1; }

# same-day -> listed 'today', NO warn
seed '{"S:1":{"id":"S:1","from":"Sam","gist":"now","asked_at":"2026-06-23","link":null,"responded":false,"done":false}}'
sd="$(bash "$S" 2026-06-23)"
printf '%s' "$sd" | grep -q "Sam.*today" || { echo "FAIL: same-day not 'today'"; exit 1; }
printf '%s' "$sd" | grep -q "⚠️" && { echo "FAIL: same-day must not warn"; exit 1; }

# all-closed store -> graceful empty
seed '{"X:1":{"id":"X:1","from":"Z","gist":"x","asked_at":"2026-06-19","responded":true,"done":false}}'
[ "$(bash "$S" 2026-06-23)" = "_No open asks._" ] || { echo "FAIL: all-closed should be empty"; exit 1; }

# promoted ask: open, with linear_issue → shows "→ tracked in"
seed '{"P1:1":{"id":"P1:1","from":"Alice","gist":"review copy","asked_at":"2026-06-23","link":null,"responded":false,"done":false,"linear_issue":"PROJ-844"}}'
prom="$(bash "$S" 2026-06-23)"
printf '%s' "$prom" | grep -q "→ tracked in PROJ-844" || { echo "FAIL: promoted ask should show tracked marker"; exit 1; }

# #14 outbound: 👉 framing, filtered by direction
seed '{"O1:1":{"id":"O1:1","from":"Erin","gist":"confirm the gate","asked_at":"2026-06-19","direction":"outbound","responded":false,"done":false},
       "I1:1":{"id":"I1:1","from":"Alice","gist":"inbound thing","asked_at":"2026-06-19","responded":false,"done":false}}'
ob="$(bash "$S" 2026-06-23 outbound)"
printf '%s' "$ob" | grep -q "Erin" || { echo "FAIL: outbound should list Erin"; exit 1; }
printf '%s' "$ob" | grep -q "you asked" || { echo "FAIL: outbound 👉 framing 'you asked'"; exit 1; }
printf '%s' "$ob" | grep -q "\\*me\\*" && { echo "FAIL: outbound from should be the counterpart, not 'me'"; exit 1; }
printf '%s' "$ob" | grep -q "Alice" && { echo "FAIL: inbound leaked into outbound render"; exit 1; }
ib="$(bash "$S" 2026-06-23)"   # default inbound
printf '%s' "$ib" | grep -q "Alice" || { echo "FAIL: inbound render should list Alice"; exit 1; }
printf '%s' "$ib" | grep -q "Erin" && { echo "FAIL: outbound leaked into inbound render"; exit 1; }
# empty outbound
seed '{"I2:1":{"id":"I2:1","from":"Z","gist":"x","asked_at":"2026-06-19","responded":false,"done":false}}'
[ "$(bash "$S" 2026-06-23 outbound)" = "_No one awaiting you._" ] || { echo "FAIL: empty outbound message"; exit 1; }

echo "PASS: render-asks"

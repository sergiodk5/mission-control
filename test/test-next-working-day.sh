#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/next-working-day.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export MC_HOME="$tmp"   # empty -> config.sh built-in default working_days (Mon-Fri)
check(){ got="$(bash "$S" "$1")"; [ "$got" = "$2" ] || { echo "FAIL: $1 -> expected $2 got $got"; exit 1; }; }
check 2026-06-19 2026-06-22   # Fri -> Mon
check 2026-06-22 2026-06-23   # Mon -> Tue
check 2026-06-20 2026-06-22   # Sat -> Mon
check 2026-06-23 2026-06-24   # Tue -> Wed

# #23: a Sun-Thu working week (config override) — Fri/Sat are the weekend
cfg="$(mktemp -d)"; echo '{"working_days":["Sun","Mon","Tue","Wed","Thu"]}' > "$cfg/config.json"
checkc(){ got="$(MC_HOME="$cfg" bash "$S" "$1")"; [ "$got" = "$2" ] || { echo "FAIL[Sun-Thu]: $1 -> expected $2 got $got"; exit 1; }; }
checkc 2026-06-18 2026-06-21   # Thu -> next working skips Fri/Sat -> Sun
checkc 2026-06-19 2026-06-21   # Fri(weekend) -> Sun
checkc 2026-06-20 2026-06-21   # Sat(weekend) -> Sun
checkc 2026-06-21 2026-06-22   # Sun -> Mon
rm -rf "$cfg"
echo "PASS: next-working-day"

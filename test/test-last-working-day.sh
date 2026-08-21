#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/last-working-day.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export MC_HOME="$tmp"   # empty -> config.sh built-in default working_days (Mon-Fri)
check(){ got="$(bash "$S" "$1")"; [ "$got" = "$2" ] || { echo "FAIL: $1 -> expected $2 got $got"; exit 1; }; }
check 2026-06-22 2026-06-19   # Mon -> Fri
check 2026-06-23 2026-06-22   # Tue -> Mon
check 2026-06-21 2026-06-19   # Sun -> Fri
check 2026-06-20 2026-06-19   # Sat -> Fri

# #23: a Sun-Thu working week (config override) — Fri/Sat are the weekend
cfg="$(mktemp -d)"; echo '{"working_days":["Sun","Mon","Tue","Wed","Thu"]}' > "$cfg/config.json"
checkc(){ got="$(MC_HOME="$cfg" bash "$S" "$1")"; [ "$got" = "$2" ] || { echo "FAIL[Sun-Thu]: $1 -> expected $2 got $got"; exit 1; }; }
checkc 2026-06-19 2026-06-18   # Fri(weekend) -> Thu
checkc 2026-06-20 2026-06-18   # Sat(weekend) -> Thu
checkc 2026-06-21 2026-06-18   # Sun(working) -> strictly-before lands on Thu
checkc 2026-06-22 2026-06-21   # Mon -> Sun
rm -rf "$cfg"
echo "PASS: last-working-day"

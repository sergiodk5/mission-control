#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/date-range.sh"
# helper: full TAB-joined line for a token (with injected reference date -> deterministic)
dr(){ bash "$S" "$@"; }

# today: SINCE = ref midnight, UNTIL = ref+1 midnight (bare local-midnight strings, no offset)
[ "$(dr today America/Los_Angeles 2026-06-26)" = "$(printf '2026-06-26\t2026-06-26 00:00:00\t2026-06-27 00:00:00')" ] \
  || { echo "FAIL: today"; exit 1; }

# yesterday: SINCE = ref-1 midnight, UNTIL = ref midnight
[ "$(dr yesterday Europe/Athens 2026-06-26)" = "$(printf '2026-06-25\t2026-06-25 00:00:00\t2026-06-26 00:00:00')" ] \
  || { echo "FAIL: yesterday"; exit 1; }

# explicit date IGNORES the reference date; month-boundary +1d arithmetic (2026 is not a leap year)
[ "$(dr 2026-02-28 UTC 2026-06-26)" = "$(printf '2026-02-28\t2026-02-28 00:00:00\t2026-03-01 00:00:00')" ] \
  || { echo "FAIL: explicit date / month boundary"; exit 1; }

# year-boundary
[ "$(dr 2026-12-31 UTC 2000-01-01)" = "$(printf '2026-12-31\t2026-12-31 00:00:00\t2027-01-01 00:00:00')" ] \
  || { echo "FAIL: year boundary"; exit 1; }

# with an injected reference, the tz arg does NOT change the emitted strings (determinism)
[ "$(dr today UTC 2026-06-26)" = "$(dr today America/Los_Angeles 2026-06-26)" ] \
  || { echo "FAIL: injected ref must be tz-independent"; exit 1; }

# BSD-find safety: bounds carry NO %z offset — each ends in plain '00:00:00'
out="$(dr today UTC 2026-06-26)"
since="$(printf '%s' "$out" | cut -f2)"; until_="$(printf '%s' "$out" | cut -f3)"
case "$since$until_" in *+*|*Z*) echo "FAIL: bounds must not carry a tz offset (BSD find ignores %z)"; exit 1 ;; esac
[ "${since: -9}" = " 00:00:00" ] && [ "${until_: -9}" = " 00:00:00" ] || { echo "FAIL: bounds must be local-midnight"; exit 1; }

# bad token / bad date fail loud (non-zero)
if dr nonsense >/dev/null 2>&1; then echo "FAIL: bad token should exit non-zero"; exit 1; fi
if dr 2026-13-40 UTC 2026-06-26 >/dev/null 2>&1; then echo "FAIL: invalid date should exit non-zero"; exit 1; fi

echo "PASS: date-range"

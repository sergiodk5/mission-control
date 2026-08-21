#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/help.sh"
out="$(bash "$S")" || { echo "FAIL: help.sh exited non-zero"; exit 1; }
# every mode must be discoverable in the help output
for mode in morning wrap standup today yesterday "note ask" "note decision" "note todo" \
            "awaiting response" "awaiting others" chase done dismiss why promote \
            ignore install setup doctor help; do
  case "$out" in
    *"$mode"*) ;;
    *) echo "FAIL: help is missing '$mode'"; exit 1 ;;
  esac
done
# must show at least one runnable example and the privacy guarantee
case "$out" in *"/mission-control morning"*) ;; *) echo "FAIL: no example shown"; exit 1 ;; esac
case "$out" in *"approval"*) ;; *) echo "FAIL: missing approval/privacy note"; exit 1 ;; esac
echo "PASS: help"

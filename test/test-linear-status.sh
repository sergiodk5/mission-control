#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/linear-status.sh"
check(){ got="$(bash "$S" "$1")"; [ "$got" = "$2" ] || { echo "FAIL: $1 -> expected $2 got $got"; exit 1; }; }
check completed done
check canceled done
check cancelled done
check started in_progress
check unstarted in_progress
check backlog in_progress
check triage in_progress
echo "PASS: linear-status"

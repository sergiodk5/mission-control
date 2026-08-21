#!/usr/bin/env bash
set -eu
# Map a Linear issue statusType to our work-item status.
# Usage: linear-status.sh <statusType>
case "${1:?usage: linear-status.sh <statusType>}" in
  completed)          echo done ;;
  canceled|cancelled) echo done ;;   # treated as closed: won't show in aging (deliberate — canceled = off your plate)
  *)                  echo in_progress ;;
esac

#!/usr/bin/env bash
set -eu
cmd="${1:?usage: run-state.sh due <key> <seconds> | mark <key> | get <key>}"
home="${MC_HOME:-$HOME/.mission-control}"
store="$home/run-state.json"
mkdir -p "$home"
[ -f "$store" ] || echo '{}' > "$store"
now=$(date +%s)
case "$cmd" in
  due)
    key="${2:?key}"; secs="${3:?seconds}"
    last=$(jq -r --arg k "$key" '(.[$k] // 0) | numbers // 0 | floor' "$store")
    if [ "$last" = "0" ] || [ "$((now - last))" -ge "$secs" ]; then echo yes; else echo no; fi
    ;;
  mark)
    key="${2:?key}"
    jq --arg k "$key" --argjson now "$now" '.[$k] = $now' "$store" > "$store.tmp" && mv "$store.tmp" "$store"
    ;;
  get)
    key="${2:?key}"; jq -r --arg k "$key" '.[$k] // 0' "$store"
    ;;
  *) echo "unknown command: $cmd" >&2; exit 2 ;;
esac

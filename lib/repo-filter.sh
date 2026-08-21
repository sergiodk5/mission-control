#!/usr/bin/env bash
# Is this repo muted from the daily report / aging? Prints "yes" if its basename
# case-insensitively equals an `ignored_repos` entry, else "no" (always exit 0,
# like run-state.sh's `due`). Accepts a bare repo name or an owner/repo slug
# (uses the basename, like repo-layer.sh). Exact basename match — NOT substring —
# so `sandbox` does not mute `sandbox-utils`.
# Usage: repo-filter.sh <repo-name|owner/repo>   -> yes|no
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
repo="${1:?usage: repo-filter.sh <repo-name|owner/repo>}"
repo="${repo##*/}"   # accept "owner/repo" -> "repo"
ignored="$(bash "$here/config.sh" ignored_repos)"
[ -n "$ignored" ] || ignored='[]'
printf '%s' "$ignored" | jq -e -r --arg r "$repo" '
  any(.[]; ascii_downcase == ($r | ascii_downcase))
' >/dev/null 2>&1 && echo "yes" || echo "no"

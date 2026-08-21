#!/usr/bin/env bash
# Map a repo name to its layer tag (e.g. BE/FE) from the `repo_layers` config.
# Prints the label (e.g. "BE") or nothing for an unmapped repo. Accepts a bare
# repo name or an owner/repo slug (uses the basename). Used by morning/standup
# to tag work by layer using the contributor's configured repository map.
# Usage: repo-layer.sh <repo-name|owner/repo>
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
repo="${1:?usage: repo-layer.sh <repo-name>}"
repo="${repo##*/}"   # accept "owner/repo" -> "repo"
map="$(bash "$here/config.sh" repo_layers)"
[ -n "$map" ] || map='{}'
printf '%s' "$map" | jq -r --arg r "$repo" '.[$r] // empty'

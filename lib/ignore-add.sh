#!/usr/bin/env bash
# Append a noise-filter term to one of the typed `ignored_<kind>s` lists in config.json:
#   meeting -> ignored_meetings   (calendar summaries dropped from morning/standup)
#   sender  -> ignored_senders    (bot/person whose messages are never inbound asks)
#   repo    -> ignored_repos      (repo excluded from the daily report / aging)
#   channel -> ignored_channels   (Slack channel skipped in the ask-scan)
# Idempotent + case-insensitive dedupe; preserves all other config keys.
# Usage: ignore-add.sh <kind> "<value>"
set -eu
kind="${1:?usage: ignore-add.sh <meeting|sender|repo|channel> <value>}"
value="${2:?usage: ignore-add.sh <meeting|sender|repo|channel> <value>}"
case "$kind" in
  meeting|sender|repo|channel) list="ignored_${kind}s" ;;
  *) echo "ignore-add.sh: unknown kind '$kind' (expected: meeting, sender, repo, channel)" >&2; exit 1 ;;
esac
home="${MC_HOME:-$HOME/.mission-control}"
cfg="$home/config.json"
mkdir -p "$home"
[ -f "$cfg" ] || echo '{}' > "$cfg"
tmp="$(mktemp "${TMPDIR:-/tmp}/mc-ignore-XXXXXX")"
jq --arg l "$list" --arg v "$value" '
  .[$l] = (((.[$l] // []) + [$v]) | unique_by(ascii_downcase))
' "$cfg" > "$tmp" && mv "$tmp" "$cfg"
echo "added to $list: $value"

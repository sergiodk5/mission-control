#!/usr/bin/env bash
# Read a mission-control config value.
#   config.sh <key>            -> value from config.json, else built-in default, else "" (exit 0)
#   config.sh --require <key>  -> value, or error to stderr + exit 1 when empty (points to install)
#
# Identifying values (slack_user_id, linear_team_id, linear_teams) are intentionally NOT
# defaulted — they are per-user and must come from config.json, written by `/mission-control
# install`. `linear_teams` (issue #22) is the cross-squad team set resolved by lib/linear-teams.sh.
# Plain lookup yields "" when unset; the strict model (decided 2026-06-24) wires the SKILL
# guards to `--require`, which hard-fails with an install pointer when a required id is unset.
set -eu
require=0
if [ "${1:-}" = "--require" ] || [ "${1:-}" = "-r" ]; then require=1; shift; fi
key="${1:?usage: config.sh [--require] <key>}"
home="${MC_HOME:-$HOME/.mission-control}"
cfg="$home/config.json"
default() {
  case "$1" in
    # Behavioral defaults only — generic, sane, overridable via config.json.
    # Senders whose messages are never inbound asks: standup/digest bots & app
    # integrations (e.g. an automated daily-update digest that quotes the user's
    # own standup back). Matched by exact user_id OR lowercase name substring in
    # detect-open-loops.sh. Override in config.json to extend. JSON array.
    ignored_senders) echo '["automation-bot","daily update","reminder","digest"]' ;;
    response_reactions) echo '["approved","white_check_mark","heavy_check_mark","+1","thumbsup","done"]' ;;
    # Ask-detection keywords (detect-open-loops.sh). A term counts as an ask only when it
    # leads a sentence (start of message or after .!?), so a mid-sentence "would" in banter
    # does NOT false-flag. English by default; localize via config.json (e.g. add German
    # "kannst","könntest","würdest","bitte","brauche"). Treated as regex alternatives — plain words only.
    ask_words) echo '["can","could","would","please","pls","plz","need","kindly"]' ;;
    # Calendar event summaries to never report in morning/standup (e.g. "Lunch").
    # Case-insensitive substring match, like ignored_senders. Extend via `/mission-control ignore "…"`.
    ignored_meetings) echo '[]' ;;
    # repos to exclude from the daily report / aging (e.g. a sandbox/experiment repo). Bare repo
    # name (basename), case-insensitive. Extend via `/mission-control ignore repo "…"`. JSON array.
    ignored_repos) echo '[]' ;;
    # Slack channels to skip in the ask-scan (detect-open-loops.sh): exact channel_id OR lowercase
    # channel-name substring, same shape as ignored_senders. Extend via `/mission-control ignore channel "…"`.
    ignored_channels) echo '[]' ;;
    # repo name -> layer tag for [BE]/[FE]-style grouping in report/standup. Unmapped repo => no tag.
    # There is no built-in mapping; configure labels for your own repositories in config.json.
    repo_layers) echo '{}' ;;
    # Your working week (feeds last/next-working-day.sh). Day names, any case, Mon..Sun.
    working_days) echo '["Mon","Tue","Wed","Thu","Fri"]' ;;
    # Local hour (0-23) at/after which a plain `standup` recommends `standup eod` (work belongs under "yesterday").
    standup_eod_hour) echo '15' ;;
    *) echo "" ;;
  esac
}
val=""
if [ -f "$cfg" ]; then
  val="$(jq -rc --arg k "$key" '.[$k] // empty' "$cfg")"
fi
[ -z "$val" ] && val="$(default "$key")"
if [ -z "$val" ] && [ "$require" = "1" ]; then
  echo "mission-control: '$key' is not configured — run /mission-control install" >&2
  exit 1
fi
echo "$val"

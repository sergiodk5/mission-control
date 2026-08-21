#!/usr/bin/env bash
set -eu
since="${1:?usage: list-sessions.sh <since> [until_ts]}"
until_ts="${2:-now}"
dir="${MC_PROJECTS_DIR:-$HOME/.claude/projects}"

# Main session transcripts live exactly one level under a project dir
# (<dir>/<project>/<uuid>.jsonl == depth 2). Subagent transcripts live deeper
# (<project>/<uuid>/subagents/...) — restricting to depth 2 excludes them so a
# report counts real sessions, not the agents they spawned.
if [ "$until_ts" = "now" ]; then
  find "$dir" -mindepth 2 -maxdepth 2 -type f -name '*.jsonl' -newermt "$since" | sort
else
  find "$dir" -mindepth 2 -maxdepth 2 -type f -name '*.jsonl' -newermt "$since" ! -newermt "$until_ts" | sort
fi

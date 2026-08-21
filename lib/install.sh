#!/usr/bin/env bash
# Deterministic half of `/mission-control install` (the SKILL drives MCP discovery).
# Scaffolds the local store, idempotently merges config keys, stamps version/installed_at,
# then runs a STRICT healthcheck. Re-runnable — repairs missing pieces, never clobbers config.
#
# Strict model (decided 2026-06-24): the identifying ids are REQUIRED. A missing
# `slack_user_id`/`linear_team_id` (or missing `jq`) is a ❌ and makes this exit NON-ZERO,
# so a half-configured install is never reported as ready. Connect everything, then re-run.
# (MCP connectivity is verified by the SKILL `## install mode` orchestration, not here —
# this script can't call MCP tools.)
#
# Usage:
#   install.sh [key=value ...]   scaffold ~/.mission-control, merge keys into config.json,
#                                stamp version + installed_at, then run the strict healthcheck
#   install.sh doctor            strict healthcheck only (read-only; no scaffold, no writes)
set -eu
home="${MC_HOME:-$HOME/.mission-control}"
cfg="$home/config.json"
VERSION="0.1.0"

ok=0  # set to 1 by any ❌ (hard requirement unmet) → becomes the exit code
healthcheck() {
  echo "mission-control healthcheck:"
  if command -v jq >/dev/null 2>&1; then echo "  ✅ jq present"
  else echo "  ❌ jq MISSING — required (e.g. brew install jq)"; ok=1; fi
  if command -v gh >/dev/null 2>&1; then
    # Check the ACTIVE account only — `gh auth token` returns the active account's
    # token (exit 0) even when a stale *secondary* account in the keyring would make
    # the overall `gh auth status` exit non-zero. Avoids a false "not authenticated".
    if gh auth token >/dev/null 2>&1; then echo "  ✅ gh authenticated"
    else echo "  ⚠️ gh present but NOT authenticated — run: gh auth login"; fi
  else
    echo "  ⚠️ gh MISSING — install it (e.g. brew install gh) then gh auth login"
  fi
  if [ -f "$cfg" ]; then
    sid="$(jq -rc '.slack_user_id // empty' "$cfg" 2>/dev/null || echo "")"
    tid="$(jq -rc '.linear_team_id // empty' "$cfg" 2>/dev/null || echo "")"
    [ -n "$sid" ] && echo "  ✅ slack_user_id set"  || { echo "  ❌ slack_user_id NOT set — required (run /mission-control install)"; ok=1; }
    [ -n "$tid" ] && echo "  ✅ linear_team_id set" || { echo "  ❌ linear_team_id NOT set — required (run /mission-control install)"; ok=1; }
  else
    echo "  ❌ no config.json at $cfg — run /mission-control install"; ok=1
  fi
}

if [ "${1:-}" = "doctor" ]; then
  healthcheck
  exit "$ok"
fi

# --- scaffold (idempotent) ---
mkdir -p "$home/reports/daily" "$home/standup"

# --- build merge object from key=value args ---
new='{}'
for kv in "$@"; do
  case "$kv" in
    *=*) k="${kv%%=*}"; v="${kv#*=}"
         # A value that is valid JSON array/object (e.g. linear_teams=["A","B"]) is stored as
         # JSON; everything else stays a string (team ids/user ids are never bracketed).
         case "$v" in
           '['*|'{'*) if printf '%s' "$v" | jq -e . >/dev/null 2>&1; then
                        new="$(printf '%s' "$new" | jq --arg k "$k" --argjson v "$v" '.[$k]=$v')"
                      else
                        new="$(printf '%s' "$new" | jq --arg k "$k" --arg v "$v" '.[$k]=$v')"
                      fi ;;
           *)         new="$(printf '%s' "$new" | jq --arg k "$k" --arg v "$v" '.[$k]=$v')" ;;
         esac ;;
    *)   echo "install.sh: ignoring non key=value arg: $kv" >&2 ;;
  esac
done

# --- merge: existing keys preserved, passed keys win, then stamp ---
existing='{}'
[ -f "$cfg" ] && existing="$(jq '.' "$cfg" 2>/dev/null || echo '{}')"
now="$(date '+%Y-%m-%dT%H:%M:%S%z')"
merged="$(jq -n --argjson e "$existing" --argjson n "$new" --arg v "$VERSION" --arg t "$now" \
  '($e * $n) | .version=$v | (.installed_at //= $t)')"

# --- atomic write (jq re-parse validates) ---
tmp="$(mktemp "${TMPDIR:-/tmp}/mc-config-XXXXXX")"
printf '%s\n' "$merged" | jq '.' > "$tmp" && mv "$tmp" "$cfg"

# --- strict gate: report + non-zero exit if anything required is missing ---
healthcheck
if [ "$ok" -ne 0 ]; then
  echo "install incomplete — fix the ❌ items above, then re-run /mission-control install" >&2
fi
exit "$ok"

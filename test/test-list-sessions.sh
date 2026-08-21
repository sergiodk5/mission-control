#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT="$HERE/lib/list-sessions.sh"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/proj-a" "$tmp/proj-b" "$tmp/proj-c/sess1/subagents"
touch -t 202606220900 "$tmp/proj-a/in-range.jsonl"                 # 2026-06-22 09:00 — inside, main session
touch -t 202606200900 "$tmp/proj-b/too-old.jsonl"                  # 2026-06-20 09:00 — before
touch -t 202606240900 "$tmp/proj-b/too-new.jsonl"                  # 2026-06-24 09:00 — after
touch -t 202606221000 "$tmp/proj-c/sess1/subagents/agent.jsonl"   # in time range BUT a subagent (depth>2)

out="$(MC_PROJECTS_DIR="$tmp" bash "$SCRIPT" "2026-06-22 00:00:00" "2026-06-23 00:00:00")"

echo "$out" | grep -q "in-range.jsonl"  || { echo "FAIL: missing in-range";  exit 1; }
echo "$out" | grep -q "too-old.jsonl"   && { echo "FAIL: included too-old";  exit 1; }
echo "$out" | grep -q "too-new.jsonl"   && { echo "FAIL: included too-new";  exit 1; }
echo "$out" | grep -q "subagents"       && { echo "FAIL: included subagent transcript"; exit 1; }

# default-until branch: one-arg call (until defaults to "now") still returns the in-range file
out1="$(MC_PROJECTS_DIR="$tmp" bash "$SCRIPT" "2026-06-22 00:00:00")"
echo "$out1" | grep -q "in-range.jsonl" || { echo "FAIL: default-until missing in-range"; exit 1; }
echo "$out1" | grep -q "too-old.jsonl"  && { echo "FAIL: default-until included too-old"; exit 1; }

echo "PASS: list-sessions"

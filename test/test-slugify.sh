#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/slugify.sh"
slug(){ bash "$S" "$1"; }

# an em-dash is normalized to a separator
[ "$(slug 'safety check — safe to dismiss')" = "safety-check-safe-to-dismiss" ] || { echo "FAIL: em-dash case"; exit 1; }
# punctuation runs collapse to a single separator and trim
[ "$(slug 'Fix the bug!!! (urgent)')" = "fix-the-bug-urgent" ] || { echo "FAIL: punctuation"; exit 1; }
# mixed case is lowercased
[ "$(slug 'CamelCase Title')" = "camelcase-title" ] || { echo "FAIL: mixed case"; exit 1; }
# leading/trailing separators are trimmed; internal runs collapse
[ "$(slug '  --Hello,   world--  ')" = "hello-world" ] || { echo "FAIL: leading/trailing/internal separators"; exit 1; }
# bounded to the first 8 words (matches decision-id.sh's slug)
[ "$(slug 'one two three four five six seven eight nine ten')" = "one-two-three-four-five-six-seven-eight" ] || { echo "FAIL: 8-word bound"; exit 1; }
# deterministic: same input -> same output
[ "$(slug 'safety check — safe to dismiss')" = "$(slug 'safety check — safe to dismiss')" ] || { echo "FAIL: not deterministic"; exit 1; }
# all-punctuation -> empty slug (no crash)
[ "$(slug '!!!')" = "" ] || { echo "FAIL: all-punctuation should be empty"; exit 1; }
# digits are preserved
[ "$(slug 'add retry to PROJ 2163 function')" = "add-retry-to-proj-2163-function" ] || { echo "FAIL: digits preserved"; exit 1; }

echo "PASS: slugify"

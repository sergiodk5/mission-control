#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/repo-filter.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

# default (no config) -> ignored_repos is [] -> nothing is filtered
export MC_HOME="$tmp"
[ "$(bash "$S" service-a)" = "no" ] || { echo "FAIL: empty ignored_repos should keep every repo"; exit 1; }

# with a configured ignored_repos list
echo '{"ignored_repos":["sandbox","scratch"]}' > "$tmp/config.json"
[ "$(bash "$S" sandbox)" = "yes" ] || { echo "FAIL: configured repo should be ignored"; exit 1; }
[ "$(bash "$S" service-a)" = "no" ]  || { echo "FAIL: unlisted repo should be kept"; exit 1; }
# case-insensitive
[ "$(bash "$S" SANDBOX)" = "yes" ] || { echo "FAIL: match should be case-insensitive"; exit 1; }
# accepts an owner/repo slug (uses the basename, like repo-layer.sh)
[ "$(bash "$S" my-org/scratch)" = "yes" ] || { echo "FAIL: owner/repo slug should match on basename"; exit 1; }
# exact basename, NOT substring — must not over-match a longer repo name
[ "$(bash "$S" sandbox-utils)" = "no" ] || { echo "FAIL: must be exact basename, not substring"; exit 1; }

# missing arg is rejected (non-zero)
if bash "$S" >/dev/null 2>&1; then echo "FAIL: missing repo arg should exit non-zero"; exit 1; fi

echo "PASS: repo-filter"

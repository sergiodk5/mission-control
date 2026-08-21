#!/usr/bin/env bash
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
S="$HERE/lib/repo-layer.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export MC_HOME="$tmp"
[ -z "$(bash "$S" service-a)" ] || { echo "FAIL: default map should be empty"; exit 1; }

# config override replaces the whole map
cfg="$(mktemp -d)"; echo '{"repo_layers":{"service-a":"BE","service-b":"FE"}}' > "$cfg/config.json"
[ "$(MC_HOME="$cfg" bash "$S" service-a)" = "BE" ] || { echo "FAIL: configured map -> BE"; exit 1; }
[ "$(MC_HOME="$cfg" bash "$S" upstream-owner/service-b)" = "FE" ] || { echo "FAIL: owner/repo basename -> FE"; exit 1; }
[ -z "$(MC_HOME="$cfg" bash "$S" service-c)" ] || { echo "FAIL: unmapped repo -> empty"; exit 1; }
rm -rf "$cfg"
echo "PASS: repo-layer"

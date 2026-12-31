#!/usr/bin/env bash
# The charts' checks. No display needed.
#   GODOT=/path/to/godot-4.6 tests/run.sh
set -uo pipefail
cd "$(dirname "$0")/.."
: "${GODOT:?Set GODOT to a Godot 4.6 binary}"
timeout 60 "$GODOT" --headless --path . --import >/dev/null 2>&1
out=$(timeout 60 "$GODOT" --headless --path . -s tests/charts_test.gd 2>&1)
grep -E '^(PASS|FAIL|SUMMARY)|ERROR|Parse Error' -A2 <<<"$out" | grep -v '^--$'
grep -q '^SUMMARY.* 0 failed' <<<"$out" && ! grep -q 'ERROR' <<<"$out"

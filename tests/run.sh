#!/usr/bin/env bash
set -euo pipefail

godot="${GODOT:-godot}"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT

# Godot can report script or resource errors and still return success.
run_godot() {
	local log="$scratch/$1.log"
	shift
	if ! "$godot" --headless "$@" >"$log" 2>&1; then
		cat "$log"
		return 1
	fi
	if grep -E '(^|[[:space:]])(ERROR|FATAL):' "$log"; then
		cat "$log"
		return 1
	fi
}

echo 'Importing project'
run_godot import --import

echo 'Running the timetable and walking tests'
run_godot tests --fixed-fps 60 --quit-after 60000 --script res://tests/metro.gd
cat "$scratch/tests.log"
# A premature clean exit or reaching the frame limit is also a failure.
grep -Eq '^Metro tests: [1-9][0-9]* checks, 0 failures$' "$scratch/tests.log"

echo 'Exporting and starting the game pack'
run_godot export --export-pack macOS "$scratch/metro.pck"
test -s "$scratch/metro.pck"
run_godot smoke --path "$scratch" --main-pack "$scratch/metro.pck" \
	--script "$PWD/tests/smoke.gd" --quit-after 300 -- "$scratch/album.cfg"
cat "$scratch/smoke.log"
grep -qx 'PCK smoke test passed' "$scratch/smoke.log"

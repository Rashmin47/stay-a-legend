#!/usr/bin/env bash
# Headless project check. Run after every task: tools/check.sh
# 1. Imports resources.  2. Runs the main scene for one frame.  3. Runs tests/run_tests.gd
# Exits 1 if any step fails or prints an ERROR, WARNING, Parse Error or SCRIPT ERROR.
# Override the Godot binary with: GODOT=/path/to/Godot tools/check.sh
set -uo pipefail

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROBLEM_PATTERN='ERROR|WARNING|Parse Error|SCRIPT ERROR'

if [[ ! -x "$GODOT" ]]; then
	echo "check.sh: Godot not found at $GODOT (set GODOT=...)" >&2
	exit 1
fi

problems=0

run_step() {
	local name="$1"
	shift
	local output
	output="$("$GODOT" --headless --path "$ROOT" "$@" 2>&1)"
	local code=$?
	local hits
	hits="$(printf '%s\n' "$output" | grep -E "$PROBLEM_PATTERN" || true)"
	if [[ $code -ne 0 || -n "$hits" ]]; then
		echo "FAIL  $name (exit $code)"
		printf '%s\n' "$output" | grep -v '^TESTS:' | grep -E -A2 "$PROBLEM_PATTERN|FAIL" || printf '%s\n' "$output" | tail -20
		problems=$((problems + 1))
	else
		echo "ok    $name"
	fi
	# Show the test summary line, if any.
	printf '%s\n' "$output" | grep -E '^TESTS:' || true
}

run_step "import" --import

if grep -q '^run/main_scene=' "$ROOT/project.godot"; then
	run_step "run main scene" --quit
else
	echo "skip  run main scene (no main scene set yet)"
fi

# --debug makes Godot print GDScript warnings (unused variables, etc.) while loading.
run_step "load + tests" --debug -s res://tests/run_tests.gd

if [[ $problems -ne 0 ]]; then
	echo "check.sh: $problems step(s) failed"
	exit 1
fi
echo "check.sh: all clean"

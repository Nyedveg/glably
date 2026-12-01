#!/usr/bin/env bash
# Imports, then runs every test headless. Prints each failure and the summary; the exit code is the
# number of failures (124 if it hung, which means a test script failed to parse).
# Usage: tools/test.sh [log file]
source "$(dirname "$0")/godot.sh"
LOG="${1:-$OUT/tests.log}"
warn_other_godot
"$GODOT" --headless --path "$ROOT" --import > "$OUT/import.log" 2>&1
grep -E "ERROR|Parse Error" "$OUT/import.log" | head -20
timeout 1200 "$GODOT" --headless --fixed-fps 60 --path "$ROOT" res://tests/run_tests.tscn > "$LOG" 2>&1
code=$?
grep -E "FAIL|SCRIPT ERROR|Parse Error" "$LOG" | head -80
if [ $code -eq 124 ]; then
	echo "timed out: a test script probably failed to parse, see $LOG"
fi
grep -E "^[0-9]+ checks" "$LOG" | tail -1
echo "log: $LOG"
exit $code

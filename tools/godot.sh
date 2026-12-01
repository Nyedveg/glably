#!/usr/bin/env bash
# Sourced by the other tools: finds Godot's console build and the project root, and makes the folder
# for logs and pictures (.godot/tools, ignored by git). Set GODOT to use another build.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ -z "$GODOT" ]; then
	# The desktop has it on G:, the laptop on D:.
	for candidate in "G:/Godot_v4.5.1-stable_win64_console.exe" "D:/Godot_v4.5.1-stable_win64_console.exe"; do
		if [ -f "$candidate" ]; then GODOT="$candidate"; break; fi
	done
fi
if [ -z "$GODOT" ]; then
	echo "Godot not found: set GODOT to its _console.exe" >&2
	exit 2
fi
OUT="${OUT:-$ROOT/.godot/tools}"
mkdir -p "$OUT"

# Warns when another Godot runs: the editor must be closed before files change, and a second game
# makes the sound tests flaky.
warn_other_godot() {
	if tasklist 2>/dev/null | grep -qi "godot"; then
		echo "warning: another Godot process is running (close the editor; sounds may flake)" >&2
	fi
}

#!/usr/bin/env bash
# Godot 4.5 prints no warnings headless. This makes the default ones errors for a moment (a temporary
# override.cfg, always removed again) and parse-checks scripts, printing what each would warn about as
# "res://file.gd:line: message". Without arguments it checks every .gd file changed or new since the
# last commit. unused_signal stays off: signals emitted from other classes are a pattern here.
# Usage: tools/warnings.sh [path.gd ...]
source "$(dirname "$0")/godot.sh"
cd "$ROOT" || exit 2
if [ -f override.cfg ]; then
	echo "override.cfg exists already; not touching it" >&2
	exit 2
fi
cp tools/warnings.cfg override.cfg
trap 'rm -f "$ROOT/override.cfg"' EXIT
if [ $# -gt 0 ]; then
	files=("$@")
else
	mapfile -t files < <(git status --porcelain --untracked-files=all | awk '{print $NF}' | grep '\.gd$')
fi
# Keeps parse errors with the place they name. Other ERROR lines are the engine's noise in this mode
# (typed arrays of resources), not warnings.
read -r -d '' PICK <<'AWK'
/SCRIPT ERROR: (Parse|Compile) Error/ && !/depended scripts/ {
	message = substr($0, index($0, "Error: ") + 7)
	getline
	place = ($0 ~ /at: GDScript::reload/) ? $0 : ""
	sub(/^ *at: GDScript::reload [(]/, "", place)
	sub(/[)]$/, "", place)
	line = place ": " message
	if (!(line in seen)) { seen[line] = 1; print line }
}
AWK
failed=0
for file in "${files[@]}"; do
	file="${file#res://}"
	[ -f "$file" ] || continue
	found=$(timeout 120 "$GODOT" --headless --path "$ROOT" --check-only --script "res://$file" 2>&1 | awk "$PICK")
	if [ -n "$found" ]; then
		echo "== checking $file"
		echo "$found"
		failed=1
	fi
done
[ $failed -eq 0 ] && echo "no warnings in ${#files[@]} scripts"
exit $failed

#!/usr/bin/env bash
# Screenshots without playing: runs a ShotPlan script (see tools/shot_plan.gd) in a window and saves
# PNGs at the game's 640 x 360. Plans live outside the project, e.g. in a scratch folder.
# Usage: tools/shot.sh plan.gd [out dir]   (default out dir: .godot/tools/shots)
source "$(dirname "$0")/godot.sh"
if [ $# -lt 1 ]; then
	echo "usage: tools/shot.sh plan.gd [out dir]" >&2
	exit 2
fi
PLAN="$(cygpath -m "$(cd "$(dirname "$1")" && pwd)/$(basename "$1")")"
DIR="$(cygpath -m "${2:-$OUT/shots}")"
mkdir -p "$DIR"
timeout 180 "$GODOT" --path "$ROOT" --windowed --resolution 1280x720 --script res://tools/shot.gd -- "$PLAN" "$DIR" 2>&1 \
	| grep -E "^shot: |ERROR|Parse Error|not a ShotPlan|usage" \
	| grep -vE "were leaked at exit|RenderingServer::get_singleton\(\)\" is null"

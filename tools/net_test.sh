#!/usr/bin/env bash
# Plays a game with friends on this machine: several headless games that join each other with late and
# lost messages (tests/net_play.gd). Prints what went wrong; the exit code is how much.
# Usage: tools/net_test.sh
source "$(dirname "$0")/godot.sh"
warn_other_godot
PORT="${PORT:-24700}"
FAILED=0

# start <role> <port>: runs one machine in the background, its output in net_<role>.log.
start() {
	timeout 200 "$GODOT" --headless --path "$ROOT" --script res://tests/net_play.gd -- "$1" "$2" > "$OUT/net_$1.log" 2>&1 &
	PIDS="$PIDS $!"
}

# Waits until a host says it is ready.
ready() {
	for _ in $(seq 1 60); do
		grep -q "host: ready" "$OUT/net_$1.log" 2>/dev/null && return
		sleep 0.5
	done
	echo "FAIL $1 never opened its game"; FAILED=$((FAILED + 1))
}

finish() {
	for pid in $PIDS; do
		wait "$pid"; code=$?
		FAILED=$((FAILED + code))
	done
	PIDS=""
	for role in "$@"; do
		grep -E "FAIL|SCRIPT ERROR|Parse Error|^ERROR|wrong$" "$OUT/net_$role.log" | grep -vE "were leaked at exit|still in use at exit" | head -20
		FAILED=$((FAILED + $(grep -cE "SCRIPT ERROR" "$OUT/net_$role.log")))
		grep -q "wrong$" "$OUT/net_$role.log" || { echo "FAIL $role did not finish"; FAILED=$((FAILED + 1)); }
	done
}

rm -f "$OUT"/net_*.log
PIDS=""
start host "$PORT"; ready host
start stays "$PORT"; start goes "$PORT"
finish host stays goes
start full "$((PORT + 1))"; ready full
start turned_away "$((PORT + 1))"
finish full turned_away
start fights "$((PORT + 3))"; ready fights
start strikes "$((PORT + 3))"
finish fights strikes
start digs "$((PORT + 2))"; ready digs
start follows "$((PORT + 2))"
finish digs follows
if [ "$(grep "^run: " "$OUT/net_digs.log")" != "$(grep "^run: " "$OUT/net_follows.log")" ] || ! grep -q "^run: " "$OUT/net_digs.log"; then
	echo "FAIL host and guest see different dungeons"; FAILED=$((FAILED + 1))
fi
start vanishes "$((PORT + 5))"; ready vanishes
start left "$((PORT + 5))"
finish vanishes left
start chats "$((PORT + 6))"; ready chats
start talks "$((PORT + 6))"; start listens "$((PORT + 6))"
finish chats talks listens
start leads "$((PORT + 4))"; ready leads
start first "$((PORT + 4))"; start second "$((PORT + 4))"; start late "$((PORT + 4))"
finish leads first second late
# Everyone's two runs must be the same (the late one finds other enemies), and only one of two got the item.
for same in "run 3" "rooms 4" "again 4"; do
	set -- $same
	seen=$(grep -h "^$1: " "$OUT"/net_{leads,first,second,late}.log | sort | uniq -c | awk '{print $1}')
	[ "$seen" = "$2" ] || { echo "FAIL they do not see the same dungeon ($same: $seen)"; FAILED=$((FAILED + 1)); }
done
[ "$(grep -h "^grab: " "$OUT"/net_{first,second}.log | sort | tr '\n' ' ')" = "grab: 0 grab: 1 " ] || { echo "FAIL one item, but not for one of the two"; FAILED=$((FAILED + 1)); }
echo "$FAILED wrong in all, logs: $OUT/net_*.log"
exit $FAILED

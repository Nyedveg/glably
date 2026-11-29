class_name InputRecord
extends RefCounted
## One entry in an [InputBuffer].

## Eight-way direction relative to the facing at the time of the input.
enum Direction {
	NEUTRAL, FORWARD, FORWARD_RIGHT, RIGHT, BACK_RIGHT, BACK, BACK_LEFT, LEFT, FORWARD_LEFT,
}

var tick: int = 0
## Simulation time in seconds. Not wall-clock time, so it is identical on client and server.
var time: float = 0.0
## A button action, or [constant InputActions.DIRECTION] for a direction change.
var action: StringName = &""
## True for a press, false for a release. Always true for direction changes.
var pressed: bool = true
var direction: Direction = Direction.NEUTRAL
## Raw world XZ direction, so history can be re-read against another reference later.
var world_direction: Vector2 = Vector2.ZERO
## True if this happened in casting mode. Movement ignores such presses.
var casting: bool = false
## Set once movement has used this press. The record stays in history for combos.
var consumed: bool = false


## Converts a world direction into an eight-way direction relative to [param facing].
static func relative_direction(world: Vector2, facing: Vector2, dead_zone: float = 0.3) -> Direction:
	if world.length() < dead_zone or facing.is_zero_approx():
		return Direction.NEUTRAL
	var sector: int = posmod(roundi(facing.angle_to(world) / (PI / 4.0)), 8)
	return (sector + 1) as Direction

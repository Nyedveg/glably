class_name Records
extends Node
## What one character has done: damage dealt, monsters and bosses killed, distance walked. Lost with
## the character. Simulation data, so a server keeps it.

## Things on this group count as bosses.
const BOSS_GROUP: StringName = &"bosses"
## A jump this long in one tick is a teleport, not a walk.
const MAX_STEP: float = 2.0

@export var body: CharacterBody3D

var damage_dealt: float = 0.0
var monsters_killed: int = 0
var bosses_killed: int = 0
## Metres on the ground.
var distance_walked: float = 0.0

var _last: Vector3 = Vector3.INF


## Processes one tick, after movement.
func step(on_floor: bool) -> void:
	var here: Vector3 = body.global_position
	if on_floor and _last.is_finite():
		var flat: float = Vector2(here.x - _last.x, here.z - _last.z).length()
		if flat < MAX_STEP:
			distance_walked += flat
	_last = here


## Health that a hit of this character took from someone else.
func dealt(amount: float) -> void:
	damage_dealt += amount


## This character killed something. Players do not count.
func killed(victim: Node) -> void:
	if victim is Player:
		return
	if victim.is_in_group(BOSS_GROUP):
		bosses_killed += 1
	else:
		monsters_killed += 1


## Forgets everything, for a new character.
func reset() -> void:
	damage_dealt = 0.0
	monsters_killed = 0
	bosses_killed = 0
	distance_walked = 0.0
	_last = Vector3.INF


## Returns the Records that are a direct child of [param node], or null.
static func find_in(node: Node) -> Records:
	for child: Node in node.get_children():
		if child is Records:
			return child as Records
	return null

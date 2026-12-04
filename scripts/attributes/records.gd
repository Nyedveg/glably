class_name Records
extends Node
## What one character has done: damage dealt, monsters and bosses killed (and of what kind), what
## dropped for it (by tier), distance walked. Lost with the character. Simulation data, so a server
## keeps it.

## It killed something that counts, see [method killed].
signal killed_one(victim: Node)
## A hit of this character has landed on someone, after its status took hold.
signal hit_one(hit: Hit, victim: Stats)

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
## Kills by what they count as: an enemy's [member Enemy.record_name], a pot's, and so on.
var kills: Dictionary[String, int] = {}
## Gear that dropped from what this character killed, by tier rank (0 is F); consumables apart.
var drops: Dictionary[int, int] = {}
var consumables_dropped: int = 0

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
	killed_one.emit(victim)
	var kind: String = record_name_of(victim)
	if not kind.is_empty():
		kills[kind] = kills.get(kind, 0) + 1
	if victim.is_in_group(BOSS_GROUP):
		bosses_killed += 1
	else:
		monsters_killed += 1


## An item that dropped from something this character killed, picked up or not.
func found(item: ItemInstance) -> void:
	if item.data is ConsumableData:
		consumables_dropped += 1
	else:
		drops[item.quality.rank] = drops.get(item.quality.rank, 0) + 1


## What a kill of [param victim] counts as: its record_name, or empty for what has none.
static func record_name_of(victim: Node) -> String:
	var value: Variant = victim.get(&"record_name")
	return value as String if value is String else ""


## Forgets everything, for a new character.
func reset() -> void:
	damage_dealt = 0.0
	monsters_killed = 0
	bosses_killed = 0
	distance_walked = 0.0
	kills.clear()
	drops.clear()
	consumables_dropped = 0
	_last = Vector3.INF


## Returns the Records that are a direct child of [param node], or null.
static func find_in(node: Node) -> Records:
	for child: Node in node.get_children():
		if child is Records:
			return child as Records
	return null

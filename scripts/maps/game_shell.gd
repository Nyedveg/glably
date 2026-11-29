class_name GameShell
extends Node3D
## Everything a map needs to be played, the same in every map: the player, the camera, the HUD, the
## map display, the inventory, the menus and the debug keys. A map instances it once and tells where
## the player starts, where travellers arrive and how large the map is. Doors lead to other maps (see
## [Travel]); whoever comes through one goes on playing the same character. A [Node3D] that stays at
## the origin, since what players make (projectiles, puddles, items they drop) goes under it.

## Where the player starts and respawns. A child of the map's root, like the shell.
@export var spawn: Marker3D
## Optional. Where someone who came through a door appears, else at the spawn.
@export var arrival: Marker3D
## The area the map display explores.
@export var map_bounds: Rect2 = Rect2(-60.0, -60.0, 120.0, 120.0)
## Optional, for choosing characters on pedestals: the view of them, and one pedestal per slot.
@export var selection_view: Camera3D
@export var pedestals: Array[Pedestal] = []

var _is_placed: bool = false


func _enter_tree() -> void:
	# Before the children are ready, so the player keeps this as its spawn.
	if _is_placed:
		return
	_is_placed = true
	var player: Player = get_node("Player") as Player
	var start: Marker3D = arrival if arrival != null and Travel.slot >= 0 else spawn
	if start != null:
		player.transform = start.transform
	(get_node("MapDisplay") as MapDisplay).bounds = map_bounds


func _ready() -> void:
	var slots: CharacterSlots = get_node("CharacterSlots") as CharacterSlots
	slots.selection_view = selection_view
	slots.pedestals = pedestals
	(get_node("Player") as Player).interactor.interacted.connect(_on_interacted)
	var arriving: int = Travel.take_slot()
	if arriving >= 0:
		if not Travel.save_path.is_empty():
			slots.save_path = Travel.save_path
		slots.arrive(arriving)


func _on_interacted(target: Interactable) -> void:
	var slots: CharacterSlots = get_node("CharacterSlots") as CharacterSlots
	var door: TeleportDoor = target as TeleportDoor
	if door != null and not door.destination.is_empty():
		Travel.go(get_tree(), slots, door.destination)
	elif target is Pedestal:
		slots.open(true)

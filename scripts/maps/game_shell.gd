class_name GameShell
extends Node3D
## Everything a map needs to be played, the same in every map: the player, the camera, the HUD, the
## map display, the inventory, the menus and the debug keys. A map instances it once and tells where
## the player starts, where travellers arrive and how large the map is. Doors lead to other maps (see
## [Travel], and [Party] with friends); whoever comes through one goes on playing the same character. A [Node3D] that stays at
## the origin, since what players make (projectiles, puddles, items they drop) goes under it.

## Where the player starts and respawns. A child of the map's root, like the shell.
@export var spawn: Marker3D
## Optional. Where someone who came through a door appears, else at the spawn.
@export var arrival: Marker3D
## The area the map display explores.
@export var map_bounds: Rect2 = Rect2(-60.0, -60.0, 120.0, 120.0)
## Shown in large letters when someone arrives through a door (see [AreaTransition]).
@export var area_name: String = ""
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
		# Only the place: the top-level visuals keep the player's turn from here, and a turned
		# marker leaned and tilted the body the wrong way.
		player.position = start.position
	(get_node("MapDisplay") as MapDisplay).bounds = map_bounds


func _ready() -> void:
	# Drawn once per map, as a server would: every visit drops differently, and every roll after it is
	# seeded.
	LootDropper.world_seed = randi()
	LootDropper.party_bonus = 0.0
	var slots: CharacterSlots = get_slots()
	slots.selection_view = selection_view
	slots.pedestals = pedestals
	(get_node("Player") as Player).interactor.interacted.connect(_on_interacted)
	# Deferred: the warp stone is used up first, so it is not saved and taken along.
	(get_node("Player") as Player).warp_requested.connect(_on_warp_requested, CONNECT_DEFERRED)
	var arriving: int = Travel.take_slot()
	if not Travel.save_path.is_empty():
		slots.save_path = Travel.save_path
	if arriving >= 0:
		slots.arrive(arriving)
	elif NetSession.is_shared():
		# Came along with friends without a character: chooses one here, and is nobody until then.
		get_player().is_gone = true
		(get_node("StartMenu") as StartMenu).play()
	if not NetSession.farewell.is_empty():
		tell(NetSession.farewell)
		NetSession.farewell = ""
	if NetSession.current != null:
		NetSession.current.enter(self)


## The player of this machine.
func get_player() -> Player:
	return get_node("Player") as Player


func get_slots() -> CharacterSlots:
	return get_node("CharacterSlots") as CharacterSlots


## A short notice for the player of this machine.
func tell(text: String) -> void:
	if not text.is_empty():
		get_player().inventory.message.emit(text)


## What a friend's machine needs to build this map as it is here.
func invitation() -> Dictionary:
	var data: Dictionary = {"map": get_parent().scene_file_path}
	for node: Node in get_parent().find_children("*", "DungeonLayout", true, false):
		data["seed"] = (node as DungeonLayout).layout_seed
		data["players"] = (node as DungeonLayout).player_count
	return data


## The game with friends is over. [param leaves_map] goes to the own estate, for a guest in someone else's map.
func go_home(reason: String, leaves_map: bool) -> void:
	var home: String = get_slots().home_map
	if leaves_map and not home.is_empty() and home != get_parent().scene_file_path:
		NetSession.farewell = reason
		# It may have happened in the dark between two maps.
		while Travel.is_going():
			await get_tree().process_frame
		Travel.go(get_tree(), get_slots(), home)
	else:
		tell(reason)


func _on_interacted(target: Interactable) -> void:
	var slots: CharacterSlots = get_node("CharacterSlots") as CharacterSlots
	var door: TeleportDoor = target as TeleportDoor
	if door != null and not door.destination.is_empty():
		if NetSession.is_shared():
			NetSession.current.party.use(door)
		else:
			Travel.go(get_tree(), slots, door.destination)
	elif target is Pedestal:
		slots.open(true)
	elif target is LootChest:
		(target as LootChest).open()
	elif target is DugGrave:
		(target as DugGrave).search(get_node("Player") as Player)
	elif target is VaultChest:
		(get_node("InventoryScreen") as InventoryScreen).open_vault(target as VaultChest)
	elif target is CrystalSwitch:
		(target as CrystalSwitch).use(self)


func _on_warp_requested(scene_path: String) -> void:
	if NetSession.is_shared():
		NetSession.current.party.warp(scene_path)
	else:
		Travel.go(get_tree(), get_node("CharacterSlots") as CharacterSlots, scene_path)

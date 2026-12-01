class_name BossEncounter
extends Node3D
## A boss behind a door, like the Haunted Graveyard's Novice Necromancer in the crypt. Every enemy of the
## map that falls sends a [Wisp] to the door, which glows brighter with each; when enough have flown in,
## the doors burst open and the boss steps out. When it falls, a portal home opens beside where it
## fell (a chest of its loot lies there itself), and the enemies it watched stay down. Once per visit.

signal risen(boss: Enemy)
signal fallen(boss: Enemy)

@export var boss_scene: PackedScene
## Wisps it takes; each enemy under [member watched] that falls sends one, every time it falls.
@export var kills_needed: int = 5
@export var watched: Node
## Optional: the doors, with children "Left" and "Right" turning on their hinges, and the light at them.
@export var doors: Node3D
@export var glow: OmniLight3D
## How far the doors swing open, in radians, and how fast. Only looks.
@export var door_swing: float = 1.9
@export var door_speed: float = 14.0
## How much brighter the light at the doors grows with each wisp.
@export var glow_per_wisp: float = 0.6
@export var portal_scene: PackedScene = preload("res://scenes/maps/teleport_door.tscn")
@export_file("*.tscn") var portal_destination: String = "res://scenes/maps/estate.tscn"
@export var portal_text: String = "Glably's Estate"
## Where the portal opens from where the boss fell: this way on the ground (x, z), this far.
@export var portal_side: Vector2 = Vector2(0.0, 1.0)
@export var portal_distance: float = 3.0
## Where wisps fly to, above this node (the middle of the doors).
@export var door_height: float = 1.3
## Only looks: the burst the doors open in.
@export var rise_colors: PackedColorArray = PackedColorArray([Color(0.9, 1, 0.9), Color(0.35, 1, 0.45), Color(0.1, 0.25, 0.12)])

## Wisps that arrived.
var kills: int = 0
var boss: Enemy
var portal: TeleportDoor
var is_done: bool = false

## Wisps on their way.
var _flying: int = 0
var _glow_energy: float = 0.0


func _ready() -> void:
	for child: Node in watched.get_children():
		_watch(child)
	# Enemies may come later, like those a dungeon rolls on its first tick.
	watched.child_entered_tree.connect(_watch)
	if glow != null:
		_glow_energy = glow.light_energy


func _process(delta: float) -> void:
	if doors == null:
		return
	var wanted: float = door_swing if boss != null or is_done else 0.0
	var weight: float = 1.0 - exp(-door_speed * delta)
	for side: String in ["Left", "Right"]:
		var leaf: Node3D = doors.get_node_or_null(side) as Node3D
		if leaf != null:
			var target: float = -wanted if side == "Left" else wanted
			leaf.rotation.y = lerpf(leaf.rotation.y, target, weight)


func _watch(child: Node) -> void:
	var stats: Stats = Stats.find_in(child)
	if stats != null:
		stats.died.connect(_on_kill.bind(child))


## Where the wisps go.
func door_point() -> Vector3:
	return global_position + Vector3.UP * door_height


func _on_kill(fallen_enemy: Node) -> void:
	if boss != null or is_done or kills + _flying >= kills_needed:
		return
	_flying += 1
	var from: Vector3 = HitQuery.center_of(fallen_enemy as Node3D)
	Wisp.launch(get_parent(), from, door_point()).arrived.connect(_on_wisp_arrived)


func _on_wisp_arrived() -> void:
	_flying -= 1
	if boss != null or is_done:
		return
	kills += 1
	if glow != null:
		glow.light_energy = _glow_energy * (1.0 + glow_per_wisp * kills)
	if kills >= kills_needed:
		_raise()


func _raise() -> void:
	boss = boss_scene.instantiate() as Enemy
	get_parent().add_child(boss)
	boss.global_position = global_position
	boss.reset_physics_interpolation()
	Stats.find_in(boss).died.connect(_on_boss_died)
	Explosion.spawn(get_parent(), door_point(), 2.5, rise_colors)
	for node: Node in get_tree().get_nodes_in_group(Player.GROUP):
		(node as Player).inventory.message.emit("The %s rises!" % boss.record_name)
	risen.emit(boss)


func _on_boss_died() -> void:
	is_done = true
	for child: Node in watched.get_children():
		if child is Enemy:
			(child as Enemy).respawns = false
	portal = portal_scene.instantiate() as TeleportDoor
	portal.destination = portal_destination
	portal.sign_text = portal_text
	get_parent().add_child(portal)
	portal.global_position = DropPoint.find(boss, portal_side, portal_distance)
	fallen.emit(boss)

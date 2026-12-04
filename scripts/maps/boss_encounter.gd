class_name BossEncounter
extends Node3D
## A boss behind a door, like the Haunted Graveyard's Novice Necromancer in the crypt. Every enemy of the
## map that falls sends a [Wisp] to the door, which glows brighter with each. When enough have flown in and a
## player is in its room, the room's doorways burn and the doors rattle; then they burst open in a shockwave
## that throws everyone away from them without hurting them, and the boss walks out, untouchable until it
## stands (see [method Enemy.enter]). [BossIntro] films that. When it falls, a portal home opens beside where
## it fell (a chest of its loot lies there itself), and the enemies it watched stay down. Once per visit.

const GROUP: StringName = &"boss_encounters"
## Physics layer 5 (physics objects).
const PROPS_MASK: int = 16

## The doors begin to rattle.
signal opening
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
@export_group("Entrance")
## Seconds the doors rattle before they burst open.
@export var rattle_time: float = 1.4
## The boss walks this far out of the doors (along the local +Z) in this many seconds, then stands for some.
@export var walk_distance: float = 5.0
@export var walk_time: float = 2.0
@export var stand_time: float = 1.0
## The shockwave of the doors: its reach and its push next to them.
@export var wave_radius: float = 12.0
@export var wave_speed: float = 24.0
## It pushes as if it came from this far behind the doors, so always away from them.
@export var wave_depth: float = 2.0
## Optional: where a camera films the entrance from, along its -Z.
@export var view: Node3D
@export var rattle_sound: ChipSound = preload("res://resources/sounds/land_heavy.tres")
@export var burst_sound: ChipSound = preload("res://resources/sounds/explosion.tres")
@export var boss_sound: ChipSound = preload("res://resources/sounds/bull_bellow.tres")
@export_group("")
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

## The room it is in, if any.
var room: DungeonRoom
## Seconds until the doors burst open, once they rattle.
var _opening_left: float = 0.0
## Wisps on their way.
var _flying: int = 0
var _glow_energy: float = 0.0
## Time since the last pose frame ([PoseClock]), and until the next blow against the doors is heard.
var _pose_time: float = 0.0
var _blow_wait: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(WorldLink.STATE_GROUP)
	room = get_parent() as DungeonRoom
	for child: Node in watched.get_children():
		_watch(child)
	# Enemies may come later, like those a dungeon rolls on its first tick.
	watched.child_entered_tree.connect(_watch)
	if glow != null:
		_glow_energy = glow.light_energy


func _physics_process(delta: float) -> void:
	if NetSession.is_guest():
		# The host opens it. Until the boss is heard of, it still rattles.
		_opening_left = maxf(_opening_left - delta, 0.001) if _opening_left > 0.0 else 0.0
		return
	if boss != null or is_done or kills < kills_needed:
		return
	if _opening_left > 0.0:
		_opening_left -= delta
		if _opening_left <= 0.0:
			_raise()
	elif room == null or _is_anyone_inside():
		_open()


## Returns true from the first rattle until the boss may fight.
func is_presenting() -> bool:
	return _opening_left > 0.0 or (is_instance_valid(boss) and boss.is_entering())


## Seconds since the doors burst open, negative before.
func since_burst() -> float:
	return walk_time + stand_time - boss.entrance_left() if is_instance_valid(boss) else -_opening_left


func _is_anyone_inside() -> bool:
	for node: Node in get_tree().get_nodes_in_group(Player.GROUP):
		var player: Player = node as Player
		if not player.is_downed() and room.is_inside(player.global_position):
			return true
	return false


func _open() -> void:
	if room != null:
		room.wake()
	WorldLink.tell(self, &"opening")
	_rattle()


func _rattle() -> void:
	_opening_left = rattle_time
	opening.emit()


func take_moment(kind: StringName, args: Array) -> void:
	if kind == &"opening":
		_rattle()
	elif kind == &"risen" and NetCheck.fits(args, [TYPE_STRING]):
		boss = WorldLink.find(args[0]) as Enemy
		if boss != null:
			_come_out()


func net_state() -> Array:
	return [kills, WorldLink.current().ref(boss) if is_instance_valid(boss) else "", is_done]


## For someone who comes later. What one that has fallen left is told by itself, see [method WorldLink.bring].
func take_net_state(state: Array) -> void:
	if not NetCheck.fits(state, [TYPE_INT, TYPE_STRING, TYPE_BOOL]):
		return
	kills = clampi(state[0], 0, kills_needed)
	is_done = state[2]
	boss = WorldLink.find(state[1]) as Enemy
	if boss != null and not is_done:
		Stats.find_in(boss).died.connect(_on_boss_died)


func _process(delta: float) -> void:
	_pose_time += delta
	if PoseClock.advance(delta):
		_animate(_pose_time)
		_pose_time = 0.0


## Swings the doors for the time gone since the last pose frame.
func _animate(delta: float) -> void:
	if _opening_left > 0.0:
		# Rattling harder and harder, with a blow from inside now and then.
		var share: float = 1.0 - _opening_left / rattle_time
		if glow != null:
			glow.light_energy = _glow_energy * (1.0 + glow_per_wisp * kills) * (1.0 + share * randf_range(1.0, 3.0))
		_blow_wait -= delta
		if _blow_wait <= 0.0:
			_blow_wait = 0.4
			rattle_sound.play_at(get_parent(), door_point(), 0.8 + share * 0.4)
	if doors == null:
		return
	var wanted: float = door_swing if boss != null or is_done else 0.0
	var weight: float = 1.0 - exp(-door_speed * delta)
	if _opening_left > 0.0:
		wanted = randf_range(0.0, 0.16) * (1.5 - _opening_left / rattle_time)
		weight = 1.0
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


## The doors burst open and the boss comes out.
func _raise() -> void:
	boss = boss_scene.instantiate() as Enemy
	get_parent().add_child(boss)
	boss.global_position = global_position
	boss.facing_yaw = atan2(-global_basis.z.x, -global_basis.z.z)
	boss.reset_physics_interpolation()
	boss.enter(global_position + global_basis.z * walk_distance, walk_time, stand_time)
	_come_out()
	if WorldLink.current() != null:
		WorldLink.tell(self, &"risen", [WorldLink.current().ref(boss)])


func _come_out() -> void:
	_opening_left = 0.0
	_shockwave()
	Stats.find_in(boss).died.connect(_on_boss_died)
	boss_sound.play_at(get_parent(), door_point(), 0.7)
	for node: Node in get_tree().get_nodes_in_group(Player.GROUP):
		(node as Player).inventory.message.emit("The %s rises!" % boss.record_name)
	risen.emit(boss)


## Throws every player, familiar and physics object around away from the doors. Nobody is hurt.
func _shockwave() -> void:
	var from: Vector3 = global_position - global_basis.z * wave_depth
	var struck: Array[Node3D] = HitQuery.find_bodies(get_world_3d(), door_point(), wave_radius, door_point(), PROPS_MASK, [])
	for node: Node in get_tree().get_nodes_in_group(Enemy.PREY):
		if (node as Node3D).global_position.distance_to(global_position) <= wave_radius:
			struck.append(node as Node3D)
	for body: Node3D in struck:
		Knockback.push(body, Knockback.velocity_for(HitQuery.center_of(body) - from, wave_radius + wave_depth, wave_speed), false)
	Explosion.spawn(get_parent(), door_point(), 3.5, rise_colors)
	Pulse.spawn(get_parent(), global_position, wave_radius, rise_colors[1])
	burst_sound.play_at(get_parent(), door_point(), 0.8)


func _on_boss_died() -> void:
	is_done = true
	for child: Node in watched.get_children():
		if child is Enemy:
			(child as Enemy).respawns = false
	# With friends the host's portal is everyone's.
	if NetSession.decides(self):
		portal = TeleportDoor.open_beside(boss, get_parent(), portal_side, portal_distance, portal_destination, portal_text)
	fallen.emit(boss)

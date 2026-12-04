class_name DungeonRoom
extends Node3D
## One room of a generated dungeon (see [DungeonLayout]): a fenced area made of [member cells] around
## this node, with a door in the middle of every cell edge on its outline. The layout [method open]s
## the doors it uses before the room enters the tree; a door that a passage leads on from gets a
## [FlameWall]. Its [EnemySpawn]s are rolled when the dungeon starts. Its sleeping enemies wake when a
## player is past the halfway mark from the door they came in by; then the flame walls burn until no
## enemy inside it stands, and in the boss's room until the boss has fallen. Its enemies never come
## back.

## Once, on every machine, when it is cleared.
signal cleared

enum Side { NORTH = 1, EAST = 2, SOUTH = 4, WEST = 8 }

## A way in or out: the middle of a cell edge on the outline, in the room's space (x, z).
class Door:
	var point: Vector2
	## Outwards, one of the four directions.
	var out: Vector2

	func _init(at: Vector2, outwards: Vector2) -> void:
		point = at
		out = outwards

	## Which side it is on, see [enum Side].
	func side() -> int:
		if out.y < -0.5:
			return DungeonRoom.Side.NORTH
		if out.x > 0.5:
			return DungeonRoom.Side.EAST
		if out.y > 0.5:
			return DungeonRoom.Side.SOUTH
		return DungeonRoom.Side.WEST

## Rooms of one kind are never in the same run.
@export var kind: StringName = &""
## Wakes by itself when a player crosses its halfway mark or nears a way out. Off for a room whose
## fight is optional and begins with its [member trigger] (the ghastly room's chest).
@export var wakes_by_itself: bool = true
## Optional: a chest whose opening wakes the room.
@export var trigger: LootChest
## A player this close (m) to a way out other than the one they came in by wakes the room too, so
## nobody slips along its edge to the next door.
@export var exit_reach: float = 10.0
@export var size: Vector2 = Vector2(40.0, 40.0)
## Rectangles (x, z) around this node that make up the room, like the three of an L; empty for one
## rectangle of [member size].
@export var cells: Array[Rect2] = []
## Sides whose doors may be used, see [enum Side]. The boss's room is entered from the south only.
@export_flags("North", "East", "South", "West") var door_sides: int = 15
## Holes (x, z) in the ground this room needs, like the mass grave's pit: the [DungeonLayout] leaves the
## ground out there, and the room brings its own floor and walls below.
@export var pits: Array[Rect2] = []
## The boss's room, at the end of the main way.
@export var is_final: bool = false
## A run may start in it: entered from the south at the portal, the spawn 6 m in. Not for a room whose
## south door leads up a ramp (the mass grave).
@export var can_be_first: bool = true
## How wide its flame walls are: an island's span the sand beside its bridge too, where one could wade round.
@export var wall_width: float = 4.6
## Ticks between two looks at whether it is cleared.
@export var clear_check_ticks: int = 10
## Cells of its [RoomPaths] surveyed each tick, once a player is in it.
@export var survey_per_tick: int = 60

const GROUP: StringName = &"dungeon_rooms"

var is_awake: bool = false
var is_cleared: bool = false
## The ways through it for its enemies, null until a player came in.
var paths: RoomPaths
## The doors the layout opened, and of those the ones with a flame wall.
var used: Array[Door] = []
var walls: Array[FlameWall] = []

var _doors: Array[Door] = []
## The door each player in it came in by, by instance id.
var _entered_by: Dictionary[int, Door] = {}
var _check_in: int = 0


func _enter_tree() -> void:
	# Before the fence builds itself: its outline and the gaps it leaves.
	var fence: GraveFence = get_node_or_null("Fence") as GraveFence
	if fence != null and fence.doors.is_empty():
		fence.cells = all_cells()
		var gaps: PackedVector2Array = []
		for door: Door in (used if not used.is_empty() else doors()):
			gaps.append(door.point)
		fence.doors = gaps


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(WorldLink.STATE_GROUP)
	if trigger != null:
		trigger.opened.connect(wake)


func _physics_process(_delta: float) -> void:
	# In a friend's game the host knows when it wakes and when it is cleared.
	if is_cleared or NetSession.is_guest():
		return
	if paths == null and (is_awake or not _entered_by.is_empty()):
		paths = RoomPaths.new(self)
	if paths != null and not paths.is_ready():
		paths.survey(get_world_3d().direct_space_state, survey_per_tick)
	if not is_awake:
		_watch_players()
		return
	_check_in -= 1
	if _check_in <= 0:
		_check_in = clear_check_ticks
		if _is_clear():
			_clear()


## The rectangles of the room (x, z) in its own space.
func all_cells() -> Array[Rect2]:
	if not cells.is_empty():
		return cells
	return [Rect2(-size * 0.5, size)]


## Its rectangles on the ground (x, z), in its parent's space.
func areas() -> Array[Rect2]:
	var found: Array[Rect2] = []
	for cell: Rect2 in all_cells():
		found.append(Rect2(cell.position + Vector2(position.x, position.z), cell.size))
	return found


## Every door it may use, in its own space.
func doors() -> Array[Door]:
	if _doors.is_empty():
		_doors = doors_of(all_cells(), door_sides)
	return _doors


## The doors of a room made of [param room_cells]: the middle of every cell edge that no other cell
## shares, on the [param sides] allowed.
static func doors_of(room_cells: Array[Rect2], sides: int) -> Array[Door]:
	var found: Array[Door] = []
	for cell: Rect2 in room_cells:
		var middle: Vector2 = cell.get_center()
		var edges: Array[Door] = [Door.new(Vector2(middle.x, cell.position.y), Vector2(0.0, -1.0)), Door.new(Vector2(cell.end.x, middle.y), Vector2(1.0, 0.0)),
			Door.new(Vector2(middle.x, cell.end.y), Vector2(0.0, 1.0)), Door.new(Vector2(cell.position.x, middle.y), Vector2(-1.0, 0.0))]
		for door: Door in edges:
			if (sides & door.side()) == 0:
				continue
			var beyond: Vector2 = door.point + door.out * 0.5
			if not room_cells.any(func(other: Rect2) -> bool: return other.has_point(beyond)):
				found.append(door)
	return found


## Opens [param ways] (doors of [method doors]) before it enters the tree; [param walled] of them get a
## flame wall.
func open(ways: Array[Door], walled: Array[Door]) -> void:
	used = ways
	for door: Door in walled:
		var wall: FlameWall = FlameWall.new()
		wall.name = "FlameWall%d" % (walls.size() + 1)
		wall.position = Vector3(door.point.x, 0.0, door.point.y)
		wall.room = self
		wall.width = wall_width
		if door.out.x != 0.0:
			wall.rotation.y = PI * 0.5
		add_child(wall)
		walls.append(wall)


## Returns the room a point of the world is in, or null.
static func room_at(tree: SceneTree, point: Vector3) -> DungeonRoom:
	for node: Node in tree.get_nodes_in_group(GROUP):
		if (node as DungeonRoom).is_inside(point):
			return node as DungeonRoom
	return null


## Returns true if a point (x, z) in its own space is in one of its cells.
func has_point(at: Vector2) -> bool:
	return all_cells().any(func(cell: Rect2) -> bool: return cell.has_point(at))


## The same for a point in the world.
func is_inside(point: Vector3) -> bool:
	return has_point(_flat(point))


## Wakes its sleeping enemies and lights its flame walls, once.
func wake() -> void:
	if is_awake or is_cleared:
		return
	if NetSession.is_guest():
		WorldLink.ask(self, &"wake")
		return
	is_awake = true
	var awakening: Awakening = get_node_or_null("Awakening") as Awakening
	if awakening != null:
		awakening.wake()
	_light_walls()
	WorldLink.tell_state(self)


func _light_walls() -> void:
	for wall: FlameWall in walls:
		wall.light()


## A friend opened the chest that wakes it.
func take_ask(_by: Player, what: StringName, _args: Array) -> void:
	if what == &"wake":
		wake()


func net_state() -> Array:
	return [is_awake, is_cleared] if is_awake else []


func take_net_state(state: Array) -> void:
	if not NetCheck.fits(state, [TYPE_BOOL, TYPE_BOOL]):
		return
	if state[0] and not is_awake:
		is_awake = true
		_light_walls()
	if state[1] and not is_cleared:
		_clear()


## Every place an enemy is rolled for.
func spawns() -> Array[EnemySpawn]:
	var found: Array[EnemySpawn] = []
	for node: Node in find_children("*", "EnemySpawn", true, false):
		found.append(node as EnemySpawn)
	return found


func _watch_players() -> void:
	for node: Node in get_tree().get_nodes_in_group(Player.GROUP):
		var player: Node3D = node as Node3D
		var key: int = player.get_instance_id()
		var at: Vector2 = _flat(player.global_position)
		if not has_point(at):
			_entered_by.erase(key)
			continue
		if not _entered_by.has(key):
			_entered_by[key] = _nearest_door(at)
		if not wakes_by_itself:
			continue
		var door: Door = _entered_by[key]
		if door != null and (at - door.point).dot(-door.out) >= _depth_from(door) * 0.5:
			wake()
			return
		for other: Door in (used if not used.is_empty() else doors()):
			if other != door and at.distance_to(other.point) <= exit_reach:
				wake()
				return


func _nearest_door(at: Vector2) -> Door:
	var best: Door = null
	for door: Door in (used if not used.is_empty() else doors()):
		if best == null or at.distance_to(door.point) < at.distance_to(best.point):
			best = door
	return best


## How far the room reaches inwards from a door: to the farthest cell edge that way.
func _depth_from(door: Door) -> float:
	var depth: float = 0.0
	for cell: Rect2 in all_cells():
		for corner: Vector2 in [cell.position, cell.end]:
			depth = maxf(depth, (corner - door.point).dot(-door.out))
	return depth


## Cleared when no enemy inside its cells stands, and for the boss's room once the boss has fallen.
## Enemies that left it do not hold it: nobody could reach them through the flames.
func _is_clear() -> bool:
	for node: Node in find_children("*", "Enemy", true, false):
		var enemy: Enemy = node as Enemy
		if not enemy.is_down() and not enemy.is_queued_for_deletion() and has_point(_flat(enemy.global_position)):
			return false
	var encounter: BossEncounter = get_node_or_null("BossEncounter") as BossEncounter
	return encounter == null or encounter.is_done


func _clear() -> void:
	is_cleared = true
	for wall: FlameWall in walls:
		wall.put_out()
	WorldLink.tell_state(self)
	cleared.emit()


func _flat(point: Vector3) -> Vector2:
	var local: Vector3 = to_local(point)
	return Vector2(local.x, local.z)

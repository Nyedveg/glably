class_name DungeonLayout
extends Node3D
## Builds one run of a dungeon from [member rooms] and [member final_room]: [member min_rooms] to
## [member max_rooms] rooms, each of another kind. A main way leads from the first room, entered by its
## south door at this node, to the boss's room; a branch of [member min_branch] to [member max_branch]
## rooms leaves it somewhere between and ends in a dead end. Rooms join door to door through a
## [member passage] (or one of [member passages]) turned their way and keep [member spacing] apart
## elsewhere. Without a [member final_room] the main way ends in an ordinary room, and a portal
## [member home] opens in it once it is cleared. All of it is drawn with the run's generator before a room
## is added, starting again when a draw runs into a dead end of its own. It sizes [member ground], grows a
## [DeadForest] around it all (unless [member tree_density] is 0) and gives [member map_display] its
## bounds before the shell is ready, so it must come before "Shell" in the map. On the first physics
## tick it rolls every [EnemySpawn] for the players in the map (see [DungeonScaling]); bosses grow the
## same way when they rise. It also seeds the rooms' [DugGrave]s, fills their [LootChest]s and caps
## what their breakables drop at [member rank].

## A room as drawn: which scene, where its origin lies (x, z) and the doors it uses.
class Plan:
	var scene: PackedScene
	var kind: StringName
	var can_be_first: bool = true
	var cells: Array[Rect2] = []
	var doors: Array[DungeonRoom.Door] = []
	var at: Vector2 = Vector2.ZERO
	var used: Array[DungeonRoom.Door] = []
	var walled: Array[DungeonRoom.Door] = []

	## Its cells in the layout's space.
	func areas() -> Array[Rect2]:
		var found: Array[Rect2] = []
		for cell: Rect2 in cells:
			found.append(Rect2(cell.position + at, cell.size))
		return found

## A passage between two rooms, from a door of [member from] to one of [member to].
class Link:
	var from: DungeonRoom
	var to: DungeonRoom
	## Where it starts (x, z, in the layout's space), the way it runs, and its area.
	var start: Vector2
	var out: Vector2
	var area: Rect2

@export var rooms: Array[PackedScene] = []
## The boss's room at the end of the main way; empty for one of [member rooms] with a portal home.
@export var final_room: PackedScene
## Where the portal opens in the last room without a boss: at its "PortalSpot", else its middle.
@export_file("*.tscn") var home: String = "res://scenes/maps/estate.tscn"
@export var home_text: String = "Glably's Estate"
## Rooms in a run, the boss's and the branch's included, at most one more than there are kinds.
@export var min_rooms: int = 8
@export var max_rooms: int = 10
## Rooms of the branch that ends in a dead end.
@export var min_branch: int = 1
@export var max_branch: int = 2
## The dungeon's rank, as a tier rank (0 is F): what its pots and graves drop at most.
@export var rank: int = 0
## 0 draws one when the map loads, or takes the host's in a friend's game; tests fix it.
@export var layout_seed: int = 0
## What an [EnemySpawn] without a pool of its own may roll.
@export var pool: Array[PackedScene] = []
@export var scaling: DungeonScaling
@export var passage: PackedScene
## Passages drawn from for each link instead of [member passage], when there are any.
@export var passages: Array[PackedScene] = []
@export var passage_length: float = 6.0
@export var passage_width: float = 4.5
## How far apart rooms keep where no passage joins them.
@export var spacing: float = 6.0
## Kept free south of the first room's south door: the way in (x across, z deep).
@export var arrival_room: Vector2 = Vector2(14.0, 12.0)
## A path reaches this far into a room from each door in use; 0 lays none.
@export var path_length: float = 10.0
@export var path_material: Material = preload("res://resources/materials/slate.tres")
## Draws tried before giving up.
@export var attempts: int = 80
@export var ground: BlockoutBox
@export var map_display: MapDisplay
## Players to scale for; 0 counts those in the map on the first tick (tests set it).
@export var players: int = 0
## How far the forest reaches beyond the dungeon, and trees per square metre of it.
@export var forest_margin: float = 45.0
@export var tree_density: float = 0.023
## How far the rooms' meshes and the forest are drawn, past the fog's end: a run is long, and what
## lies further behind the trees only costs.
@export var draw_distance: float = 90.0
## A room with no player this near its cells pauses, with everything in it (enemies, props, flames):
## the far rooms of a run only cost. 0 never pauses (tests that watch a room from afar).
@export var pause_distance: float = 45.0
## Ticks between two looks at which rooms are near.
@export var pause_check_ticks: int = 30

## The rooms of this run: the main way from the first to the boss's, then the branch.
var placed: Array[DungeonRoom] = []
var main_way: Array[DungeonRoom] = []
## From the room after the one it leaves to the dead end.
var branch: Array[DungeonRoom] = []
var links: Array[Link] = []
## Every area that is walked on: room cells and passages (x, z).
var areas: Array[Rect2] = []
## The players it was scaled for, once started.
var player_count: int = 1
var random: RandomNumberGenerator = RandomNumberGenerator.new()

var _started: bool = false
var _pause_check: int = 0
var _weights: Dictionary[PackedScene, int] = {}
var _shapes: Dictionary[PackedScene, Plan] = {}
var _plans: Array[Plan] = []
## Each [from, door, to, door, area] of a passage drawn.
var _joins: Array[Array] = []
var _main_count: int = 0


func _ready() -> void:
	if NetSession.current != null and NetSession.current.invitation.get("seed") is int:
		# With friends: the same rooms and the same rolls on every machine.
		layout_seed = NetSession.current.invitation["seed"]
		players = clampi(NetCheck.whole(NetSession.current.invitation.get("players")), 0, NetSession.MAX_PLAYERS)
	if layout_seed == 0:
		layout_seed = randi()
	random.seed = layout_seed
	var drawn: bool = false
	for attempt: int in attempts:
		if _draw():
			drawn = true
			break
	assert(drawn, "No dungeon could be drawn from these rooms")
	_build()
	var whole: Rect2 = bounds()
	if ground != null:
		_lay_ground(whole.grow(forest_margin + 20.0))
	if map_display != null:
		map_display.bounds = whole.grow(4.0)
	if tree_density > 0.0:
		_grow_forest(whole)
	_prepare_rooms()


func _physics_process(_delta: float) -> void:
	if _started:
		_pause_check -= 1
		if pause_distance > 0.0 and _pause_check <= 0:
			_pause_check = pause_check_ticks
			_pause_far_rooms()
		return
	_started = true
	player_count = players if players > 0 else maxi(get_tree().get_nodes_in_group(Player.GROUP).size(), 1)
	LootDropper.party_bonus = scaling.drops_bonus(player_count)
	if NetSession.is_guest():
		# The enemies are the host's, see [WorldLink].
		return
	for room: DungeonRoom in placed:
		for spawn: EnemySpawn in room.spawns():
			_spawn(spawn)
	for node: Node in find_children("*", "BossEncounter", true, false):
		(node as BossEncounter).risen.connect(_on_boss_risen)


## The ground under [param whole] (x, z): [member ground], and where rooms have pits further boxes like
## it round them.
func _lay_ground(whole: Rect2) -> void:
	var pieces: Array[Rect2] = [whole]
	for room: DungeonRoom in placed:
		for pit: Rect2 in room.pits:
			var hole: Rect2 = Rect2(pit.position + Vector2(room.position.x, room.position.z), pit.size)
			var left: Array[Rect2] = []
			for piece: Rect2 in pieces:
				left.append_array(cut_out(piece, hole))
			pieces = left
	for i: int in pieces.size():
		var box: BlockoutBox = ground
		if i > 0:
			box = BlockoutBox.new()
			box.name = "Ground%d" % (i + 1)
			box.material = ground.material
		box.size = Vector3(pieces[i].size.x, ground.size.y, pieces[i].size.y)
		var middle: Vector2 = pieces[i].get_center()
		box.position = Vector3(middle.x, ground.position.y, middle.y)
		if i > 0:
			add_child(box)


## What is left of [param area] without [param hole], as rectangles.
static func cut_out(area: Rect2, hole: Rect2) -> Array[Rect2]:
	var inner: Rect2 = area.intersection(hole)
	if not inner.has_area():
		return [area]
	var left: Array[Rect2] = [
		Rect2(area.position, Vector2(area.size.x, inner.position.y - area.position.y)),
		Rect2(Vector2(area.position.x, inner.end.y), Vector2(area.size.x, area.end.y - inner.end.y)),
		Rect2(Vector2(area.position.x, inner.position.y), Vector2(inner.position.x - area.position.x, inner.size.y)),
		Rect2(Vector2(inner.end.x, inner.position.y), Vector2(area.end.x - inner.end.x, inner.size.y)),
	]
	return left.filter(func(piece: Rect2) -> bool: return piece.has_area())


## Pauses every room that no player is within [member pause_distance] of, and lets the others run.
## A dungeon's sleepers stay paused on their own until they rise.
func _pause_far_rooms() -> void:
	var spots: Array[Vector2] = []
	for node: Node in get_tree().get_nodes_in_group(Player.GROUP):
		var local: Vector3 = to_local((node as Node3D).global_position)
		spots.append(Vector2(local.x, local.z))
	for room: DungeonRoom in placed:
		var near: bool = room.areas().any(func(cell: Rect2) -> bool:
			var reach: Rect2 = cell.grow(pause_distance)
			return spots.any(func(spot: Vector2) -> bool: return reach.has_point(spot)))
		room.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED


## Everything that is walked on, as one rectangle (x, z).
func bounds() -> Rect2:
	var whole: Rect2 = areas[0]
	for area: Rect2 in areas:
		whole = whole.merge(area)
	return whole


## Adds an enemy rolled by weight from [param choices] ([member pool] when empty) at [param where] in
## [param parent], grown for the players this run was scaled for; one that comes in a bunch
## ([member Enemy.bunch]) brings the others, and the first is returned. Also for enemies that come later,
## like one climbing out of a [DugGrave]. Nothing in a dungeon comes back once knocked out.
func add_enemy(choices: Array[PackedScene], where: Vector3, parent: Node, dormant: bool = false, posted: bool = false) -> Enemy:
	if choices.is_empty():
		choices = pool
	var weights: Array[int] = []
	for scene: PackedScene in choices:
		weights.append(_weight_of(scene))
	var chosen: PackedScene = choices[scaling.pick(weights, player_count, random)]
	var first: Enemy = _add_one(chosen, where, parent, dormant, posted)
	for i: int in range(1, first.bunch):
		_add_one(chosen, where + Enemy.beside(i, first.bunch), parent, dormant, posted)
	return first


func _add_one(scene: PackedScene, where: Vector3, parent: Node, dormant: bool, posted: bool) -> Enemy:
	var enemy: Enemy = scene.instantiate() as Enemy
	enemy.dormant = dormant
	enemy.posted = posted
	enemy.respawns = false
	enemy.position = where
	parent.add_child(enemy)
	enemy.reset_physics_interpolation()
	enemy.strengthen(scaling.health_factor(player_count), scaling.damage_bonus(player_count), scaling.pace_bonus(player_count))
	# A run has dozens lying under the ground: they do nothing until they rise.
	if dormant:
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
	return enemy


# --- Drawing the run ---

## One try at the whole run; false when it ran into a corner.
func _draw() -> bool:
	_plans.clear()
	_joins.clear()
	var kinds: Array[StringName] = []
	for scene: PackedScene in rooms:
		if not _shape_of(scene).kind in kinds:
			kinds.append(_shape_of(scene).kind)
	var total: int = clampi(random.randi_range(min_rooms, max_rooms), 2, kinds.size() + 1)
	var branch_size: int = clampi(random.randi_range(min_branch, max_branch), 0, maxi(total - 3, 0))
	_main_count = total - branch_size
	var used_kinds: Array[StringName] = []
	if not _place_first(used_kinds):
		return false
	for i: int in range(1, _main_count):
		var choices: Array[PackedScene] = rooms
		if i == _main_count - 1 and final_room != null:
			choices = [final_room]
		if _attach(_plans[i - 1], choices, used_kinds) == null:
			return false
	if branch_size == 0:
		return true
	for host: Plan in _shuffled(_plans.slice(1, _main_count - 1)):
		var plans_before: int = _plans.size()
		var joins_before: int = _joins.size()
		var kinds_before: int = used_kinds.size()
		var end: Plan = host
		for i: int in branch_size:
			end = _attach(end, rooms, used_kinds)
			if end == null:
				break
		if end != null:
			return true
		_take_back(plans_before, joins_before, kinds_before, used_kinds)
	return false


## The first room, any that may be first and has a south door, with that door at this node: the way in.
func _place_first(used_kinds: Array[StringName]) -> bool:
	for scene: PackedScene in _shuffled(rooms):
		var shape: Plan = _shape_of(scene)
		if not shape.can_be_first:
			continue
		var entries: Array = shape.doors.filter(func(door: DungeonRoom.Door) -> bool: return door.side() == DungeonRoom.Side.SOUTH)
		if entries.is_empty():
			continue
		var entry: DungeonRoom.Door = _shuffled(entries)[0]
		var plan: Plan = _plan_of(shape, -entry.point)
		plan.used.append(entry)
		_plans.append(plan)
		used_kinds.append(shape.kind)
		return true
	return false


## Joins a room of one of [param choices] (a kind not in the run yet) to a free door of [param from]
## through a passage, where it fits. Returns it, or null.
func _attach(from: Plan, choices: Array[PackedScene], used_kinds: Array[StringName]) -> Plan:
	var exits: Array = from.doors.filter(func(door: DungeonRoom.Door) -> bool: return not door in from.used)
	for exit: DungeonRoom.Door in _shuffled(exits):
		var start: Vector2 = from.at + exit.point
		var corridor: Rect2 = _corridor(start, exit.out)
		for scene: PackedScene in _shuffled(choices):
			var shape: Plan = _shape_of(scene)
			if shape.kind in used_kinds:
				continue
			var entries: Array = shape.doors.filter(func(door: DungeonRoom.Door) -> bool: return door.out.is_equal_approx(-exit.out))
			for entry: DungeonRoom.Door in _shuffled(entries):
				var at: Vector2 = start + exit.out * passage_length - entry.point
				if not _fits(shape, at, corridor, from):
					continue
				var plan: Plan = _plan_of(shape, at)
				from.used.append(exit)
				from.walled.append(exit)
				plan.used.append(entry)
				plan.walled.append(entry)
				_plans.append(plan)
				_joins.append([from, exit, plan, entry, corridor])
				used_kinds.append(shape.kind)
				return plan
	return null


## Returns true if a room of [param shape] at [param at] and the passage to it keep clear of the rest.
func _fits(shape: Plan, at: Vector2, corridor: Rect2, from: Plan) -> bool:
	var margin: float = spacing * 0.5 - 0.01
	var arrival: Rect2 = Rect2(-arrival_room.x * 0.5, 0.0, arrival_room.x, arrival_room.y)
	for cell: Rect2 in shape.cells:
		var rect: Rect2 = Rect2(cell.position + at, cell.size)
		if rect.intersects(arrival):
			return false
		for plan: Plan in _plans:
			for other: Rect2 in plan.areas():
				if rect.grow(margin).intersects(other.grow(margin)):
					return false
		for join: Array in _joins:
			if rect.grow(margin).intersects(join[4] as Rect2):
				return false
	# The passage itself: past nothing but the room it leaves.
	var inner: Rect2 = corridor.grow(-0.05)
	for plan: Plan in _plans:
		if plan != from and plan.areas().any(func(other: Rect2) -> bool: return inner.intersects(other)):
			return false
	return not inner.intersects(arrival) and _joins.all(func(join: Array) -> bool: return not inner.intersects(join[4] as Rect2))


## The area of a passage from [param start] along [param out].
func _corridor(start: Vector2, out: Vector2) -> Rect2:
	var across: Vector2 = Vector2(-out.y, out.x) * passage_width * 0.5
	return Rect2(start + across, Vector2.ZERO).expand(start - across + out * passage_length)


## Forgets what was drawn after the given counts, freeing the doors it used.
func _take_back(plans_size: int, joins_size: int, kinds_size: int, used_kinds: Array[StringName]) -> void:
	while _joins.size() > joins_size:
		var join: Array = _joins.pop_back()
		(join[0] as Plan).used.erase(join[1])
		(join[0] as Plan).walled.erase(join[1])
	_plans.resize(plans_size)
	used_kinds.resize(kinds_size)


## A room scene's kind, cells and doors, read from the scene without making it.
func _shape_of(scene: PackedScene) -> Plan:
	if not _shapes.has(scene):
		var defaults: DungeonRoom = DungeonRoom.new()
		var values: Dictionary = {&"kind": defaults.kind, &"size": defaults.size, &"cells": defaults.cells, &"door_sides": defaults.door_sides,
			&"can_be_first": defaults.can_be_first}
		defaults.free()
		var state: SceneState = scene.get_state()
		for i: int in state.get_node_property_count(0):
			if values.has(state.get_node_property_name(0, i)):
				values[state.get_node_property_name(0, i)] = state.get_node_property_value(0, i)
		var shape: Plan = Plan.new()
		shape.scene = scene
		shape.kind = values[&"kind"]
		shape.can_be_first = values[&"can_be_first"]
		var size: Vector2 = values[&"size"]
		shape.cells.assign(values[&"cells"] if not (values[&"cells"] as Array).is_empty() else [Rect2(-size * 0.5, size)])
		shape.doors = DungeonRoom.doors_of(shape.cells, values[&"door_sides"])
		_shapes[scene] = shape
	return _shapes[scene]


func _plan_of(shape: Plan, at: Vector2) -> Plan:
	var plan: Plan = Plan.new()
	plan.scene = shape.scene
	plan.kind = shape.kind
	plan.cells = shape.cells
	plan.doors = shape.doors
	plan.at = at
	return plan


## A copy of [param list] in an order drawn with the run's generator.
func _shuffled(list: Array) -> Array:
	var copy: Array = list.duplicate()
	for i: int in range(copy.size() - 1, 0, -1):
		var j: int = random.randi_range(0, i)
		var kept: Variant = copy[i]
		copy[i] = copy[j]
		copy[j] = kept
	return copy


# --- Building it ---

func _build() -> void:
	for i: int in _plans.size():
		var plan: Plan = _plans[i]
		var room: DungeonRoom = plan.scene.instantiate() as DungeonRoom
		room.position = Vector3(plan.at.x, 0.0, plan.at.y)
		room.open(plan.used, plan.walled)
		# The same on every machine of a game with friends.
		room.name = "Room%d" % placed.size()
		add_child(room)
		placed.append(room)
		if i < _main_count:
			main_way.append(room)
		else:
			branch.append(room)
		areas.append_array(room.areas())
		if path_length > 0.0:
			_lay_paths(room, plan.used)
		for node: Node in room.find_children("*", "MeshInstance3D", true, false):
			(node as MeshInstance3D).visibility_range_end = draw_distance
	for join: Array in _joins:
		var from: Plan = join[0]
		var door: DungeonRoom.Door = join[1]
		var link: Link = Link.new()
		link.from = placed[_plans.find(from)]
		link.to = placed[_plans.find(join[2])]
		link.start = from.at + door.point
		link.out = door.out
		link.area = join[4]
		links.append(link)
		areas.append(link.area)
		var made: Node3D = (passage if passages.is_empty() else passages[random.randi_range(0, passages.size() - 1)]).instantiate() as Node3D
		made.position = Vector3(link.start.x, 0.0, link.start.y)
		made.basis = Basis.looking_at(Vector3(link.out.x, 0.0, link.out.y))
		add_child(made)
		# Patches are never turned (the map reads them square): its path lies square again.
		var path: BlockoutPatch = made.get_node_or_null("Path") as BlockoutPatch
		if path != null and link.out.x != 0.0:
			path.global_basis = Basis.IDENTITY
			path.size = Vector2(path.size.y, path.size.x)
	if final_room == null:
		main_way.back().cleared.connect(_open_home.bind(main_way.back()))


## A short path in from every door in use.
func _lay_paths(room: DungeonRoom, doors: Array[DungeonRoom.Door]) -> void:
	for door: DungeonRoom.Door in doors:
		var path: BlockoutPatch = BlockoutPatch.new()
		path.name = "DoorPath%d" % (doors.find(door) + 1)
		path.material = path_material
		# On whatever floor the room has of its own (the urn crypt's stone).
		path.lies_on = 2
		path.size = Vector2(3.6, path_length) if door.out.x == 0.0 else Vector2(path_length, 3.6)
		var middle: Vector2 = door.point - door.out * path_length * 0.5
		path.position = Vector3(middle.x, 0.02, middle.y)
		room.add_child(path)


func _spawn(spawn: EnemySpawn) -> void:
	spawn.enemy = add_enemy(spawn.pool, spawn.position, spawn.get_parent(), spawn.dormant, spawn.posted)


## Seeds the graves, fills the chests and caps the breakables' loot at the dungeon's rank, all from
## this run's generator.
func _prepare_rooms() -> void:
	for node: Node in find_children("*", "DugGrave", true, false):
		var grave: DugGrave = node as DugGrave
		grave.layout = self
		grave.random.seed = random.randi()
	LootDropper.party_bonus = scaling.drops_bonus(players)
	for node: Node in find_children("*", "LootChest", true, false):
		var stash: RandomNumberGenerator = RandomNumberGenerator.new()
		stash.seed = random.randi()
		(node as LootChest).fill(stash)
	for node: Node in find_children("*", "LootDropper", true, false):
		var dropper: LootDropper = node as LootDropper
		if dropper.get_parent() is Breakable:
			dropper.highest_tier = rank if dropper.highest_tier < 0 else mini(dropper.highest_tier, rank)


## The weight an enemy scene gives its root, read from the scene itself (1 if it keeps the default).
func _weight_of(scene: PackedScene) -> int:
	if not _weights.has(scene):
		var state: SceneState = scene.get_state()
		_weights[scene] = 1
		for i: int in state.get_node_property_count(0):
			if state.get_node_property_name(0, i) == &"weight":
				_weights[scene] = state.get_node_property_value(0, i)
	return _weights[scene]


func _grow_forest(whole: Rect2) -> void:
	var forest: DeadForest = DeadForest.new()
	forest.name = "Forest"
	forest.layout_seed = random.randi()
	forest.draw_distance = draw_distance
	for area: Rect2 in areas:
		forest.clear.append(area.grow(3.0))
	forest.outer = whole.grow(forest_margin)
	var ring: float = forest.outer.get_area()
	for area: Rect2 in forest.clear:
		ring -= area.get_area()
	forest.trees = roundi(ring * tree_density)
	forest.stumps = roundi(forest.trees * 0.16)
	forest.logs = roundi(forest.trees * 0.09)
	forest.stones = roundi(forest.trees * 0.21)
	add_child(forest)


## The way out of a run without a boss, once its last room is cleared. With friends the host's is everyone's.
func _open_home(room: DungeonRoom) -> void:
	if NetSession.decides(self):
		var spot: Node3D = room.get_node_or_null("PortalSpot") as Node3D
		TeleportDoor.open_beside(spot if spot != null else room, room, Vector2.ZERO, 0.0, home, home_text)


func _on_boss_risen(boss: Enemy) -> void:
	boss.strengthen(scaling.boss_health_factor(player_count), scaling.damage_bonus(player_count), scaling.pace_bonus(player_count))

class_name Round29Tests
extends RefCounted
## Round 29, stage A: no wall jumps off invisible walls, the dark transition with the area's name,
## harder skulls and further casters, tombstones broken by those climbing out, the Bone Spoon and the
## boss's items among the graveyard's finds, nothing coming back in a dungeon, the silent room's haze.
## Stage B: rooms of cells with doors on any side, the L, runs of eight rooms with a dead end, fences
## open where doors are used, lanes kept clear, tombstones at spawns, waking at the halfway mark and
## flame walls that hold a room until it is cleared, the boss's until he falls. Between stages: trades
## that fit once paid, gear-only Combine, auto-targeting that leaves pots alone, the Cursed Finger at C,
## the large map on M, the well's roof, and the run's cost: paused far rooms, frozen sleepers, idle
## stats, the forest in tiles. Stylisation: outlines, the ground items' rim, 12 poses a second.
## Stage C: the urn crypt (shelves, lanes, urns, the lane ghosts), the mass grave (a terrace too high to
## vault from the pit, ramps out, never the first room), runs of 8 to 10 rooms.
## Stage D: the sunken bog (poisonous muck, dry stones to hop across), gallows hill (ramps up its three
## terraces to the chest), the mausoleum maze (roofs within a vault, every door leads to the middle),
## twelve kinds.

## Free ground, away from the rest.
const SPOT: Vector3 = Vector3(-30.0, 0.05, 40.0)
## A flat field of its own, far from the test map, for shots across 18 m.
const FIELD: Vector3 = Vector3(-700.0, 0.0, 300.0)
const SKELETON: PackedScene = preload("res://scenes/enemies/skeleton.tscn")
const CASTER: PackedScene = preload("res://scenes/enemies/skeleton_caster.tscn")
const TOMBSTONE: PackedScene = preload("res://scenes/props/graveyard/tombstone.tscn")
const GRAVE: PackedScene = preload("res://scenes/props/graveyard/dug_grave.tscn")
const ROOMS: String = "res://scenes/maps/graveyard/rooms/%s.tscn"
const ROOM_FILES: Array[String] = ["graveyard", "graveyard_long", "graveyard_xl", "graverobber", "haunted_church", "ghastly", "giant_graveyard"]
## Where a run of two rooms is laid out on ground of its own.
const RUN: Vector3 = Vector3(-700.0, 0.0, -600.0)
## Where a single room stands on ground of its own (one at a time).
const LONE: Vector3 = RUN + Vector3(300.0, 0.0, 200.0)

var t: TestRunner
var items: ItemTests
var player: Player


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player


func run() -> void:
	items.clear()
	await _test_invisible_walls()
	await _test_transition()
	_test_area_names()
	_test_skull_numbers()
	await _test_caster_range()
	await _test_tombstone_rise()
	_test_spoon()
	await _test_finds()
	_test_haze()
	_test_doors()
	_test_runs()
	await _test_fence_gaps()
	_test_lanes()
	_test_spawn_stones()
	await _test_halfway_and_flames()
	_test_trades_that_fit()
	_test_gear_only_combine()
	await _test_targets_leave_pots()
	_test_finger_and_well()
	_test_large_map()
	await _test_paused_rooms()
	await _test_outlines()
	await _test_pose_rate()
	_test_urn_crypt()
	await _test_lane_ghost()
	await _test_urns()
	await _test_crypt_clears()
	await _test_mass_grave()
	_test_runs_of_nine()
	_test_bog_layout()
	await _test_bog_poison()
	await _test_gallows()
	_test_maze_layout()
	await _test_maze_roofs()
	_test_runs_of_twelve()
	await t.place(TestRunner.OPEN_GROUND)
	items.clear()


# --- Movement ---

func _test_invisible_walls() -> void:
	var wall: StaticBody3D = StaticBody3D.new()
	wall.collision_layer = HitQuery.BOUNDS_MASK
	wall.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.6, 12.0, 8.0)
	shape.shape = box
	wall.add_child(shape)
	wall.position = SPOT + Vector3(2.0, 5.0, 0.0)
	player.get_parent().add_child(wall)
	# Its face is at x + 1.7; the single wall's test hangs 0.45 m off its face.
	var beside: Vector3 = SPOT + Vector3(1.25, 4.5, 0.0)
	await t.place(beside, false)
	var slid: bool = await t.step_until(func() -> bool: return t.state() == MovementState.WALL_SLIDE, 20)
	t.check("an invisible wall is nothing to slide down or jump off", not slid and not t.motor.wall.is_touching(), t.state())
	wall.collision_layer = HitQuery.WORLD_MASK
	await t.place(beside, false)
	slid = await t.step_until(func() -> bool: return t.state() == MovementState.WALL_SLIDE, 20)
	t.check("the same wall seen is one", slid, t.state())
	wall.queue_free()
	await t.place(SPOT)


# --- Travel ---

func _test_transition() -> void:
	var fade: AreaTransition = AreaTransition.begin(player.get_tree())
	var dark: Array[int] = [0]
	fade.went_dark.connect(func() -> void: dark[0] += 1)
	await t.step(2)
	var darkening: bool = fade.darkness > 0.0 and fade.darkness < 1.0
	var black: bool = await t.step_until(func() -> bool: return fade.phase == AreaTransition.Phase.DARK, 60)
	t.check("going through a door, the screen goes dark first, over everything", darkening and black and dark[0] == 1 and fade.darkness == 1.0
		and fade.layer > 8 and fade.get_parent() == player.get_tree().root, [fade.darkness, dark[0]])
	fade.arrive("Haunted Graveyard")
	await t.step(12)
	t.check("then the dark fades out under the area's name", fade.title == "Haunted Graveyard" and fade.darkness < 1.0 and fade.darkness > 0.0, fade.darkness)
	var id: int = fade.get_instance_id()
	var gone: bool = await t.step_until(func() -> bool: return not is_instance_id_valid(id), int((fade.fade_in_time + fade.title_time) * 60.0) + 30)
	t.check("and it is gone once the name has faded", gone, "")


func _test_area_names() -> void:
	var names: Dictionary[String, String] = {}
	for map: String in ["estate", "graveyard", "test_map"]:
		var state: SceneState = (load("res://scenes/maps/%s.tscn" % map) as PackedScene).get_state()
		for node: int in state.get_node_count():
			if state.get_node_name(node) != &"Shell":
				continue
			for i: int in state.get_node_property_count(node):
				if state.get_node_property_name(node, i) == &"area_name":
					names[map] = state.get_node_property_value(node, i)
	t.check("every map has a name to arrive under", names.get("estate", "") == "Glably's Estate" and names.get("graveyard", "") == "Haunted Graveyard"
		and names.get("test_map", "") == "Testing Grounds", names)


# --- Skulls and casters ---

func _test_skull_numbers() -> void:
	var caster: SkeletonArcher = CASTER.instantiate() as SkeletonArcher
	var necro: Necromancer = (load("res://scenes/enemies/necromancer.tscn") as PackedScene).instantiate() as Necromancer
	var stone: Breakable = TOMBSTONE.instantiate() as Breakable
	var church: Node3D = (load("res://scenes/props/graveyard/church.tscn") as PackedScene).instantiate() as Node3D
	var belfry: PracticeTurret = church.get_node("Belfry/Skulls") as PracticeTurret
	var player_skull: ProjectileData = load("res://resources/projectiles/flaming_skull.tres") as ProjectileData
	t.check("the enemies' flaming skulls hit for 18, the player's Scroll of Skulls as before", is_equal_approx(caster.damage, 18.0) and is_equal_approx(necro.skull_damage, 18.0)
		and is_equal_approx(stone.stray_damage, 18.0) and is_equal_approx(belfry.projectile.damage, 18.0) and is_equal_approx(player_skull.damage, 12.0),
		[caster.damage, necro.skull_damage, stone.stray_damage, belfry.projectile.damage, player_skull.damage])
	t.check("casters see 26 m and shoot from 20 m, the belfry from 34 m", is_equal_approx(caster.sight, 26.0) and is_equal_approx(caster.far, 18.0) and is_equal_approx(caster.near, 8.0)
		and is_equal_approx(belfry.reach, 34.0) and belfry.projectile.homing_range >= 30.0, [caster.sight, caster.far, belfry.reach])
	for node: Node in [caster, necro, stone, church]:
		node.free()


func _test_caster_range() -> void:
	var ground: BlockoutBox = BlockoutBox.new()
	ground.size = Vector3(60.0, 2.0, 60.0)
	ground.position = FIELD + Vector3(0.0, -2.0, 0.0)
	player.get_parent().add_child(ground)
	await t.place(FIELD + Vector3(0.0, 0.05, 10.0))
	var caster: Enemy = CASTER.instantiate() as Enemy
	caster.respawns = false
	caster.posted = true
	caster.position = FIELD + Vector3(0.0, 0.05, -8.0)
	player.get_parent().add_child(caster)
	caster.reset_physics_interpolation()
	var shots: Array[Projectile] = []
	var count: Callable = func(node: Node) -> void:
		if node is Projectile:
			shots.append(node as Projectile)
	player.get_parent().child_entered_tree.connect(count)
	var shot: bool = await t.step_until(func() -> bool: return not shots.is_empty(), 150)
	player.get_parent().child_entered_tree.disconnect(count)
	t.check("a Skeleton Caster 18 m away shoots its skulls", shot, shots.size())
	caster.queue_free()
	for skull: Variant in shots:
		if is_instance_valid(skull):
			(skull as Node).queue_free()
	ground.queue_free()
	player.stats.reset()
	await t.place(SPOT)


# --- Tombstones ---

func _test_tombstone_rise() -> void:
	await t.place(SPOT)
	var parent: Node = player.get_parent()
	var near_stone: Breakable = _add(TOMBSTONE, Vector3(0.0, 0.0, -7.0)) as Breakable
	var far_stone: Breakable = _add(TOMBSTONE, Vector3(5.0, 0.0, -7.0)) as Breakable
	var skeleton: Enemy = SKELETON.instantiate() as Enemy
	skeleton.dormant = true
	skeleton.respawns = false
	skeleton.position = SPOT + Vector3(0.0, 0.0, -6.0)
	parent.add_child(skeleton)
	await t.step(2)
	var shots: Array[Projectile] = []
	var count: Callable = func(node: Node) -> void:
		if node is Projectile:
			shots.append(node as Projectile)
	parent.child_entered_tree.connect(count)
	skeleton.rise()
	await t.step(3)
	parent.child_entered_tree.disconnect(count)
	var toward: Vector3 = (HitQuery.center_of(player) - near_stone.global_position).normalized()
	t.check("a skeleton climbing out breaks the tombstone it rises at, and its skull flies at the player at once", near_stone.is_broken() and not far_stone.is_broken()
		and shots.size() == 1 and shots[0].velocity.normalized().dot(toward) > 0.8, [near_stone.is_broken(), far_stone.is_broken(), shots.size()])
	for node: Variant in shots:
		if is_instance_valid(node):
			(node as Node).queue_free()
	for node: Node in [near_stone, far_stone, skeleton]:
		node.queue_free()
	player.stats.reset()
	await t.step(2)


# --- Loot ---

func _test_spoon() -> void:
	var common: LootTable = load("res://resources/loot/dummy_loot.tres") as LootTable
	var spoon_table: LootTable = load("res://resources/loot/skeleton_rares.tres") as LootTable
	var droppers: Array[String] = []
	for kind: String in ["skeleton", "skeleton_archer", "skeleton_bull", "skeleton_caster"]:
		var enemy: Node = (load("res://scenes/enemies/%s.tscn" % kind) as PackedScene).instantiate()
		var dropper: LootDropper = enemy.get_node_or_null("SpoonDropper") as LootDropper
		if dropper != null and dropper.table == spoon_table:
			droppers.append(kind)
		enemy.free()
	t.check("the Bone Spoon is no common drop: the four skeletons drop it now and then", common.entries.all(func(entry: LootEntry) -> bool: return entry.item.id != &"bone_spoon")
		and spoon_table.entries.size() == 1 and spoon_table.entries[0].item.id == &"bone_spoon" and spoon_table.amount > 0.0 and spoon_table.amount <= 0.05 and droppers.size() == 4, droppers)


func _test_finds() -> void:
	var finds: LootTable = load("res://resources/loot/graveyard_finds.tres") as LootTable
	var ids: Array[StringName] = []
	for entry: LootEntry in finds.entries:
		ids.append(entry.item.id)
	t.check("the graveyard's finds may be the boss's items or the Bone Spoon, seldom", &"budget_phylactery" in ids and &"scroll_of_skulls" in ids and &"bone_crusher" in ids
		and &"bone_spoon" in ids and finds.amount > 0.0 and finds.amount <= 0.1, ids)
	var grave: DugGrave = GRAVE.instantiate() as DugGrave
	t.check("dug graves roll them first", grave.rares == finds, "")
	# A grave that always finds one of them, in a dungeon of rank 1 (E).
	var sure: LootTable = finds.duplicate() as LootTable
	sure.amount = 1.0
	grave.rares = sure
	grave.item_chance = 1.0
	var layout: DungeonLayout = DungeonLayout.new()
	layout.rank = 1
	grave.position = SPOT + Vector3(0.0, 0.0, -5.0)
	player.get_parent().add_child(grave)
	await t.step(2)
	grave.layout = layout
	grave.search(player)
	await t.step(2)
	var found: Array[ItemInstance] = []
	for node: Node in player.get_tree().get_nodes_in_group(WorldItem.GROUP):
		var world_item: WorldItem = node as WorldItem
		if world_item.global_position.distance_to(grave.global_position) < 4.0:
			found.append(world_item.item)
			world_item.queue_free()
	t.check("so a grave may give a boss's item at its own tier, or the spoon at most of the dungeon's rank", found.size() == 1 and found[0].data.id in ids
		and (found[0].quality.rank <= 1 or found[0].quality == found[0].data.boss_tier),
		found.map(func(item: ItemInstance) -> String: return item.title()))
	grave.queue_free()
	layout.free()
	var room: Node = (load(ROOMS % "ghastly") as PackedScene).instantiate()
	var pots: Array[Node] = room.get_node("Props").get_children().filter(func(node: Node) -> bool: return node.name.begins_with("Pot"))
	t.check("and so may the ghastly room's pots", pots.size() == 8 and pots.all(func(pot: Node) -> bool:
		var dropper: LootDropper = pot.get_node_or_null("RareDropper") as LootDropper
		return dropper != null and dropper.table == finds), pots.size())
	room.free()


# --- The silent room ---

func _test_haze() -> void:
	var room: Node = (load(ROOMS % "ghastly") as PackedScene).instantiate()
	var haze: Node = room.get_node_or_null("Haze")
	var curtains: Array[Node] = haze.get_children().filter(func(node: Node) -> bool: return node is MeshInstance3D) if haze != null else []
	var motes: CPUParticles3D = haze.get_node_or_null("Motes") as CPUParticles3D if haze != null else null
	var shader: Shader = load("res://shaders/haze.gdshader") as Shader
	t.check("green haze hangs along the silent room's fence, and motes drift low inside", curtains.size() == 4 and curtains.all(func(node: Node) -> bool:
		var material: ShaderMaterial = ((node as MeshInstance3D).mesh as QuadMesh).material as ShaderMaterial
		return material != null and material.shader == shader) and motes != null and motes.emission_shape == CPUParticles3D.EMISSION_SHAPE_BOX, curtains.size())
	room.free()


# --- Rooms and runs ---

func _room(file: String) -> DungeonRoom:
	return (load(ROOMS % file) as PackedScene).instantiate() as DungeonRoom


func _test_doors() -> void:
	var square: DungeonRoom = _room("graveyard")
	var l_room: DungeonRoom = _room("graveyard_xl")
	var ritual: DungeonRoom = _room("ritual")
	var church: DungeonRoom = _room("haunted_church")
	var middles: Array[Vector2] = []
	for door: DungeonRoom.Door in square.doors():
		middles.append(door.point)
	t.check("a room has a door in the middle of each side", square.doors().size() == 4 and Vector2(0.0, -20.0) in middles and Vector2(20.0, 0.0) in middles
		and Vector2(0.0, 20.0) in middles and Vector2(-20.0, 0.0) in middles, middles)
	var sides: Array[int] = []
	for door: DungeonRoom.Door in l_room.doors():
		sides.append(door.side())
	t.check("the XL graveyard is an L of three cells with eight doors round its outline", l_room.all_cells().size() == 3 and l_room.doors().size() == 8
		and l_room.kind == &"graveyard_l" and not l_room.has_point(Vector2(18.0, -18.0)) and l_room.has_point(Vector2(-18.0, 18.0)), sides)
	t.check("the ritual is entered from the south only, the church never from the west", ritual.doors().size() == 1 and ritual.doors()[0].side() == DungeonRoom.Side.SOUTH
		and church.doors().size() == 3 and church.doors().all(func(door: DungeonRoom.Door) -> bool: return door.side() != DungeonRoom.Side.WEST), church.doors().size())
	for room: Node in [square, l_room, ritual, church]:
		room.free()


## A layout of the graveyard's own rooms, for drawing only.
func _graveyard_layout() -> DungeonLayout:
	var layout: DungeonLayout = DungeonLayout.new()
	for file: String in ROOM_FILES:
		layout.rooms.append(load(ROOMS % file) as PackedScene)
	layout.final_room = load(ROOMS % "ritual") as PackedScene
	return layout


func _draw(layout: DungeonLayout, seed_value: int) -> bool:
	layout.random.seed = seed_value
	for attempt: int in layout.attempts:
		if layout._draw():
			return true
	return false


func _test_runs() -> void:
	var layout: DungeonLayout = _graveyard_layout()
	var problems: Array[String] = []
	var sizes: Array[int] = []
	for seed_value: int in range(1, 25):
		if not _draw(layout, seed_value):
			problems.append("%d: nothing drawn" % seed_value)
			continue
		var plans: Array[DungeonLayout.Plan] = layout._plans
		var main: int = layout._main_count
		sizes.append(plans.size())
		var kinds: Array[StringName] = []
		for plan: DungeonLayout.Plan in plans:
			if plan.kind in kinds:
				problems.append("%d: %s twice" % [seed_value, plan.kind])
			kinds.append(plan.kind)
		var ritual: DungeonLayout.Plan = plans[main - 1]
		if ritual.kind != &"ritual" or ritual.used.size() != 1 or ritual.used[0].side() != DungeonRoom.Side.SOUTH:
			problems.append("%d: the main way does not end in the ritual's south door" % seed_value)
		if plans.size() <= main or plans[-1].used.size() != 1 or plans[-1].kind == &"ritual":
			problems.append("%d: no dead end" % seed_value)
		var arrival: DungeonRoom.Door = plans[0].used[0]
		if not (plans[0].at + arrival.point).is_zero_approx() or arrival.side() != DungeonRoom.Side.SOUTH:
			problems.append("%d: not entered at the origin from the south" % seed_value)
		for i: int in plans.size():
			for j: int in range(i + 1, plans.size()):
				for a: Rect2 in plans[i].areas():
					for b: Rect2 in plans[j].areas():
						if a.grow(layout.spacing * 0.5 - 0.02).intersects(b.grow(layout.spacing * 0.5 - 0.02)):
							problems.append("%d: %s and %s overlap" % [seed_value, plans[i].kind, plans[j].kind])
		for join: Array in layout._joins:
			var from: DungeonLayout.Plan = join[0]
			var to: DungeonLayout.Plan = join[2]
			var exit: DungeonRoom.Door = join[1]
			var entry: DungeonRoom.Door = join[3]
			if not (from.at + exit.point + exit.out * layout.passage_length).is_equal_approx(to.at + entry.point) or not entry.out.is_equal_approx(-exit.out):
				problems.append("%d: a passage misses its doors" % seed_value)
			for plan: DungeonLayout.Plan in plans:
				if plan != from and plan != to and plan.areas().any(func(area: Rect2) -> bool: return (join[4] as Rect2).grow(-0.05).intersects(area)):
					problems.append("%d: a passage crosses %s" % [seed_value, plan.kind])
	t.check("every run is eight rooms of different kinds: a main way to the ritual's south door and a branch to a dead end, nothing overlapping, passages door to door",
		problems.is_empty() and sizes.all(func(count: int) -> bool: return count == 8), problems.slice(0, 4) if not problems.is_empty() else sizes)
	_draw(layout, 7)
	var first: Array[Vector2] = []
	for plan: DungeonLayout.Plan in layout._plans:
		first.append(plan.at)
	_draw(layout, 7)
	var again: Array[Vector2] = []
	for plan: DungeonLayout.Plan in layout._plans:
		again.append(plan.at)
	var other_seed: bool = _draw(layout, 8)
	var other: Array[Vector2] = []
	for plan: DungeonLayout.Plan in layout._plans:
		other.append(plan.at)
	t.check("the same seed draws the same run, another seed another", first == again and other_seed and other != first, first)
	layout.free()


func _bounds_at(point: Vector3) -> bool:
	var query: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()
	query.position = point
	query.collision_mask = HitQuery.BOUNDS_MASK
	return not player.get_world_3d().direct_space_state.intersect_point(query).is_empty()


func _test_fence_gaps() -> void:
	var room: DungeonRoom = _room("graveyard")
	var by_side: Dictionary[int, DungeonRoom.Door] = {}
	for door: DungeonRoom.Door in room.doors():
		by_side[door.side()] = door
	var north: DungeonRoom.Door = by_side[DungeonRoom.Side.NORTH]
	var east: DungeonRoom.Door = by_side[DungeonRoom.Side.EAST]
	var ways: Array[DungeonRoom.Door] = [north, east]
	var walled: Array[DungeonRoom.Door] = [north]
	room.open(ways, walled)
	room.position = RUN + Vector3(0.0, 0.0, 300.0)
	var floor_box: BlockoutBox = BlockoutBox.new()
	floor_box.size = Vector3(50.0, 2.0, 50.0)
	floor_box.position = room.position + Vector3(0.0, -2.0, 0.0)
	player.get_parent().add_child(floor_box)
	player.get_parent().add_child(room)
	# Something standing in it, so that it stays awake.
	var keeper: Enemy = SKELETON.instantiate() as Enemy
	keeper.respawns = false
	keeper.posted = true
	keeper.position = Vector3(5.0, 0.05, 5.0)
	room.add_child(keeper)
	await t.step(2)
	var at: Callable = func(door: DungeonRoom.Door) -> Vector3: return room.to_global(Vector3(door.point.x, 1.0, door.point.y))
	var open_ways: bool = not _bounds_at(at.call(north)) and not _bounds_at(at.call(east))
	var shut: bool = _bounds_at(at.call(by_side[DungeonRoom.Side.SOUTH])) and _bounds_at(at.call(by_side[DungeonRoom.Side.WEST]))
	t.check("a room's fence is open at the doors in use and shut at the others", open_ways and shut, [open_ways, shut])
	room.wake()
	await t.step(2)
	t.check("woken, a door a passage leads on from burns shut; another stays open", room.walls.size() == 1 and room.walls[0].is_lit and _bounds_at(at.call(north))
		and not _bounds_at(at.call(east)) and room.walls[0].collision_layer == HitQuery.BOUNDS_MASK, room.walls.size())
	Stats.find_in(keeper).take_hit(Hit.make(100000.0, DamageType.Kind.PHYSICAL, keeper.global_position, player))
	await t.step(room.clear_check_ticks + 3)
	t.check("with nothing standing in it, the flames go out", room.is_cleared and not room.walls[0].is_lit and not _bounds_at(at.call(north)), room.is_cleared)
	room.queue_free()
	floor_box.queue_free()
	await t.step(1)


func _test_lanes() -> void:
	var blocked: Array[String] = []
	var files: Array[String] = ROOM_FILES.duplicate()
	files.append_array(["ritual", "urn_crypt", "mass_grave", "bog", "gallows_hill", "mausoleum_maze"])
	for file: String in files:
		var room: DungeonRoom = _room(file)
		for door: DungeonRoom.Door in room.doors():
			for k: int in range(0, 11, 2):
				var point: Vector2 = door.point - door.out * k
				for prop: Node in room.get_node("Props").get_children():
					var at: Vector3 = (prop as Node3D).position
					if Vector2(at.x, at.z).distance_to(point) < 2.0 and not file + ":" + prop.name in blocked:
						blocked.append(file + ":" + prop.name)
		room.free()
	t.check("nothing stands in the way 10 m in from any door of any room", blocked.is_empty(), blocked.slice(0, 6))


func _test_spawn_stones() -> void:
	var sleeping: int = 0
	var at_stones: int = 0
	for file: String in ROOM_FILES:
		var room: DungeonRoom = _room(file)
		var stones: Array[Vector3] = []
		for prop: Node in room.get_node("Props").get_children():
			if prop.name.begins_with("Tombstone"):
				stones.append((prop as Node3D).position)
		for spawn: EnemySpawn in room.spawns():
			if spawn.dormant:
				sleeping += 1
				if stones.any(func(stone: Vector3) -> bool: return stone.distance_to(spawn.position) < 1.3):
					at_stones += 1
		room.free()
	t.check("about half the sleeping enemies climb out at their own tombstone", sleeping > 30 and at_stones * 5 >= sleeping * 2, [at_stones, sleeping])


func _test_halfway_and_flames() -> void:
	await t.place(SPOT)
	var layout: DungeonLayout = DungeonLayout.new()
	layout.rooms = [load(ROOMS % "graveyard") as PackedScene]
	layout.final_room = load(ROOMS % "ritual") as PackedScene
	layout.pool = [SKELETON]
	layout.scaling = load("res://resources/dungeons/graveyard_scaling.tres") as DungeonScaling
	layout.passage = load("res://scenes/maps/graveyard/passage.tscn") as PackedScene
	layout.layout_seed = 3
	layout.players = 1
	# Teleported into rooms faster than the pausing looks.
	layout.pause_distance = 0.0
	layout.position = RUN
	var ground: BlockoutBox = BlockoutBox.new()
	ground.size = Vector3(10.0, 2.0, 10.0)
	ground.position = Vector3(0.0, -2.0, 0.0)
	layout.add_child(ground)
	layout.ground = ground
	player.get_parent().add_child(layout)
	await t.step(2)
	player.stats.undying = true
	var room: DungeonRoom = layout.main_way[0]
	var ritual: DungeonRoom = layout.main_way[-1]
	var paths: int = room.get_children().filter(func(node: Node) -> bool: return node is BlockoutPatch and node.name.begins_with("DoorPath")).size()
	t.check("a run of one graveyard and the ritual: paths lead in from both of its doors, one of them burns once it wakes", layout.placed.size() == 2 and room.used.size() == 2
		and room.walls.size() == 1 and paths == 2 and not room.walls[0].is_lit, [layout.placed.size(), room.used.size(), room.walls.size(), paths])
	await t.place(room.to_global(Vector3(0.0, 0.05, 12.0)))
	await t.step(5)
	var asleep_in: bool = not room.is_awake
	await t.place(room.to_global(Vector3(0.0, 0.05, 1.5)))
	await t.step(5)
	var asleep_short: bool = not room.is_awake
	await t.place(room.to_global(Vector3(0.0, 0.05, -1.5)))
	await t.step(3)
	t.check("its enemies wake once a player is past the halfway mark from the door they came in by, not before", asleep_in and asleep_short and room.is_awake
		and room.walls[0].is_lit and layout.find_children("*", "Enemy", true, false).any(func(enemy: Node) -> bool: return (enemy as Enemy).is_rising()), [asleep_in, asleep_short, room.is_awake])
	var wall: FlameWall = room.walls[0]
	var door_at: Vector3 = wall.global_position
	var inwards: Vector3 = (room.global_position - door_at)
	inwards = Vector3(inwards.x, 0.0, inwards.z)
	inwards = Vector3(signf(inwards.x), 0.0, 0.0) if absf(inwards.x) > absf(inwards.z) else Vector3(0.0, 0.0, signf(inwards.z))
	await t.place(door_at + inwards * 1.5 + Vector3.UP * 0.05)
	t.input.move = Vector2(-inwards.x, -inwards.z)
	await t.step(60)
	t.input.release_all()
	var held: bool = room.has_point(Vector2(room.to_local(player.global_position).x, room.to_local(player.global_position).z))
	t.check("its flame wall holds the player in", held, player.global_position - door_at)
	for node: Node in room.find_children("*", "Enemy", true, false):
		Stats.find_in(node).take_hit(Hit.make(100000.0, DamageType.Kind.PHYSICAL, player.global_position, player))
	await t.step(room.clear_check_ticks + 3)
	t.check("once nothing in it stands, the flames go out", room.is_cleared and not wall.is_lit, room.is_cleared)
	await t.place(ritual.to_global(Vector3(8.0, 0.05, 12.0)))
	await t.step(3)
	await t.place(ritual.to_global(Vector3(8.0, 0.05, -2.0)))
	await t.step(3)
	var encounter: BossEncounter = ritual.get_node("BossEncounter") as BossEncounter
	var ritual_lit: bool = ritual.is_awake and ritual.walls.size() == 1 and ritual.walls[0].is_lit
	for node: Node in ritual.get_node("Ritual").get_children():
		if node is Enemy:
			Stats.find_in(node).take_hit(Hit.make(100000.0, DamageType.Kind.PHYSICAL, player.global_position, player))
	var risen: bool = await t.step_until(func() -> bool: return encounter.boss != null, 900)
	t.check("the ritual burns shut too, and stays shut with its casters fallen, until the boss falls", ritual_lit and risen and ritual.walls[0].is_lit and not ritual.is_cleared, [ritual_lit, risen])
	if risen:
		Stats.find_in(encounter.boss).take_hit(Hit.make(1000000.0, DamageType.Kind.PHYSICAL, player.global_position, player))
	await t.step(ritual.clear_check_ticks + 3)
	t.check("then it opens", ritual.is_cleared and not ritual.walls[0].is_lit, ritual.is_cleared)
	player.stats.undying = false
	player.stats.reset()
	layout.queue_free()
	await t.place(SPOT)


# --- Between stages B and C ---

func _test_trades_that_fit() -> void:
	items.clear()
	var inventory: Inventory = player.inventory
	var paid_jelly: ItemInstance = items.wear("green_jelly", Hotbar.SLOTS[0])
	var pins: Array[ItemInstance] = []
	while inventory.bag.find_space(ItemInstance.create(ItemTests.load_item("leaf_pin"))) != InventoryGrid.NO_CELL:
		pins.append(items.give("leaf_pin"))
	# Four pins apart from each other: their cells make no 2 x 2 hole.
	var taken: Dictionary[ItemInstance, int] = {}
	for i: int in [0, 10, 20, 30]:
		taken[pins[i]] = 1
	var hat: ItemInstance = ItemInstance.create(ItemTests.load_item("wizard_hat"))
	var fitted: bool = inventory.exchange(taken, hat)
	t.check("a trade with a full bag goes through when what is paid leaves room, the bag packed anew", fitted and inventory.bag.find(hat.uid) == hat
		and inventory.bag.items().size() == pins.size() - 3, [fitted, inventory.bag.items().size()])
	var paid: Dictionary[ItemInstance, int] = {pins[1]: 1}
	var second_hat: ItemInstance = ItemInstance.create(ItemTests.load_item("wizard_hat"))
	var refused: bool = not inventory.exchange(paid, second_hat)
	t.check("and is refused, changing nothing, when even so it would not fit", refused and inventory.bag.find(pins[1].uid) == pins[1], refused)
	var jelly: ItemInstance = ItemInstance.create(ItemTests.load_item("red_jelly"))
	var from_hotbar: Dictionary[ItemInstance, int] = {paid_jelly: 1}
	var bought: bool = inventory.exchange(from_hotbar, jelly)
	t.check("a consumable bought takes the hotbar slot its price left when the bag has no room", bought and inventory.equipment.slot_of(jelly) == Hotbar.SLOTS[0], bought)
	items.clear()


func _test_gear_only_combine() -> void:
	var gobshas: Merchant = (load("res://scenes/npcs/gobshas.tscn") as PackedScene).instantiate() as Merchant
	var consumables: int = 0
	for i: int in 300:
		var made: ItemData = gobshas._pick_gear(ItemQuality.all()[i % ItemQuality.all().size()])
		if made == null or made is ConsumableData or made.kind == ItemData.Kind.PET:
			consumables += 1
	var pool_has_consumables: bool = gobshas.trade_up_pool.entries.any(func(entry: LootEntry) -> bool: return entry.item is ConsumableData)
	t.check("Gobshas combines gear into gear, never into a consumable or a pet", consumables == 0 and pool_has_consumables, consumables)
	gobshas.free()


func _test_targets_leave_pots() -> void:
	await t.place(SPOT)
	var pot: Breakable = _add(load("res://scenes/maps/pot.tscn") as PackedScene, Vector3(1.5, 0.0, -2.0)) as Breakable
	var dummy: Node3D = _add(load("res://scenes/maps/training_dummy.tscn") as PackedScene, Vector3(-2.0, 0.0, -6.0))
	await t.step(2)
	var spark: ZapSpell = load("res://resources/spells/spark.tres") as ZapSpell
	var dummy_stats: Stats = Stats.find_in(dummy)
	var dummy_hits: Array[int] = [0]
	var count: Callable = func(_amount: float, _type: DamageType.Kind, _critical: bool) -> void: dummy_hits[0] += 1
	dummy_stats.damaged.connect(count)
	spark.cast(player, null)
	await t.step(2)
	var pot_whole: bool = is_equal_approx(Stats.find_in(pot).health, Stats.find_in(pot).total_max_health())
	var chain: Hit = Hit.make(10.0, DamageType.Kind.LIGHTNING, dummy.global_position, player)
	chain.chain_count = 3
	chain.chain_radius = 8.0
	chain.chain_from(dummy)
	await t.step(1)
	t.check("the spark and a lightning chain go for enemies, never a pot nearer by", pot_whole and dummy_hits[0] >= 1
		and is_equal_approx(Stats.find_in(pot).health, Stats.find_in(pot).total_max_health()), [pot_whole, dummy_hits[0]])
	dummy_stats.damaged.disconnect(count)
	var skull: ProjectileData = load("res://resources/projectiles/flaming_skull.tres") as ProjectileData
	var shot: Projectile = Projectile.launch(player.get_parent(), skull, pot.global_position + Vector3(0.0, 0.8, 1.5), pot.global_position + Vector3(0.0, 0.8, 1.4), Vector3.FORWARD, player)
	t.check("nor does a homing shot follow one", not shot._can_home_on(pot) and shot._can_home_on(dummy), "")
	shot.queue_free()
	pot.queue_free()
	dummy.queue_free()
	await t.step(1)


func _test_finger_and_well() -> void:
	var finger: ItemInstance = ItemInstance.create(ItemTests.load_item("cursed_finger"), ItemQuality.lowest())
	t.check("the Cursed Finger only exists at C, so it drops at C", finger.quality.rank == 3 and finger.data.category == ItemData.Category.SET, finger.quality.rank)
	var well: Node3D = (load("res://scenes/props/graveyard/well.tscn") as PackedScene).instantiate() as Node3D
	var south: Node3D = well.get_node("RoofA") as Node3D
	var north: Node3D = well.get_node("RoofB") as Node3D
	t.check("the well's roof slopes down to both sides", south.position.z > 0.0 and south.transform.basis.z.y < 0.0 and north.position.z < 0.0 and north.transform.basis.z.y > 0.0, "")
	well.free()


func _test_large_map() -> void:
	var display: MapDisplay = player.get_parent().get_node("MapDisplay") as MapDisplay
	var press: InputEventAction = InputEventAction.new()
	press.action = &"map"
	press.pressed = true
	display._unhandled_input(press)
	var opened: bool = display.large_view().visible and not display.view().visible
	t.check("M opens the large map in place of the minimap", opened and InputMap.has_action(&"map"), opened)
	display.set_mode(MapDisplay.Mode.SMALL)


func _test_paused_rooms() -> void:
	await t.place(SPOT)
	var layout: DungeonLayout = DungeonLayout.new()
	for file: String in ["graveyard", "graveyard_long"]:
		layout.rooms.append(load(ROOMS % file) as PackedScene)
	layout.final_room = load(ROOMS % "ritual") as PackedScene
	layout.pool = [SKELETON]
	layout.scaling = load("res://resources/dungeons/graveyard_scaling.tres") as DungeonScaling
	layout.passage = load("res://scenes/maps/graveyard/passage.tscn") as PackedScene
	layout.layout_seed = 5
	layout.players = 1
	layout.min_rooms = 3
	layout.max_rooms = 3
	layout.max_branch = 0
	layout.position = RUN + Vector3(300.0, 0.0, 0.0)
	var ground: BlockoutBox = BlockoutBox.new()
	ground.size = Vector3(10.0, 2.0, 10.0)
	ground.position = Vector3(0.0, -2.0, 0.0)
	layout.add_child(ground)
	layout.ground = ground
	player.get_parent().add_child(layout)
	await t.step(layout.pause_check_ticks + 5)
	var sleepers: Array[Node] = layout.find_children("*", "Enemy", true, false).filter(func(enemy: Node) -> bool: return (enemy as Enemy).dormant)
	var frozen: bool = not sleepers.is_empty() and sleepers.all(func(enemy: Node) -> bool: return enemy.process_mode == Node.PROCESS_MODE_DISABLED)
	var all_paused: bool = layout.placed.all(func(room: DungeonRoom) -> bool: return room.process_mode == Node.PROCESS_MODE_DISABLED)
	await t.place(layout.main_way[0].to_global(Vector3(0.0, 0.05, 15.0)))
	await t.step(layout.pause_check_ticks + 2)
	var first_runs: bool = layout.main_way[0].process_mode == Node.PROCESS_MODE_INHERIT
	var far_paused: bool = layout.main_way[-1].areas().all(func(cell: Rect2) -> bool:
		var local: Vector3 = layout.to_local(player.global_position)
		return not cell.grow(layout.pause_distance).has_point(Vector2(local.x, local.z))) == (layout.main_way[-1].process_mode == Node.PROCESS_MODE_DISABLED)
	var forest: DeadForest = layout.get_node("Forest") as DeadForest
	var tiles: Array[Node] = forest.get_children(true).filter(func(node: Node) -> bool: return node is MultiMeshInstance3D)
	t.check("far from every player a room pauses, with all in it, and runs again when one comes near; sleepers do nothing till they rise",
		frozen and all_paused and first_runs and far_paused, [frozen, all_paused, first_runs, far_paused])
	t.check("the forest is drawn in tiles, each only within the draw distance, like the rooms' meshes", tiles.size() > 8
		and tiles.all(func(node: Node) -> bool: return is_equal_approx((node as MultiMeshInstance3D).visibility_range_end, layout.draw_distance)), tiles.size())
	layout.queue_free()
	await t.place(SPOT)


# --- Stylisation ---

func _test_outlines() -> void:
	var style: Ps1Style = player.get_tree().get_first_node_in_group(Ps1Style.GROUP) as Ps1Style
	var quad: MeshInstance3D = style.get_node("Outlines") as MeshInstance3D
	var material: ShaderMaterial = quad.material_override as ShaderMaterial
	var slimes: Array[String] = []
	for name: String in ["slime", "slime_faceted", "plop_slime", "thwap_slime", "sizzle_slime", "blacksmith_slime"]:
		var slime: ShaderMaterial = load("res://resources/materials/%s.tres" % name) as ShaderMaterial
		if slime.next_pass == Ps1Style.HULL:
			slimes.append(name)
	t.check("pixel outlines are drawn over the picture, first of what is see-through, fading with the fog; slimes have their own",
		quad.visible and material.shader.resource_path.ends_with("outline.gdshader") and material.render_priority < 0 and quad.extra_cull_margin > 1000.0
		and is_equal_approx(material.get_shader_parameter(&"fade_end"), 75.0) and slimes.size() == 6, slimes)
	style.outlines = false
	var hidden: bool = not quad.visible and is_zero_approx((Ps1Style.HULL as ShaderMaterial).get_shader_parameter(&"strength"))
	style.outlines = true
	t.check("and they can be turned off, the slimes' too", hidden and quad.visible and (Ps1Style.HULL as ShaderMaterial).get_shader_parameter(&"strength") > 0.0, hidden)
	var item: ItemInstance = ItemInstance.create(ItemTests.load_item("wizard_hat"))
	var lying: WorldItem = WorldItem.spawn(player.get_parent(), item, SPOT + Vector3(2.0, 0.0, 0.0))
	await t.step(2)
	var lit: Array[Node] = lying.find_children("*", "GeometryInstance3D", true, false).filter(func(node: Node) -> bool:
		return (node as GeometryInstance3D).get_instance_shader_parameter(&"highlight") == 1.0)
	t.check("an item on the ground has the highlight rim", not lit.is_empty(), lit.size())
	lying.queue_free()
	await t.step(1)


func _test_pose_rate() -> void:
	var visual: BlobVisual = player.get_node("BlobVisual") as BlobVisual
	var hand: FloatingHand = player.get_node("HandRight") as FloatingHand
	var counts: Dictionary[StringName, int] = {}
	var held: Array[bool] = [true]
	for id: StringName in [&"assassin", &"caster", &"tank", &"ranger"]:
		player.queue_class(id)
		await t.place(SPOT)
		await t.step(5)
		t.input.move = Vector2(0.6, -0.8)
		var poses: int = 0
		var offset: Vector3 = hand.global_position - visual.global_position
		for i: int in 60:
			await player.get_tree().process_frame
			if visual.is_pose_frame:
				poses += 1
			elif not (hand.global_position - visual.global_position).is_equal_approx(offset):
				held[0] = false
			offset = hand.global_position - visual.global_position
		t.input.release_all()
		counts[id] = poses
	t.check("every class is posed 12 times a second, body and hands held between", counts.values().all(func(poses: int) -> bool: return poses >= 11 and poses <= 13)
		and held[0], [counts, held[0]])
	var skeleton: Enemy = SKELETON.instantiate() as Enemy
	skeleton.respawns = false
	skeleton.position = SPOT + Vector3(0.0, 0.05, -6.0)
	player.get_parent().add_child(skeleton)
	var pivot: Node3D = skeleton.get_node("Pivot") as Node3D
	await t.place(SPOT + Vector3(6.0, 0.0, -6.0))
	var turns: int = 0
	var yaws: int = 0
	var shown: float = pivot.rotation.y
	var yaw: float = skeleton.facing_yaw
	for i: int in 60:
		await player.get_tree().process_frame
		if not is_equal_approx(pivot.rotation.y, shown):
			turns += 1
			shown = pivot.rotation.y
		if not is_equal_approx(skeleton.facing_yaw, yaw):
			yaws += 1
			yaw = skeleton.facing_yaw
	t.check("an enemy turns in the tick, and its model shows the turn only on pose frames", turns >= 2 and turns <= 13 and yaws > turns, [turns, yaws])
	skeleton.queue_free()
	player.queue_class(&"assassin")
	await t.place(SPOT)


# --- Stage C ---

const GHOST: PackedScene = preload("res://scenes/enemies/lane_ghost.tscn")
const URN: PackedScene = preload("res://scenes/props/graveyard/urn.tscn")


func _test_urn_crypt() -> void:
	var room: DungeonRoom = _room("urn_crypt")
	var shelves: Array[Node] = room.get_node("Shelves").get_children().filter(func(node: Node) -> bool: return node is BlockoutBox)
	var xs: Array[float] = []
	for shelf: Node in shelves:
		var x: float = (shelf as BlockoutBox).position.x
		if not x in xs:
			xs.append(x)
	xs.sort()
	var lanes_ok: bool = xs.size() == 10
	for i: int in xs.size() - 1:
		lanes_ok = lanes_ok and is_equal_approx(xs[i + 1] - xs[i] - 1.2, 2.6)
	var tall: bool = shelves.all(func(shelf: Node) -> bool: return is_equal_approx((shelf as BlockoutBox).size.y, 2.8))
	var ghosts: Array[Node] = room.find_children("*", "LaneGhost", true, false)
	var urns: Array[Node] = room.find_children("Urn*", "DugGrave", true, false)
	var finds: LootTable = load("res://resources/loot/graveyard_finds.tres") as LootTable
	t.check("the urn crypt: shelves of 2.8 m (a jump and a vault on top) in rows with lanes of 2.6 m, eight ghosts, twelve urns that always give an item",
		room.kind == &"urns" and shelves.size() == 20 and tall and lanes_ok and ghosts.size() == 8 and urns.size() == 12
		and urns.all(func(urn: Node) -> bool: return is_equal_approx((urn as DugGrave).item_chance, 1.0) and (urn as DugGrave).rares == finds),
		[shelves.size(), ghosts.size(), urns.size(), xs])
	room.free()


func _test_lane_ghost() -> void:
	await t.place(SPOT)
	var ghost: LaneGhost = GHOST.instantiate() as LaneGhost
	ghost.position = SPOT + Vector3(6.0, 0.0, 0.0)
	player.get_parent().add_child(ghost)
	var start: float = ghost.along
	await t.step(60)
	var drifted: bool = absf(ghost.along - start) > 1.0 and ghost.along >= 0.0 and ghost.along <= ghost.length and ghost.target == null
	var lane: Vector3 = ghost.global_position
	t.check("a lane ghost drifts along its lane while nobody is in it, and knows its lane: not beside it, not up on the shelves",
		drifted and ghost.is_in_lane(lane + Vector3(0.5, 0.0, -5.0)) and not ghost.is_in_lane(lane + Vector3(ghost.half_width + 0.5, 0.0, -5.0))
		and not ghost.is_in_lane(lane + Vector3(0.0, 2.8, -5.0)) and not ghost.is_in_lane(lane + Vector3(0.0, 0.0, 2.0)), [ghost.along, drifted])
	player.stats.reset()
	var before: float = player.stats.health + player.stats.armor
	var hits: Array[int] = [0]
	var dodges: Array[int] = [0]
	var count: Callable = func(_amount: float, _type: DamageType.Kind, _critical: bool) -> void: hits[0] += 1
	var count_dodge: Callable = func() -> void: dodges[0] += 1
	player.stats.damaged.connect(count)
	player.stats.dodged.connect(count_dodge)
	ghost.along = 0.0
	await t.place(lane + Vector3(0.0, 0.05, -9.0))
	var chased: bool = await t.step_until(func() -> bool: return ghost.target == player, 10)
	var struck: bool = await t.step_until(func() -> bool: return hits[0] + dodges[0] > 0, 180)
	var lost: float = before - player.stats.health - player.stats.armor
	await t.step(20)
	t.check("a player in its lane is chased along it and struck hard (or dodges), then thrown", chased and struck and (lost > 25.0 or dodges[0] > 0)
		and player.global_position.distance_to(lane + Vector3(0.0, 0.05, -9.0)) > 1.5, [chased, struck, lost])
	t.check("at most once a second", hits[0] + dodges[0] <= 2, [hits[0], dodges[0]])
	player.stats.damaged.disconnect(count)
	player.stats.dodged.disconnect(count_dodge)
	await t.place(lane + Vector3(ghost.half_width + 1.5, 0.05, -5.0))
	await t.step(3)
	var along: float = ghost.along
	await t.step(30)
	t.check("out of its lane, round the corner, nobody is chased and it drifts on", ghost.target == null and not is_equal_approx(ghost.along, along), ghost.along)
	ghost.queue_free()
	player.stats.reset()
	await t.place(SPOT)


func _test_urns() -> void:
	var urn: DugGrave = URN.instantiate() as DugGrave
	urn.position = SPOT + Vector3(-3.0, 0.0, -3.0)
	player.get_parent().add_child(urn)
	await t.step(2)
	urn.search(player)
	await t.step(2)
	var first: int = _items_around(urn.global_position).size()
	urn.search(player)
	await t.step(2)
	t.check("an urn searched with E gives an item, once", urn.prompt == "Search" and first == 1 and _items_around(urn.global_position).size() == 1
		and urn.is_searched, first)
	for node: Node in player.get_tree().get_nodes_in_group(WorldItem.GROUP):
		if (node as Node3D).global_position.distance_to(urn.global_position) < 4.0:
			node.queue_free()
	urn.queue_free()
	await t.step(1)


func _items_around(at: Vector3) -> Array[Node]:
	return player.get_tree().get_nodes_in_group(WorldItem.GROUP).filter(func(node: Node) -> bool: return (node as Node3D).global_position.distance_to(at) < 4.0)


func _test_crypt_clears() -> void:
	var room: DungeonRoom = _room("urn_crypt")
	var north: DungeonRoom.Door = room.doors().filter(func(door: DungeonRoom.Door) -> bool: return door.side() == DungeonRoom.Side.NORTH)[0]
	var ways: Array[DungeonRoom.Door] = [north]
	room.open(ways, ways)
	room.position = RUN + Vector3(200.0, 0.0, 0.0)
	player.get_parent().add_child(room)
	await t.step(2)
	room.wake()
	await t.step(room.clear_check_ticks + 3)
	t.check("its ghosts cannot be fought and do not hold it shut: with no enemy standing, the crypt opens", room.is_cleared
		and not room.find_children("*", "LaneGhost", true, false).is_empty(), room.is_cleared)
	room.queue_free()
	await t.step(1)


func _test_mass_grave() -> void:
	var room: DungeonRoom = _room("mass_grave")
	# A jump lifts the feet jump_height, and a vault takes a ledge up to vault_max_height above them.
	var reach: float = t.config.jump_height + t.config.vault_max_height
	var pit: Rect2 = room.pits[0]
	var ground: Array[BlockoutBox] = []
	for piece: Rect2 in DungeonLayout.cut_out(Rect2(-30.0, -30.0, 60.0, 60.0), pit):
		var box: BlockoutBox = BlockoutBox.new()
		box.size = Vector3(piece.size.x, 2.0, piece.size.y)
		box.position = LONE + Vector3(piece.get_center().x, -2.0, piece.get_center().y)
		player.get_parent().add_child(box)
		ground.append(box)
	room.position = LONE
	player.get_parent().add_child(room)
	await t.step(2)
	# Against the pit's north wall, jumping and pushing, without gloop for wall jumps: it stays in.
	await t.place(room.to_global(Vector3(0.0, -4.4, pit.position.y + 2.0)))
	var depth: float = room.global_position.y - player.global_position.y
	player.stats.spend_gloop(player.stats.gloop)
	player.stats.gloop_regen_paused = true
	var highest: float = -INF
	t.input.move = Vector2(0.0, -1.0)
	for i: int in 180:
		t.input.jump = i % 30 < 18
		await t.step(1)
		highest = maxf(highest, player.global_position.y - room.global_position.y)
	t.input.release_all()
	await t.step(30)
	var kept_in: bool = player.global_position.y - room.global_position.y < -3.0
	player.stats.gloop_regen_paused = false
	player.stats.reset()
	t.check("the mass grave: a pit deeper than a jump and a vault, whose walls cannot be vaulted from below (wall jumps and class actions aside)", depth > reach + 0.5 and kept_in and highest < -0.2,
		[depth, reach, highest])
	# Up the west ramp, out onto the ground.
	var ramp: Node3D = room.get_node("Pit/RampWest") as Node3D
	var foot: Vector3 = ramp.global_position + ramp.global_basis.z * 1.0 + Vector3.UP * 0.1
	await t.place(foot)
	t.input.move = -Vector2(ramp.global_basis.z.x, ramp.global_basis.z.z).normalized()
	await t.step(200)
	t.input.release_all()
	await t.step(10)
	t.check("its ramp leads out", absf(player.global_position.y - room.global_position.y) < 0.2, [room.to_local(foot), room.to_local(player.global_position)])
	room.queue_free()
	for box: BlockoutBox in ground:
		box.queue_free()
	await t.place(SPOT)


func _test_runs_of_nine() -> void:
	var layout: DungeonLayout = _graveyard_layout()
	for file: String in ["urn_crypt", "mass_grave"]:
		layout.rooms.append(load(ROOMS % file) as PackedScene)
	var sizes: Array[int] = []
	for seed_value: int in range(1, 31):
		if _draw(layout, seed_value):
			sizes.append(layout._plans.size())
	t.check("with nine kinds a run is 8 to 10 rooms", sizes.size() == 30 and sizes.min() == 8 and sizes.max() == 10, [sizes.min(), sizes.max()])
	layout.free()


# --- Stage D ---

## Puts [param room] at [constant LONE] on ground of its own, without a layout (so without enemies).
func _stand_alone(room: DungeonRoom) -> BlockoutBox:
	room.position = LONE
	var ground: BlockoutBox = BlockoutBox.new()
	ground.size = Vector3(60.0, 2.0, 60.0)
	ground.position = room.position + Vector3(0.0, -2.0, 0.0)
	player.get_parent().add_child(ground)
	player.get_parent().add_child(room)
	await t.step(2)
	return ground


## The gap between two rectangles on the floor (0 where they touch or overlap).
func _gap(a: Rect2, b: Rect2) -> float:
	var dx: float = maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dz: float = maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return Vector2(dx, dz).length()


func _test_bog_layout() -> void:
	var room: DungeonRoom = _room("bog")
	var dry: Dictionary[String, Rect2] = {}
	for node: Node in room.get_node("Dry").get_children():
		var box: BlockoutBox = node as BlockoutBox
		dry[String(node.name)] = Rect2(Vector2(box.position.x - box.size.x / 2.0, box.position.z - box.size.z / 2.0), Vector2(box.size.x, box.size.z))
	# A walking jump covers walk_speed times its time in the air.
	var jump: float = t.config.walk_speed * 2.0 * sqrt(2.0 * t.config.jump_height / t.config.gravity)
	var reached: Array[String] = ["CausewaySouth"]
	var i: int = 0
	while i < reached.size():
		for other: String in dry:
			if not other in reached and _gap(dry[reached[i]], dry[other]) <= 3.5:
				reached.append(other)
		i += 1
	var zone: StatZone = room.get_node_or_null("Poison") as StatZone
	t.check("the bog: poisonous muck, and dry ground hopped across from a door to every causeway, stone, island and the crypt roof, no gap over 3.5 m (a jump is about 5)",
		room.kind == &"bog" and zone != null and zone.status.resource_path.ends_with("poisoned.tres") and dry.size() >= 30 and reached.size() == dry.size()
		and jump > 4.5, [reached.size(), dry.size(), jump])
	room.free()


func _test_bog_poison() -> void:
	var room: DungeonRoom = _room("bog")
	var ground: BlockoutBox = await _stand_alone(room)
	var statuses: Statuses = Statuses.find_in(player)
	await t.place(room.to_global(Vector3(-6.0, 0.05, 6.0)))
	statuses.clear()
	await t.step(10)
	var in_muck: bool = statuses.has(&"poisoned")
	var dry: Array[bool] = []
	for at: Vector3 in [Vector3(0.0, 0.35, 11.5), Vector3(0.0, 0.35, 19.0), Vector3(14.0, 0.35, 14.0), Vector3(0.0, 0.85, 0.0)]:
		await t.place(room.to_global(at))
		await t.step(2)
		statuses.clear()
		await t.step(10)
		dry.append(not statuses.has(&"poisoned"))
	t.check("standing in the muck poisons; on a stone, a causeway, an island or the crypt roof it does not", in_muck and not false in dry, [in_muck, dry])
	statuses.clear()
	player.stats.reset()
	room.queue_free()
	ground.queue_free()
	await t.place(SPOT)


## Walks the player toward [param to] (the room's x and z) until within 0.4 m.
func _walk_to(room: Node3D, to: Vector2, max_ticks: int) -> bool:
	var target: Vector3 = room.to_global(Vector3(to.x, 0.0, to.y))
	for i: int in max_ticks:
		var away: Vector2 = Vector2(target.x - player.global_position.x, target.z - player.global_position.z)
		if away.length() <= 0.4:
			t.input.move = Vector2.ZERO
			return true
		t.input.move = away.normalized()
		await t.step(1)
	t.input.move = Vector2.ZERO
	return false


func _test_gallows() -> void:
	var room: DungeonRoom = _room("gallows_hill")
	var tops: Array[float] = []
	for name: String in ["Terrace1", "Terrace2", "Terrace3"]:
		tops.append((room.get_node("Hill/" + name) as BlockoutBox).size.y)
	var chest: Node3D = room.get_node("TopChest") as Node3D
	t.check("gallows hill: three terraces of 2, 4 and 6 m, the gallows and the boss's chest on top", room.kind == &"gallows" and tops == [2.0, 4.0, 6.0]
		and is_equal_approx(chest.position.y, 6.0) and chest is LootChest and room.get_node_or_null("Gallows") != null, tops)
	var ground: BlockoutBox = await _stand_alone(room)
	await t.place(room.to_global(Vector3(0.0, 0.05, 23.0)))
	# Up the first ramp, round to the second along the east wall, step off its top, along the north band,
	# up the third and onto the top.
	var heights: Array[float] = []
	for leg: Vector2 in [Vector2(0.0, 12.0), Vector2(10.5, 11.5), Vector2(10.5, 1.0), Vector2(7.0, -2.6), Vector2(7.0, -6.0), Vector2(1.5, -6.0), Vector2(-2.6, -2.5)]:
		await _walk_to(room, leg, 240)
		heights.append(snappedf(player.global_position.y - room.global_position.y, 0.1))
	t.input.release_all()
	t.check("a walk up its ramps, without a jump, reaches the top", heights[0] > 1.9 and heights[3] > 3.9 and heights[6] > 5.8, heights)
	room.queue_free()
	ground.queue_free()
	await t.place(SPOT)


func _test_maze_layout() -> void:
	var room: DungeonRoom = _room("mausoleum_maze")
	var blocks: Array[BlockoutBox] = []
	for node: Node in room.get_node("Maze").get_children():
		if node is BlockoutBox and not String(node.name).ends_with("Roof"):
			blocks.append(node as BlockoutBox)
	var cell: float = blocks[0].size.x
	var count: int = roundi(room.size.x / cell)
	var walls: Array[Vector2i] = []
	var outer: float = 0.0
	for block: BlockoutBox in blocks:
		walls.append(Vector2i(floori(block.position.x / cell + count / 2.0), floori(block.position.z / cell + count / 2.0)))
		outer = maxf(outer, absf(block.position.x) + cell / 2.0)
	var middle: Vector2i = Vector2i(count, count) / 2
	var lost: Array[Vector2] = []
	for door: DungeonRoom.Door in room.doors():
		var inside: Vector2 = door.point - door.out * cell / 2.0
		var start: Vector2i = Vector2i(floori(inside.x / cell + count / 2.0), floori(inside.y / cell + count / 2.0))
		var seen: Array[Vector2i] = [start]
		var i: int = 0
		while i < seen.size() and not middle in seen:
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next: Vector2i = seen[i] + step
				if next.x >= 0 and next.y >= 0 and next.x < count and next.y < count and not next in walls and not next in seen:
					seen.append(next)
			i += 1
		if start in walls or not middle in seen:
			lost.append(door.point)
	t.check("the mausoleum maze fills its room from fence to fence, and every door leads through it to the middle", room.kind == &"maze" and count == 9
		and room.doors().size() == 4 and lost.is_empty() and is_equal_approx(outer, room.size.x / 2.0), [lost, outer, count])
	room.free()


func _test_maze_roofs() -> void:
	var room: DungeonRoom = _room("mausoleum_maze")
	var roof: BlockoutBox = room.get_node("Maze/Mausoleum1Roof") as BlockoutBox
	var top: float = roof.position.y + roof.size.y
	var reach: float = t.config.jump_height + t.config.vault_max_height
	var ground: BlockoutBox = await _stand_alone(room)
	# From the middle north at the block in front, jumping, without gloop for wall jumps: a vault gets on top.
	await t.place(room.to_global(Vector3(0.0, 0.05, 0.0)))
	player.stats.spend_gloop(player.stats.gloop)
	player.stats.gloop_regen_paused = true
	var on_roof: bool = false
	t.input.move = Vector2(0.0, -1.0)
	for i: int in 150:
		t.input.jump = i % 30 < 18
		await t.step(1)
		if player.is_on_floor() and player.global_position.y - room.global_position.y > top - 0.2:
			on_roof = true
			break
	t.input.release_all()
	player.stats.gloop_regen_paused = false
	player.stats.reset()
	t.check("its roofs (%.1f m) are above a jump and within a vault: a jump and a vault get on top" % top, top > t.config.jump_height and top < reach and on_roof,
		[top, reach, player.global_position.y - room.global_position.y])
	room.queue_free()
	ground.queue_free()
	await t.place(SPOT)


func _test_runs_of_twelve() -> void:
	var layout: DungeonLayout = _graveyard_layout()
	for file: String in ["urn_crypt", "mass_grave", "bog", "gallows_hill", "mausoleum_maze"]:
		layout.rooms.append(load(ROOMS % file) as PackedScene)
	var sizes: Array[int] = []
	var seen: Array[StringName] = []
	for seed_value: int in range(1, 31):
		if _draw(layout, seed_value):
			sizes.append(layout._plans.size())
			for plan: DungeonLayout.Plan in layout._plans:
				if not plan.kind in seen:
					seen.append(plan.kind)
	var state: SceneState = (load("res://scenes/maps/graveyard.tscn") as PackedScene).get_state()
	var listed: int = 0
	for i: int in state.get_node_count():
		if state.get_node_name(i) == &"Dungeon":
			for p: int in state.get_node_property_count(i):
				if state.get_node_property_name(i, p) == &"rooms":
					listed = (state.get_node_property_value(i, p) as Array).size()
	t.check("the graveyard draws from twelve kinds: runs stay 8 to 10 rooms, and the bog, the gallows and the maze all turn up", listed == 12
		and sizes.size() == 30 and sizes.min() == 8 and sizes.max() == 10 and &"bog" in seen and &"gallows" in seen and &"maze" in seen, [listed, sizes.min(), sizes.max(), seen])
	layout.free()


func _add(scene: PackedScene, offset: Vector3) -> Node3D:
	var made: Node3D = scene.instantiate() as Node3D
	made.position = SPOT + offset
	player.get_parent().add_child(made)
	made.reset_physics_interpolation()
	return made

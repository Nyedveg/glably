class_name Round34Stage5Tests
extends RefCounted
## Round 34, stage 5: the Undying Beach. Islands of sand rising out of the sea; the sea washes players ashore for a
## share of their health, drowns ordinary enemies as a kill of whoever hurt them last and lets heavy ones climb out
## hurt; what would land in it comes ashore; enemies' ways end at the water; a run of the four islands, the landing
## first, joined by bridges and sandbars, with a portal home once the last is cleared; powder barrels; the Gate
## Hall's second arch.

const MAP: String = "res://scenes/maps/beach.tscn"
const ISLANDS: String = "res://scenes/maps/beach/islands/%s.tscn"
const BRIDGE: String = "res://scenes/maps/beach/rope_bridge.tscn"
const SANDBAR: String = "res://scenes/maps/beach/sandbar.tscn"
const POWDER: String = "res://scenes/props/beach/powder_barrel.tscn"
const SKELETON: String = "res://scenes/enemies/skeleton.tscn"
const PIRATE: String = "res://scenes/enemies/skeleton_pirate.tscn"
const CANNONEER: String = "res://scenes/enemies/skeleton_cannoneer.tscn"
const KINDS: Array[String] = ["landing", "cove", "palm_hill", "powder_store"]
## The sea's surface under the sand, as in the map.
const LEVEL: float = -1.2
## Far from the test map and from each other.
const SHORE: Vector3 = Vector3(900.0, 0.0, 900.0)
const COVE_AT: Vector3 = Vector3(900.0, 0.0, 650.0)
const RUN: Vector3 = Vector3(-900.0, 0.0, 900.0)

var t: TestRunner
var player: Player
var shell: Node


func _init(runner: TestRunner) -> void:
	t = runner
	player = t.player
	shell = player.get_parent()


func run() -> void:
	_test_sand_island()
	await _test_sea()
	await _test_paths()
	await _test_run()
	_test_runs_drawn()
	_test_map()
	await _test_powder()
	_test_gate_hall()


func _land(at: Vector3, size: Vector3) -> BlockoutBox:
	var box: BlockoutBox = BlockoutBox.new()
	box.size = size
	box.position = at - Vector3(0.0, size.y, 0.0)
	shell.add_child(box)
	return box


func _sea(height: float) -> Water:
	var water: Water = Water.new()
	water.position = Vector3(SHORE.x, height, SHORE.z)
	shell.add_child(water)
	return water


func _ray_down(at: Vector3) -> Dictionary:
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 5.0, at + Vector3.DOWN * 10.0))


## A square island: its top flat at its height, its sides sloping out [member SandIsland.run] m for every metre
## down, nothing beyond.
func _test_sand_island() -> void:
	var island: SandIsland = SandIsland.new()
	island.outline = PackedVector2Array([Vector2(-4, -4), Vector2(4, -4), Vector2(4, 4), Vector2(-4, 4)])
	island.depth = 2.0
	island.run = 2.0
	island.position = SHORE + Vector3(0.0, 0.0, -60.0)
	shell.add_child(island)
	var faces: PackedVector3Array = (island.get_child(0, true) as MeshInstance3D).mesh.get_faces()
	var shape: ConcavePolygonShape3D = (island.get_child(1, true) as CollisionShape3D).shape as ConcavePolygonShape3D
	t.check("an island of sand is one mesh and the same faces as its collider", faces.size() > 0 and shape != null and shape.get_faces().size() == faces.size(),
		[faces.size(), shape.get_faces().size() if shape != null else -1])
	var lowest: float = INF
	var widest: float = 0.0
	for point: Vector3 in faces:
		lowest = minf(lowest, point.y)
		widest = maxf(widest, absf(point.x))
	t.check("its sides reach its depth, run times as far out", is_equal_approx(lowest, -2.0) and is_equal_approx(widest, 8.0), [lowest, widest])
	t.check("it knows its top", island.has_point(Vector2(3.5, -3.5)) and not island.has_point(Vector2(4.5, 0.0)), "")
	island.free()


## The sea: washed ashore for a fifth of the health, wading is safe, ordinary enemies drown as a kill of their last
## attacker, heavy ones climb out with half, another machine's enemy is left alone, items come ashore.
func _test_sea() -> void:
	var land: BlockoutBox = _land(SHORE, Vector3(8.0, 1.0, 8.0))
	var shallow: BlockoutBox = _land(SHORE + Vector3(0.0, LEVEL - 0.5, 9.0), Vector3(4.0, 1.0, 4.0))
	var water: Water = _sea(SHORE.y + LEVEL)
	await t.place(SHORE + Vector3(0.0, 0.05, 0.0))
	await t.step(5)
	var dry: Vector3 = player.global_position
	var said: Array[String] = []
	var listen: Callable = func(text: String) -> void: said.append(text)
	player.inventory.message.connect(listen)
	var before: float = player.stats.health + player.stats.armor
	player.global_position = SHORE + Vector3(12.0, 0.5, 0.0)
	player.velocity = Vector3.ZERO
	var back: bool = await t.step_until(func() -> bool: return player.global_position.distance_to(dry) < 0.2, 180)
	var lost: float = before - (player.stats.health + player.stats.armor)
	player.inventory.message.disconnect(listen)
	t.check("a player who sinks deeper than the shallows is washed ashore where they last stood dry, for a fifth of their whole health",
		back and absf(lost - player.stats.total_max_health() * water.fall_share) < 0.5 and said.has("Washed ashore"), [back, lost, said])
	await t.place(SHORE + Vector3(0.0, LEVEL - 0.45, 9.0))
	var health: float = player.stats.health
	await t.step(40)
	t.check("wading in the shallows is safe", player.global_position.distance_to(SHORE + Vector3(0.0, LEVEL - 0.5, 9.0)) < 0.5 and player.stats.health == health,
		player.global_position - SHORE)
	await t.place(SHORE + Vector3(-3.0, 0.05, -3.0))
	player.stats.undying = true
	var skeleton: Enemy = await _enemy(SKELETON, SHORE + Vector3(3.2, 0.05, 2.0))
	var records: Records = Records.find_in(player)
	var kills: int = records.monsters_killed
	Stats.find_in(skeleton).take_hit(Hit.make(1.0, DamageType.Kind.PHYSICAL, player.global_position, player))
	Knockback.push(skeleton, Vector3(9.0, 5.0, 0.0))
	var drowned: bool = await t.step_until(func() -> bool: return not is_instance_valid(skeleton) or skeleton.is_down(), 180)
	t.check("an ordinary enemy thrown into the sea drowns, a kill of whoever hurt it last", drowned and records.monsters_killed == kills + 1, [drowned, records.monsters_killed - kills])
	var cannoneer: Enemy = await _enemy(CANNONEER, SHORE + Vector3(-3.2, 0.05, 2.0))
	var cannon_stats: Stats = Stats.find_in(cannoneer)
	var standing: Vector3 = cannoneer.global_position
	var whole: float = cannon_stats.health + cannon_stats.armor
	Knockback.push(cannoneer, Vector3(-9.0, 5.0, 0.0))
	var climbed: bool = await t.step_until(func() -> bool: return cannon_stats.health + cannon_stats.armor < whole, 180)
	var taken: float = whole - cannon_stats.health - cannon_stats.armor
	t.check("a heavy one loses half its health (armor taking its part) and climbs out where it last stood", climbed and not cannoneer.is_down()
		and absf(taken - cannon_stats.total_max_health() * water.heavy_share) < 1.0 and cannoneer.global_position.distance_to(standing) < 1.0,
		[taken, cannoneer.global_position - standing])
	cannoneer.queue_free()
	var other: Enemy = await _enemy(SKELETON, SHORE + Vector3(2.0, 0.05, -2.0))
	Stats.find_in(other).mirrored = true
	other.global_position = SHORE + Vector3(2.0, -6.0, -14.0)
	await t.step(5)
	t.check("an enemy another machine decides about is left to that machine", not other.is_down(), "")
	other.queue_free()
	var item: WorldItem = WorldItem.spawn(shell, ItemInstance.create(load("res://resources/items/short_sword.tres") as ItemData), SHORE + Vector3(14.0, LEVEL - 1.5, 0.0))
	t.check("an item that would land in the sea comes ashore on the nearest sand", item != null and item.global_position.y >= SHORE.y - 0.05
		and absf(item.global_position.x - SHORE.x) <= 4.05, item.global_position - SHORE if item != null else Vector3.INF)
	if item != null:
		item.take()
	var away: WorldItem = WorldItem.spawn(shell, ItemInstance.create(load("res://resources/items/short_sword.tres") as ItemData), SHORE + Vector3(1.0, 0.0, 1.0))
	t.check("one on dry ground lies where it fell", away != null and away.global_position.is_equal_approx(SHORE + Vector3(1.0, 0.0, 1.0)), "")
	if away != null:
		away.take()
	player.stats.undying = false
	player.stats.reset()
	water.queue_free()
	land.queue_free()
	shallow.queue_free()
	await t.place(TestRunner.OPEN_GROUND)


func _enemy(path: String, where: Vector3) -> Enemy:
	var enemy: Enemy = (load(path) as PackedScene).instantiate() as Enemy
	enemy.respawns = false
	enemy.position = where
	shell.add_child(enemy)
	await t.step(10)
	return enemy


## Enemies' ways on an island end where the sand goes under: the lagoon is nobody's, and a way to someone in it
## stops on the shore.
func _test_paths() -> void:
	var water: Water = _sea(COVE_AT.y + LEVEL)
	var cove: DungeonRoom = (load(ISLANDS % "cove") as PackedScene).instantiate() as DungeonRoom
	cove.position = COVE_AT
	shell.add_child(cove)
	await t.step(2)
	var paths: RoomPaths = RoomPaths.new(cove)
	paths.survey(cove.get_world_3d().direct_space_state, 100000)
	var lagoon: Vector3 = cove.to_global(Vector3(5.0, 0.0, 0.0))
	var sand: Vector3 = cove.to_global(Vector3(-11.0, 0.0, 0.0))
	var sunk: int = 0
	for x: int in range(-22, 22):
		for z: int in range(-22, 22):
			var height: float = paths.height_of(cove.to_global(Vector3(x + 0.5, 0.0, z + 0.5)))
			if not is_nan(height) and height < COVE_AT.y + LEVEL:
				sunk += 1
	t.check("the cove's ways know its sand and treat its lagoon and everything under the sea as nobody's", paths.is_ready() and is_nan(paths.height_of(lagoon))
		and absf(paths.height_of(sand) - COVE_AT.y) < 0.3 and sunk == 0, [paths.height_of(lagoon), paths.height_of(sand), sunk])
	var way: PackedVector3Array = paths.path(sand, lagoon, true)
	t.check("a way to someone in the lagoon ends on its shore", way.size() > 1 and way[-1].y >= COVE_AT.y + LEVEL and way[-1].distance_to(lagoon) < 9.0
		and not paths.is_level(sand, lagoon), [way.size(), way[-1] if not way.is_empty() else Vector3.INF])
	cove.queue_free()
	water.queue_free()
	await t.step(2)


func _beach_layout(draw: int) -> DungeonLayout:
	var layout: DungeonLayout = DungeonLayout.new()
	for kind: String in KINDS:
		layout.rooms.append(load(ISLANDS % kind) as PackedScene)
	layout.passages = [load(BRIDGE) as PackedScene, load(BRIDGE) as PackedScene, load(SANDBAR) as PackedScene]
	layout.min_rooms = 4
	layout.max_rooms = 4
	layout.min_branch = 0
	layout.max_branch = 0
	layout.passage_length = 14.0
	layout.spacing = 14.0
	layout.path_length = 0.0
	layout.tree_density = 0.0
	layout.pool = [load(PIRATE) as PackedScene]
	layout.scaling = load("res://resources/dungeons/graveyard_scaling.tres") as DungeonScaling
	layout.layout_seed = draw
	layout.players = 1
	layout.pause_distance = 0.0
	layout.position = RUN
	return layout


## A run of the four islands, the landing first, the last opening a portal home once it is cleared.
func _test_run() -> void:
	var layout: DungeonLayout = _beach_layout(7)
	shell.add_child(layout)
	await t.step(2)
	var kinds: Array[StringName] = []
	for room: DungeonRoom in layout.placed:
		kinds.append(room.kind)
	var passages: Array[String] = []
	for child: Node in layout.get_children():
		if child.scene_file_path in [BRIDGE, SANDBAR]:
			passages.append(child.scene_file_path.get_file())
	var paths: int = layout.find_children("DoorPath*", "", true, false).size()
	t.check("a run of the beach is its four islands, each once, the landing first, joined by three bridges or sandbars, without trees or paths",
		layout.main_way.size() == 4 and kinds.size() == 4 and kinds[0] == &"landing" and KINDS.all(func(kind: String) -> bool: return StringName(kind) in kinds)
		and passages.size() == 3 and layout.get_node_or_null("Forest") == null and paths == 0, [kinds, passages, paths])
	t.check("its flame walls span the tongue of sand and the shallows beside it", layout.main_way[1].walls.size() > 0
		and layout.main_way[1].walls.all(func(wall: FlameWall) -> bool: return wall.width >= 14.0), "")
	var last: DungeonRoom = layout.main_way[-1]
	last.wake()
	await t.step(2)
	for node: Node in last.find_children("*", "Enemy", true, false):
		Stats.find_in(node).take_hit(Hit.make(1000000.0, DamageType.Kind.PHYSICAL, player.global_position, player))
	await t.step(last.clear_check_ticks + 3)
	var portals: Array[Node] = last.find_children("*", "TeleportDoor", true, false)
	var spot: Vector3 = (last.get_node("PortalSpot") as Node3D).global_position
	t.check("once the last island is cleared a portal home opens at its spot", last.is_cleared and portals.size() == 1
		and (portals[0] as TeleportDoor).destination == "res://scenes/maps/estate.tscn" and (portals[0] as Node3D).global_position.distance_to(spot) < 1.0,
		[last.is_cleared, portals.size()])
	var first_portals: int = layout.main_way[0].find_children("*", "TeleportDoor", true, false).size()
	t.check("and only there", first_portals == 0, first_portals)
	layout.queue_free()
	await t.step(2)


## Over many draws: the landing is always first, and a sandbar comes now and then among the bridges.
func _test_runs_drawn() -> void:
	var firsts: Array[StringName] = []
	var bridges: int = 0
	var sandbars: int = 0
	for draw: int in range(1, 13):
		var layout: DungeonLayout = _beach_layout(draw)
		shell.add_child(layout)
		firsts.append(layout.main_way[0].kind)
		for child: Node in layout.get_children():
			if child.scene_file_path == BRIDGE:
				bridges += 1
			elif child.scene_file_path == SANDBAR:
				sandbars += 1
		layout.free()
	t.check("every run starts on the landing", firsts.all(func(kind: StringName) -> bool: return kind == &"landing"), firsts)
	t.check("about one way in three is a sandbar", bridges + sandbars == 36 and sandbars >= 6 and sandbars <= 20, [bridges, sandbars])


func _node_values(state: SceneState, name: String) -> Dictionary:
	var values: Dictionary = {}
	for i: int in state.get_node_count():
		if state.get_node_name(i) == name:
			for p: int in state.get_node_property_count(i):
				values[state.get_node_property_name(i, p)] = state.get_node_property_value(i, p)
	return values


func _test_map() -> void:
	var state: SceneState = (load(MAP) as PackedScene).get_state()
	var dungeon: Dictionary = _node_values(state, "Dungeon")
	var pool: Array[String] = []
	for scene: PackedScene in dungeon.get("pool", []):
		pool.append(scene.resource_path.get_file().get_basename())
	t.check("the beach's run: its four islands, no boss's room, bridges and one sandbar in three, the beach's enemies but the thief",
		(dungeon.get("rooms", []) as Array).size() == 4 and not dungeon.has("final_room") and (dungeon.get("passages", []) as Array).size() == 3
		and pool == ["skeleton_pirate", "skeleton_bombardier", "skeleton_musketeer", "skeleton_cannoneer", "undead_parrot"]
		and dungeon.get("tree_density") == 0.0 and dungeon.get("path_length") == 0.0, [pool, dungeon.keys()])
	var water: Dictionary = _node_values(state, "Water")
	var shell_values: Dictionary = _node_values(state, "Shell")
	t.check("its sea lies 1.2 m under the sand, and it is called the Undying Beach", is_equal_approx((water.get("transform", Transform3D()) as Transform3D).origin.y, LEVEL)
		and (water.get("script") as Script).resource_path.ends_with("water.gd") and shell_values.get("area_name") == "Undying Beach", water)
	var landing: SceneState = (load(ISLANDS % "landing") as PackedScene).get_state()
	var only_first: bool = true
	for kind: String in KINDS:
		var values: Dictionary = _node_values((load(ISLANDS % kind) as PackedScene).get_state(), (load(ISLANDS % kind) as PackedScene).get_state().get_node_name(0))
		only_first = only_first and (values.get("can_be_first", true) == (kind == "landing"))
	t.check("only the landing may be first", only_first and landing.get_node_name(0) == "LandingIsland", "")


## A powder barrel blows up for whoever breaks it: enemies near take fire as their hit, another powder barrel goes
## up with it, and the one who stood too close is hurt and thrown.
func _test_powder() -> void:
	var at: Vector3 = TestRunner.OPEN_GROUND + Vector3(6.0, -0.05, 6.0)
	await t.place(at + Vector3(0.0, 0.05, 2.4))
	var powder: Breakable = (load(POWDER) as PackedScene).instantiate() as Breakable
	powder.position = at
	shell.add_child(powder)
	var barrel: Breakable = (load(POWDER) as PackedScene).instantiate() as Breakable
	barrel.position = at + Vector3(-1.6, 0.0, 0.0)
	shell.add_child(barrel)
	var skeleton: Enemy = await _enemy(SKELETON, at + Vector3(1.6, 0.05, 0.0))
	var skeleton_stats: Stats = Stats.find_in(skeleton)
	var health: float = player.stats.health + player.stats.armor
	Stats.find_in(powder).take_hit(Hit.make(1000.0, DamageType.Kind.PHYSICAL, player.global_position, player))
	await t.step(1)
	t.check("a powder barrel broken by a player blows up: the enemy beside it burns as the player's hit", powder.is_broken()
		and skeleton_stats.health < skeleton_stats.total_max_health() and skeleton_stats.get_last_attacker() == player, skeleton_stats.health)
	t.check("the powder barrel beside it goes up too", barrel.is_broken(), "")
	t.check("and the player who stood close is hurt and thrown", player.stats.health + player.stats.armor < health and player.velocity.length() > 3.0,
		[health - player.stats.health - player.stats.armor, player.velocity])
	skeleton.queue_free()
	powder.queue_free()
	barrel.queue_free()
	player.stats.reset()
	await t.place(TestRunner.OPEN_GROUND)


func _test_gate_hall() -> void:
	var hall: Node = (load("res://scenes/maps/estate/rooms/gate_hall.tscn") as PackedScene).instantiate()
	var door: TeleportDoor = hall.get_node_or_null("BeachDoor") as TeleportDoor
	t.check("the Gate Hall's second arch opens onto the Undying Beach, challenge F for levels 2 to 4", door != null and door.destination == MAP
		and door.sign_text == "Undying Beach" and door.challenge == 0 and door.levels == Vector2i(2, 4)
		and hall.get_node_or_null("Sealed2") == null and hall.get_node_or_null("Sealed3") != null, "")
	hall.free()

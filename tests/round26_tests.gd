class_name Round26Tests
extends RefCounted
## Round 26, stage 1: the warp stone without a tier and in stacks, lost drawbacks counted as gains on
## cards, the Scroll of Sparks zapping the nearest enemies, accessories worn once each, portals walked
## through, and the Haunted Graveyard empty until its enemies climb out of the ground. The graveyard's
## stages: a dungeon of rooms with tombstones, casters, weights and party scaling; then the special
## rooms (dug graves, the haunted church, the ghastly room's silence and pots, the giant graves' remarks).
## Stage 2: the Lich set's Cursed Finger and its pact, the new accessories and the gloves.

## Free ground, away from the rest.
const SPOT: Vector3 = Vector3(-30.0, 0.05, 40.0)
const DUMMY: PackedScene = preload("res://scenes/maps/training_dummy.tscn")
const SKELETON: PackedScene = preload("res://scenes/enemies/skeleton.tscn")
const GRAVEYARD: String = "res://scenes/maps/graveyard.tscn"
const TOMBSTONE: PackedScene = preload("res://scenes/props/graveyard/tombstone.tscn")
const BULL: PackedScene = preload("res://scenes/enemies/skeleton_bull.tscn")
const CASTER: PackedScene = preload("res://scenes/enemies/skeleton_caster.tscn")
const ROOMS: String = "res://scenes/maps/graveyard/rooms/%s.tscn"
## Where the special rooms' runs are laid out, away from the test map.
const FAR: Vector3 = Vector3(700.0, 0.0, 0.0)

var t: TestRunner
var items: ItemTests
var player: Player


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player


func run() -> void:
	items.clear()
	await _test_warp_stone()
	await _test_lost_drawback()
	await _test_sparks()
	await _test_unique_accessories()
	_test_portal()
	await _test_rising()
	_test_graveyard_sleeps()
	await _test_tombstone()
	await _test_bull_through_tombstone()
	await _test_caster()
	_test_weights_and_scaling()
	await _test_layout()
	_test_room_kinds()
	await _test_graves_and_church()
	await _test_ghastly_and_giants()
	await _test_cursed_finger()
	await _test_fighting_and_wounds()
	await _test_status_charms()
	await _test_lifesteal_and_feast()
	await _test_dandelion()
	await _test_gloves()
	_test_new_drops()
	player.queue_class(&"assassin")
	await t.place(TestRunner.OPEN_GROUND)
	items.clear()


func _as(id: StringName, level: int) -> void:
	player.queue_class(id)
	await t.place(SPOT)
	player.progression.queue_level(level)
	await t.step(2)
	items.clear()
	player.stats.reset()


func _add(scene: PackedScene, offset: Vector3) -> Node3D:
	var made: Node3D = scene.instantiate() as Node3D
	made.position = SPOT + offset
	player.get_parent().add_child(made)
	made.reset_physics_interpolation()
	return made


func _test_warp_stone() -> void:
	await _as(&"assassin", 1)
	var stone: ConsumableData = ItemTests.load_item("warp_stone") as ConsumableData
	var made: ItemInstance = ItemInstance.create(stone, ItemQuality.all()[8])
	t.check("the warp stone has no tier and no size: it is the same whatever drops", made.quality == ItemQuality.lowest() and not made.has_tier()
		and not stone.has_size() and made.title() == "Warp Stone", made.title())
	var first: ItemInstance = ItemInstance.create(stone)
	var second: ItemInstance = ItemInstance.create(stone)
	player.inventory.pick_up(first)
	player.inventory.pick_up(second)
	var stacks: Array[ItemInstance] = player.inventory.equipment.items().filter(func(item: ItemInstance) -> bool: return item.data == stone)
	stacks.append_array(player.inventory.bag.items().filter(func(item: ItemInstance) -> bool: return item.data == stone))
	t.check("and stacks, up to 10, where jellies do not", stacks.size() == 1 and stacks[0].count == 2 and stacks[0].stack_limit() == 10
		and ItemInstance.create(ItemTests.load_item("red_jelly")).stack_limit() == 1, [stacks.size(), stacks[0].count if not stacks.is_empty() else 0])
	items.clear()


func _test_lost_drawback() -> void:
	await _as(&"tank", 5)
	items.wear("bone_crusher")
	await t.step(2)
	var card: ItemCard = ItemCard.of(items.give("maul", 3), player)
	var health: ItemCard.Row = card.row("Health")
	t.check("taking off a drawback shows as a gain", health != null and health.direction > 0 and health.change == "20", [health.change if health != null else "", health.direction if health != null else 0])
	items.clear()


func _zapped(dummies: Array[Node3D]) -> int:
	return dummies.filter(func(dummy: Node3D) -> bool: return Stats.find_in(dummy).health < Stats.find_in(dummy).total_max_health()).size()


func _test_sparks() -> void:
	var spark: ZapSpell = (ItemTests.load_item("scroll_of_sparks") as ConsumableData).spell as ZapSpell
	t.check("the Scroll of Sparks calls a spark that zaps the nearest enemies", spark != null and spark.targets == 3 and spark.damage_type == DamageType.Kind.LIGHTNING, "")
	for level: int in [1, 20]:
		await _as(&"caster", level)
		var dummies: Array[Node3D] = []
		for i: int in 8:
			dummies.append(_add(DUMMY, Vector3(-6.0 + i * 1.7, 0.0, -5.0 - (i % 2) * 1.5)))
		await t.step(2)
		var arcs: int = player.get_parent().get_children().filter(func(node: Node) -> bool: return node is LightningArc).size()
		spark.cast(player, ItemInstance.create(ItemTests.load_item("scroll_of_sparks")))
		await t.step(1)
		var bolts: int = player.get_parent().get_children().filter(func(node: Node) -> bool: return node is LightningArc).size() - arcs
		var wanted: int = 3 + floori(player.attributes.total.viscosity / 15.0)
		t.check("%d of them at %d Viscosity, each shown by a bolt" % [wanted, roundi(player.attributes.total.viscosity)], _zapped(dummies) == wanted
			and bolts == wanted and spark.target_count(player) == wanted, [_zapped(dummies), bolts])
		for dummy: Node3D in dummies:
			dummy.queue_free()
		await t.step(2)
	t.check("more Viscosity zaps more", spark.target_count(player) > spark.targets, spark.target_count(player))


func _test_unique_accessories() -> void:
	await _as(&"assassin", 1)
	var inventory: Inventory = player.inventory
	var first: ItemInstance = items.wear("glow_bead")
	var second: ItemInstance = items.give("glow_bead", 4)
	t.check("a second copy of a worn accessory cannot go into another slot", not inventory.apply(InventoryCommand.to_slot(second, Equipment.Slot.ACCESSORY_2))
		and inventory.equipment.slot_of(second) < 0, "")
	t.check("worn, it takes the place of the first", inventory.apply(InventoryCommand.to_slot(second)) and inventory.equipment.slot_of(second) == inventory.equipment.twin_slot(second.data, -1, first)
		and inventory.equipment.slot_of(first) < 0 and inventory.bag.find(first.uid) == first, "")
	t.check("nor can starting items or a save put two on", not inventory.wear_new(ItemInstance.create(second.data), Equipment.Slot.ACCESSORY_3), "")
	var other: ItemInstance = items.give("leaf_pin")
	t.check("other accessories still go beside it", inventory.apply(InventoryCommand.to_slot(other, Equipment.Slot.ACCESSORY_3)), "")
	items.clear()


func _test_portal() -> void:
	var portal: Node = (load("res://scenes/maps/teleport_door.tscn") as PackedScene).instantiate()
	t.check("portals have no collider: walk through them, and use them with E", portal.find_children("*", "CollisionShape3D", true, false).is_empty() and portal is Interactable, "")
	portal.free()


func _test_rising() -> void:
	await _as(&"assassin", 1)
	player.stats.health_regen = 0.0
	var group: Node3D = Node3D.new()
	player.get_parent().add_child(group)
	var sleeper: Enemy = SKELETON.instantiate() as Enemy
	sleeper.dormant = true
	sleeper.position = SPOT + Vector3(0.0, 0.05, -14.0)
	group.add_child(sleeper)
	var awakening: Awakening = Awakening.new()
	awakening.sleepers = group
	player.get_parent().add_child(awakening)
	await t.step(30)
	t.check("a dormant enemy lies unseen and untouchable under the ground", not sleeper.visible and sleeper.collision_layer == 0 and sleeper.is_rising()
		and sleeper.global_position.distance_to(SPOT + Vector3(0.0, 0.05, -14.0)) < 0.1, "")
	awakening.wake()
	await t.step(5)
	t.check("woken, it climbs out, still untouchable", awakening.is_awake and sleeper.visible and sleeper.is_rising() and sleeper.collision_layer == 0
		and sleeper.rise_share() > 0.0 and sleeper.rise_share() < 1.0, sleeper.rise_share())
	await t.step(ceili(sleeper.rise_time * 60.0) + 2)
	t.check("then it stands and fights", not sleeper.is_rising() and sleeper.collision_layer != 0 and sleeper.rise_share() == 1.0, "")
	sleeper.recover_time = 0.5
	Stats.find_in(sleeper).take_hit(Hit.make(100000.0, DamageType.Kind.PHYSICAL, SPOT, player))
	await t.step(40)
	t.check("knocked out, it comes back the same way, out of the ground at its place", sleeper.is_rising() and not sleeper.is_down() and sleeper.collision_layer == 0, sleeper.rise_share())
	group.queue_free()
	awakening.queue_free()
	await t.step(2)


func _test_graveyard_sleeps() -> void:
	var room: DungeonRoom = (load("res://scenes/maps/graveyard/rooms/graveyard.tscn") as PackedScene).instantiate() as DungeonRoom
	var spawns: Array[EnemySpawn] = room.spawns()
	var awakening: Awakening = room.get_node_or_null("Awakening") as Awakening
	t.check("a graveyard room is empty until it wakes", spawns.size() >= 5 and spawns.all(func(spawn: EnemySpawn) -> bool: return spawn.dormant)
		and awakening != null and awakening.sleepers == room.get_node("Enemies"), spawns.size())
	room.free()


# --- The graveyard as a dungeon ---

func _skulls_near(at: Vector3) -> Array[Projectile]:
	var found: Array[Projectile] = []
	for node: Node in player.get_parent().get_children():
		var shot: Projectile = node as Projectile
		if shot != null and shot.data.resource_path.ends_with("flaming_skull.tres") and shot.global_position.distance_to(at) < 30.0:
			found.append(shot)
	return found


func _test_tombstone() -> void:
	await _as(&"assassin", 1)
	player.stats.health_regen = 0.0
	var stone: Breakable = _add(TOMBSTONE, Vector3(0.0, 0.0, -6.0)) as Breakable
	await t.step(2)
	var before: int = _skulls_near(stone.global_position).size()
	Stats.find_in(stone).take_hit(Hit.make(1000.0, DamageType.Kind.PHYSICAL, SPOT, player))
	await t.step(1)
	var skulls: Array[Projectile] = _skulls_near(stone.global_position)
	var towards: float = skulls[-1].velocity.normalized().dot((HitQuery.center_of(player) - skulls[-1].global_position).normalized()) if skulls.size() > before else 0.0
	t.check("a broken tombstone lets loose a stray flaming skull at the nearest player", stone.is_broken() and skulls.size() == before + 1 and towards > 0.8, [skulls.size() - before, towards])
	var hurt: bool = await t.step_until(func() -> bool: return player.stats.health < player.stats.total_max_health(), 240)
	t.check("which finds them", hurt, player.stats.health)
	stone.queue_free()
	player.stats.reset()
	await t.step(2)


func _test_bull_through_tombstone() -> void:
	await _as(&"assassin", 1)
	var stone: Breakable = _add(TOMBSTONE, Vector3(0.0, 0.0, 1.0)) as Breakable
	var wall: BlockoutBox = BlockoutBox.new()
	wall.size = Vector3(8.0, 3.0, 0.6)
	wall.position = SPOT + Vector3(0.0, -SPOT.y, 7.0)
	player.get_parent().add_child(wall)
	var bull: SkeletonBull = _add(BULL, Vector3(0.0, 0.05, -8.0)) as SkeletonBull
	await t.step_until(func() -> bool: return bull.phase == SkeletonBull.Phase.CHARGE, 120)
	await t.place(SPOT + Vector3(9.0, 0.0, -3.0))
	var broken: bool = await t.step_until(func() -> bool: return stone.is_broken(), 90)
	var stunned_then: bool = Statuses.find_in(bull).is_stunned()
	var stunned: bool = await t.step_until(func() -> bool: return Statuses.find_in(bull).is_stunned(), 90)
	t.check("a charging bull smashes through a tombstone without a stop, and a wall still stuns it", broken and not stunned_then and stunned, [broken, stunned_then, stunned])
	bull.queue_free()
	wall.queue_free()
	stone.queue_free()
	player.stats.reset()
	player.statuses.clear()
	await t.step(2)


func _test_caster() -> void:
	await _as(&"assassin", 1)
	player.stats.health_regen = 0.0
	var caster: Enemy = _add(CASTER, Vector3(0.0, 0.05, -9.0)) as Enemy
	await t.step(2)
	var before: int = _skulls_near(caster.global_position).size()
	var cast: bool = await t.step_until(func() -> bool: return _skulls_near(caster.global_position).size() > before, 300)
	var bull: Enemy = BULL.instantiate() as Enemy
	t.check("the Skeleton Caster casts flaming skulls, as heavy as the bull", cast and caster.weight == 3 and bull.weight == 3, cast)
	bull.free()
	caster.queue_free()
	# Its last skull may still fly at the player.
	await t.step(240)
	var posted: Enemy = CASTER.instantiate() as Enemy
	posted.posted = true
	posted.position = SPOT + Vector3(5.0, 0.05, -5.0)
	player.get_parent().add_child(posted)
	await t.step(90)
	t.check("a posted one turns and casts, but never walks", Vector2(posted.global_position.x, posted.global_position.z).distance_to(Vector2(SPOT.x + 5.0, SPOT.z - 5.0)) < 0.3, posted.global_position)
	posted.queue_free()
	player.stats.reset()
	await t.step(2)


func _test_weights_and_scaling() -> void:
	var scaling: DungeonScaling = load("res://resources/dungeons/graveyard_scaling.tres") as DungeonScaling
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 5
	var weights: Array[int] = [1, 1, 3, 3]
	var shares: Array[float] = []
	for players: int in [1, 4]:
		var heavy: int = 0
		for i: int in 4000:
			heavy += 1 if scaling.pick(weights, players, random) >= 2 else 0
		shares.append(heavy / 4000.0)
	t.check("heavy enemies are about one roll in four alone, and over one in three with four players", absf(shares[0] - 0.25) < 0.03 and absf(shares[1] - 0.36) < 0.03, shares)
	var skeleton: Enemy = SKELETON.instantiate() as Enemy
	player.get_parent().add_child(skeleton)
	skeleton.position = SPOT + Vector3(0.0, -50.0, 0.0)
	var base: float = Stats.find_in(skeleton).total_max_health()
	skeleton.strengthen(scaling.health_factor(3), scaling.damage_bonus(3))
	var hit: Hit = Hit.make(10.0, DamageType.Kind.PHYSICAL, SPOT, skeleton)
	t.check("with three players every enemy has twice the health and hits 20% harder (round 34)", is_equal_approx(Stats.find_in(skeleton).total_max_health(), base * 2.0)
		and is_equal_approx(Stats.find_in(skeleton).health, base * 2.0) and is_equal_approx(hit.amount, 12.0), [Stats.find_in(skeleton).total_max_health(), hit.amount])
	skeleton.queue_free()


func _make_layout() -> DungeonLayout:
	var layout: DungeonLayout = DungeonLayout.new()
	for file: String in ["graveyard", "graveyard_long", "graveyard_xl"]:
		layout.rooms.append(load("res://scenes/maps/graveyard/rooms/%s.tscn" % file) as PackedScene)
	layout.final_room = load("res://scenes/maps/graveyard/rooms/ritual.tscn") as PackedScene
	layout.pool = [SKELETON, load("res://scenes/enemies/skeleton_archer.tscn") as PackedScene, BULL, CASTER]
	layout.scaling = load("res://resources/dungeons/graveyard_scaling.tres") as DungeonScaling
	layout.passage = load("res://scenes/maps/graveyard/passage.tscn") as PackedScene
	layout.layout_seed = 9
	layout.players = 1
	# Its rooms are watched from afar here.
	layout.pause_distance = 0.0
	layout.position = Vector3(400.0, -120.0, 0.0)
	return layout


func _test_layout() -> void:
	await _as(&"assassin", 1)
	var layout: DungeonLayout = _make_layout()
	player.get_parent().add_child(layout)
	var rooms: Array[DungeonRoom] = layout.placed
	var ritual_room: DungeonRoom = layout.main_way[-1]
	t.check("a run of the three graveyards is four rooms: a main way of three to the ritual, and a dead end", rooms.size() == 4 and layout.main_way.size() == 3
		and ritual_room.is_final and ritual_room.kind == &"ritual" and layout.branch.size() == 1 and layout.branch[0].used.size() == 1 and layout.links.size() == 3,
		rooms.map(func(room: DungeonRoom) -> String: return room.kind))
	var whole: Rect2 = layout.bounds()
	var cells: int = 0
	for room: DungeonRoom in rooms:
		cells += room.all_cells().size()
	t.check("its bounds hold every room and passage", layout.areas.size() == cells + 3 and layout.areas.all(func(area: Rect2) -> bool: return whole.encloses(area)), whole)
	var forest: DeadForest = layout.get_node_or_null("Forest") as DeadForest
	var trunks: Array[Node] = forest.get_child(0, true).get_children() if forest != null else []
	var inside: int = trunks.filter(func(shape: Node) -> bool:
		var at: Vector3 = (shape as Node3D).position
		return layout.areas.any(func(area: Rect2) -> bool: return area.has_point(Vector2(at.x, at.z)))).size()
	t.check("a dead forest grows around it, never in a room or a passage", trunks.size() > 200 and inside == 0, [trunks.size(), inside])
	await t.step(2)
	var spawns: Array[EnemySpawn] = []
	for room: DungeonRoom in rooms:
		spawns.append_array(room.spawns())
	t.check("on its first tick every spawn is rolled", not spawns.is_empty() and spawns.all(func(spawn: EnemySpawn) -> bool: return spawn.enemy != null), spawns.size())
	var follow: bool = true
	for room: DungeonRoom in rooms:
		for spawn: EnemySpawn in room.spawns():
			follow = follow and not spawn.enemy.respawns
	var ritual: Node = ritual_room.get_node("Ritual")
	var casters: Array[Enemy] = []
	for child: Node in ritual.get_children():
		if child is Enemy:
			casters.append(child as Enemy)
	t.check("nothing in a dungeon comes back, and the ritual's five casters stand posted, awake", follow and casters.size() == 5
		and casters.all(func(caster: Enemy) -> bool: return caster.posted and not caster.dormant and not caster.respawns and caster.record_name == "Skeleton Caster"), casters.size())
	var encounter: BossEncounter = ritual_room.get_node("BossEncounter") as BossEncounter
	for caster: Enemy in casters:
		Stats.find_in(caster).take_hit(Hit.make(100000.0, DamageType.Kind.PHYSICAL, SPOT, player))
	await t.step_until(func() -> bool: return encounter.kills == 5, 600)
	await t.step(5)
	var waits: bool = encounter.kills == 5 and not encounter.is_presenting()
	await t.place(ritual_room.to_global(Vector3(8.0, 0.05, 2.0)))
	var risen: bool = waits and await t.step_until(func() -> bool: return encounter.boss != null, 600)
	t.check("killing the five casters of the ritual raises the boss, once a player is in the room", risen and encounter.kills == 5, encounter.kills)
	if risen:
		Stats.find_in(encounter.boss).take_hit(Hit.make(1000000.0, DamageType.Kind.PHYSICAL, SPOT, player))
		await t.step(2)
	var still: int = layout.find_children("*", "Enemy", true, false).filter(func(enemy: Node) -> bool: return (enemy as Enemy).respawns).size()
	t.check("and once it falls, nothing in the run comes back", risen and still == 0, still)
	for node: Node in player.get_parent().get_children():
		if node is LootChest or node is TeleportDoor:
			node.queue_free()
	layout.queue_free()
	await t.step(2)


# --- The special rooms ---

func _test_room_kinds() -> void:
	var kinds: Array[StringName] = []
	for file: String in ["graveyard", "graveyard_long", "graveyard_xl", "graverobber", "haunted_church", "ghastly", "giant_graveyard"]:
		var room: DungeonRoom = (load(ROOMS % file) as PackedScene).instantiate() as DungeonRoom
		if not room.kind in kinds:
			kinds.append(room.kind)
		room.free()
	t.check("seven kinds of room to draw from", kinds.size() == 7, kinds)


## A run of the special rooms [param files] and the ritual at [constant FAR], on its own ground, its
## enemies rolled and the ritual's watched by nobody.
func _special_layout(files: Array[String]) -> DungeonLayout:
	var layout: DungeonLayout = _make_layout()
	layout.rooms.clear()
	for file: String in files:
		layout.rooms.append(load(ROOMS % file) as PackedScene)
	layout.position = FAR
	# Two of them and the ritual, one after another.
	layout.min_rooms = files.size() + 1
	layout.max_rooms = files.size() + 1
	layout.max_branch = 0
	var ground: BlockoutBox = BlockoutBox.new()
	ground.size = Vector3(10.0, 2.0, 10.0)
	ground.position = Vector3(0.0, -2.0, 0.0)
	layout.add_child(ground)
	layout.ground = ground
	player.get_parent().add_child(layout)
	return layout


func _room_of(layout: DungeonLayout, kind: StringName) -> DungeonRoom:
	for room: DungeonRoom in layout.placed:
		if room.kind == kind:
			return room
	return null


func _enemies_in(layout: DungeonLayout) -> Array[Enemy]:
	var found: Array[Enemy] = []
	for node: Node in layout.find_children("*", "Enemy", true, false):
		found.append(node as Enemy)
	return found


func _items_near(points: Array[Vector3], distance: float) -> Array[ItemInstance]:
	var found: Array[ItemInstance] = []
	for node: Node in player.get_tree().get_nodes_in_group(WorldItem.GROUP):
		var world_item: WorldItem = node as WorldItem
		if points.any(func(at: Vector3) -> bool: return world_item.global_position.distance_to(at) < distance):
			found.append(world_item.item)
	return found


## Walks over [param points] in turn, jumping now and then (a held jump vaults onto a ledge).
func _climb(points: Array[Vector3], ticks: int) -> int:
	var reached: int = 0
	for i: int in ticks:
		if reached >= points.size():
			break
		var to: Vector3 = points[reached] - player.global_position
		if Vector2(to.x, to.z).length() < 0.6 and player.global_position.y > points[reached].y - 0.3:
			reached += 1
			continue
		t.input.move = Vector2(to.x, to.z).normalized()
		t.input.jump = i % 30 < 18
		await t.step(1)
	t.input.release_all()
	await t.step(10)
	return reached


func _test_graves_and_church() -> void:
	await _as(&"assassin", 1)
	var layout: DungeonLayout = _special_layout(["graverobber", "haunted_church"])
	var kinds: Array[StringName] = []
	for room: DungeonRoom in layout.placed:
		kinds.append(room.kind)
	t.check("a run draws its rooms from every kind, each once, the ritual last", kinds.size() == 3 and &"graverobber" in kinds and &"church" in kinds and kinds[-1] == &"ritual", kinds)
	await t.step(2)
	var graves: Array[DugGrave] = []
	for node: Node in layout.find_children("*", "DugGrave", true, false):
		graves.append(node as DugGrave)
	var before: Array[Enemy] = _enemies_in(layout)
	var points: Array[Vector3] = []
	for grave: DugGrave in graves:
		points.append(grave.global_position)
		player.interactor.interacted.emit(grave)
	await t.step(2)
	var found: Array[ItemInstance] = _items_near(points, 4.0)
	var risen: Array[Enemy] = _enemies_in(layout).filter(func(enemy: Enemy) -> bool: return not enemy in before)
	t.check("each dug grave searched with E gives up an item or lets something climb out", graves.size() == 8 and found.size() + risen.size() == graves.size()
		and not found.is_empty() and not risen.is_empty() and risen.all(func(enemy: Enemy) -> bool: return enemy.is_rising() and not enemy.respawns), [graves.size(), found.size(), risen.size()])
	t.check("its items are at most of the dungeon's rank (F), a boss's own at its tier", found.all(func(item: ItemInstance) -> bool:
		return item.quality.rank <= layout.rank or item.quality == item.data.boss_tier), found.map(func(item: ItemInstance) -> String: return "%s %d" % [item.title(), item.quality.rank]))
	player.interactor.interacted.emit(graves[0])
	await t.step(2)
	t.check("and only once", _items_near(points, 4.0).size() == found.size() and _enemies_in(layout).size() == before.size() + risen.size()
		and graves.all(func(grave: DugGrave) -> bool: return grave.is_searched and not grave.is_in_group(Interactable.GROUP)), "")
	for node: Node in player.get_tree().get_nodes_in_group(WorldItem.GROUP):
		if points.any(func(at: Vector3) -> bool: return (node as Node3D).global_position.distance_to(at) < 4.0):
			node.queue_free()
	var church_room: DungeonRoom = _room_of(layout, &"church")
	var church: Node3D = church_room.get_node("Church") as Node3D
	var roof_casters: Array[Enemy] = []
	for spawn: EnemySpawn in church_room.spawns():
		if spawn.name.begins_with("RoofCaster"):
			roof_casters.append(spawn.enemy)
	t.check("the haunted church has three casters posted on its roof, awake", roof_casters.size() == 3 and roof_casters.all(func(caster: Enemy) -> bool:
		return caster.posted and not caster.dormant and caster.record_name == "Skeleton Caster" and caster.global_position.y > church.global_position.y + 4.7), roof_casters.size())
	var chest: LootChest = church_room.get_node("RoofChest") as LootChest
	var gear: Array[ItemInstance] = chest.items.filter(func(item: ItemInstance) -> bool: return not item.data is ConsumableData)
	t.check("and a chest up there with loot of the Necromancer's tables", not chest.items.is_empty() and chest.global_position.y > church.global_position.y + 4.7
		and gear.all(func(item: ItemInstance) -> bool: return item.quality.rank >= 1 and item.quality.rank <= 2), chest.items.map(func(item: ItemInstance) -> String: return item.title()))
	for enemy: Enemy in _enemies_in(layout):
		enemy.queue_free()
	var skulls: PracticeTurret = church.get_node("Belfry/Skulls") as PracticeTurret
	var cast: Array[Projectile] = []
	var count_skull: Callable = func(node: Node) -> void:
		if node is Projectile and (node as Projectile).data == skulls.projectile:
			cast.append(node as Projectile)
	skulls.get_parent().child_entered_tree.connect(count_skull)
	await t.place(church.to_global(Vector3(40.0, 0.05, 36.0)))
	await t.step(30)
	var far_quiet: bool = cast.is_empty()
	await t.place(church.to_global(Vector3(3.0, 0.05, 0.5)))
	await t.step(60)
	t.check("its belfry glows green and casts flaming skulls at a player in the open nave, not at one far away", far_quiet and not cast.is_empty()
		and skulls.collision_layer == 0 and (church.get_node("Belfry/Core/Model/Glow") as OmniLight3D).light_color.g > 0.9, [far_quiet, cast.size()])
	skulls.get_parent().child_entered_tree.disconnect(count_skull)
	skulls.process_mode = Node.PROCESS_MODE_DISABLED
	for skull: Variant in cast:
		if is_instance_valid(skull):
			(skull as Node).queue_free()
	player.stats.reset()
	await t.place(church.to_global(Vector3(2.5, 0.05, 9.5)))
	var steps: Array[Vector3] = []
	for step: Node3D in church.get_node("Debris").get_children().filter(func(node: Node) -> bool: return node.name.begins_with("Step")):
		steps.append(step.global_position + Vector3.UP * (step as BlockoutBox).size.y)
	steps.append(church.to_global(Vector3(0.0, 8.4, -8.0)))
	var reached: int = await _climb(steps, 1500)
	t.check("its roof is reached only from inside, up the rubble, with jumps and vaults", steps.size() == 7 and reached == steps.size()
		and player.global_position.y > church.global_position.y + 8.0, [reached, player.global_position.y])
	layout.queue_free()
	await t.place(SPOT)


func _test_ghastly_and_giants() -> void:
	await _as(&"assassin", 1)
	var layout: DungeonLayout = _special_layout(["ghastly", "giant_graveyard"])
	await t.step(2)
	for enemy: Enemy in _enemies_in(layout):
		enemy.queue_free()
	var ghastly: DungeonRoom = _room_of(layout, &"ghastly")
	var pots: Array[Breakable] = []
	for node: Node in ghastly.find_children("*", "Breakable", true, false):
		if (node as Breakable).record_name == "Pot":
			pots.append(node as Breakable)
	var capped: bool = pots.all(func(pot: Breakable) -> bool: return (pot.get_node("LootDropper") as LootDropper).highest_tier == layout.rank)
	var points: Array[Vector3] = []
	for pot: Breakable in pots:
		points.append(pot.global_position)
		Stats.find_in(pot).take_hit(Hit.make(1000.0, DamageType.Kind.PHYSICAL, pot.global_position, player))
	await t.step(2)
	var dropped: Array[ItemInstance] = _items_near(points, 3.0)
	t.check("the ghastly room's pots drop consumables and accessories, never above the dungeon's rank", pots.size() == 8 and capped and not dropped.is_empty()
		and dropped.all(func(item: ItemInstance) -> bool: return item.quality.rank <= layout.rank and (item.data is ConsumableData or item.data.kind == ItemData.Kind.ACCESSORY)),
		dropped.map(func(item: ItemInstance) -> String: return item.title()))
	for node: Node in player.get_tree().get_nodes_in_group(WorldItem.GROUP):
		if points.any(func(at: Vector3) -> bool: return (node as Node3D).global_position.distance_to(at) < 3.0):
			node.queue_free()
	t.check("spirits drift through it", ghastly.find_children("*", "Spirit", true, false).size() >= 5, "")
	items.wear("shield")
	await t.place(ghastly.global_position + Vector3(0.0, 0.05, 14.0))
	await t.step(3)
	var gloop: float = player.stats.gloop
	t.check("inside it, everyone is silenced", player.statuses.has(&"silenced") and player.stats.silenced, "")
	t.check("and spends no gloop", not player.stats.spend_gloop(5.0) and player.stats.gloop == gloop and player.stats.spend_gloop(0.0), player.stats.gloop)
	t.input.attack_alt = true
	await t.step(4)
	t.check("so no shield can be raised", not player.block.is_blocking, "")
	t.input.attack_alt = false
	await t.place(SPOT)
	await t.step(30)
	var lasting: bool = player.statuses.has(&"silenced")
	var ended: bool = await t.step_until(func() -> bool: return not player.statuses.has(&"silenced"), 90)
	t.check("which lasts a moment after leaving", lasting and ended and not player.stats.silenced and player.stats.spend_gloop(5.0), [lasting, ended])
	items.clear()
	var giants: DungeonRoom = _room_of(layout, &"giant")
	var remarks: Dictionary[String, Remark] = {}
	for node: Node in giants.find_children("*", "Remark", true, false):
		remarks[(node as Remark).lines[0]] = node as Remark
	t.check("the giant graveyard has two giant graves with something to say", remarks.size() == 2 and remarks.has("Thankfully they aren't here.") and remarks.has("What could be so big?"), remarks.keys())
	var box: RemarkBox = player.get_parent().get_node("RemarkBox") as RemarkBox
	var west: Remark = remarks.get("Thankfully they aren't here.") as Remark
	if west != null:
		await t.place(west.global_position + west.global_basis.z * 2.0 + Vector3.UP * 0.4)
		t.check("a giant grave is looked at with E", player.interactor.candidate == west and west.prompt == "Look", player.interactor.candidate)
		player.interactor.interacted.emit(west)
		t.check("and the character's own box says the line", box.visible and box.line == "Thankfully they aren't here." and box.remark == west, box.line)
		await t.step(60)
		var still: bool = box.visible
		await t.step(200)
		t.check("for a few seconds", still and not box.visible, "")
		player.interactor.interacted.emit(west)
		await t.place(SPOT)
		await t.step(2)
		t.check("walking away closes it", not box.visible, "")
	var talker: Remark = Remark.new()
	talker.lines = PackedStringArray(["One.", "Two."])
	player.get_parent().add_child(talker)
	talker.global_position = player.global_position
	player.interactor.interacted.emit(talker)
	var first: String = box.line
	player.interactor.interacted.emit(talker)
	t.check("its lines come in turn", first == "One." and box.line == "Two.", [first, box.line])
	talker.queue_free()
	box.close()
	layout.queue_free()
	await t.step(2)


# --- Stage 2: the Lich set, accessories and gloves ---

## A skeleton that lies still under the ground, to hit with or be hit by.
func _still_skeleton(offset: Vector3) -> Enemy:
	var skeleton: Enemy = SKELETON.instantiate() as Enemy
	skeleton.dormant = true
	skeleton.respawns = false
	skeleton.position = SPOT + offset
	player.get_parent().add_child(skeleton)
	return skeleton


func _test_cursed_finger() -> void:
	await _as(&"assassin", 1)
	var finger: ItemInstance = items.wear("cursed_finger", InventoryCommand.ANY_SLOT, 2)
	var stats: Stats = player.stats
	t.check("the Cursed Finger takes health and gives gloop and its regeneration", stats.bonus(&"max_health") < 0.0 and stats.total_max_health() < 100.0
		and stats.bonus(&"max_gloop") > 0.0 and stats.bonus(&"gloop_regen") > 0.0 and finger.data.category == ItemData.Category.SET, [stats.total_max_health(), stats.total_max_gloop()])
	var lich: ItemSet = ItemSetRegistry.find_for(&"cursed_finger")
	t.check("it is the Lich set's only piece yet, so the set stays incomplete", lich != null and lich.id == &"lich" and player.inventory.complete_set() == null
		and lich.buff is GloopBodyEffect and lich.pieces.size() == 4, lich.pieces)
	items.clear()
	stats.reset()
	var pact: GloopBodyEffect = (lich.buff as GloopBodyEffect).duplicate() as GloopBodyEffect
	pact.enter(player, null, ItemQuality.lowest())
	stats.take_damage(30.0)
	var after_first: Array[float] = [stats.health, stats.gloop]
	stats.take_damage(stats.gloop + 10.0)
	t.check("its pact takes damage from gloop instead of health, while there is gloop", after_first == [100.0, 70.0] and stats.gloop == 0.0 and is_equal_approx(stats.health, 90.0), [after_first, stats.health, stats.gloop])
	pact.leave()
	stats.reset()
	stats.take_damage(30.0)
	t.check("and only while it runs", is_equal_approx(stats.health, 70.0) and stats.gloop == 100.0, [stats.health, stats.gloop])
	stats.reset()


func _test_fighting_and_wounds() -> void:
	await _as(&"assassin", 1)
	var stats: Stats = player.stats
	items.wear("war_drum", InventoryCommand.ANY_SLOT, 3)
	var drum: float = stats.bonus(&"fight_damage")
	var amounts: Array[float] = []
	for seconds: float in [0.0, 5.0, 30.0]:
		stats.fighting_for = seconds
		amounts.append(Hit.make(10.0, DamageType.Kind.PHYSICAL, SPOT, player).amount)
	var fire: float = Hit.make(10.0, DamageType.Kind.FIRE, SPOT, player).amount
	t.check("the War Drum adds physical damage the longer the fight, all of it after 10 s", drum > 0.1 and is_equal_approx(amounts[0], 10.0)
		and is_equal_approx(amounts[1], 10.0 * (1.0 + drum * 0.5)) and is_equal_approx(amounts[2], 10.0 * (1.0 + drum)) and is_equal_approx(fire, 10.0), [drum, amounts, fire])
	stats.fighting_for = 0.0
	stats.enter_combat()
	await t.step(60)
	var fought: float = stats.fighting_for
	stats.reset()
	await t.step(1)
	t.check("the fight is timed while in combat, and over with it", fought > 0.9 and fought < 1.1 and stats.fighting_for == 0.0, fought)
	items.clear()
	items.wear("cracked_heart", InventoryCommand.ANY_SLOT, 3)
	var heart: float = stats.bonus(&"wounded_damage")
	stats.reset()
	var whole: float = Hit.make(10.0, DamageType.Kind.FIRE, SPOT, player).amount
	stats.take_damage(stats.total_max_health() * 0.5)
	var half: float = Hit.make(10.0, DamageType.Kind.FIRE, SPOT, player).amount
	t.check("the Cracked Heart hits harder the more health is missing", heart > 0.2 and is_equal_approx(whole, 10.0) and is_equal_approx(half, 10.0 * (1.0 + heart * 0.5)), [heart, whole, half])
	items.clear()
	stats.reset()


func _test_status_charms() -> void:
	await _as(&"assassin", 1)
	var stats: Stats = player.stats
	var slowed: StatusData = load("res://resources/statuses/slowed.tres") as StatusData
	var cursed: Enemy = _still_skeleton(Vector3(0.0, 0.0, 30.0))
	await t.step(2)
	items.wear("evil_eye", InventoryCommand.ANY_SLOT, 3)
	var eye: float = stats.bonus(&"status_guard")
	stats.take_hit(Hit.make(20.0, DamageType.Kind.PHYSICAL, Stats.NO_SOURCE, cursed))
	var plain: float = stats.total_max_health() - stats.health
	stats.reset()
	Statuses.find_in(cursed).apply(slowed)
	Statuses.find_in(cursed).apply(load("res://resources/statuses/aloft.tres") as StatusData)
	stats.take_hit(Hit.make(20.0, DamageType.Kind.PHYSICAL, Stats.NO_SOURCE, cursed))
	var softer: float = stats.total_max_health() - stats.health
	t.check("the Evil Eye takes less from an enemy for every status it carries", eye > 0.05 and is_equal_approx(plain, 20.0) and is_equal_approx(softer, 20.0 * (1.0 - 2.0 * eye)), [eye, plain, softer])
	stats.reset()
	items.clear()
	items.wear("hourglass", InventoryCommand.ANY_SLOT, 3)
	var glass: float = stats.bonus(&"status_duration")
	var target: Statuses = Statuses.find_in(cursed)
	target.clear()
	target.apply(slowed, player)
	var given: float = target.all()[0].duration
	target.clear()
	target.apply(slowed, cursed)
	var by_other: float = target.all()[0].duration
	t.check("the Hourglass makes the statuses its wearer gives last longer", glass > 0.1 and is_equal_approx(given, slowed.duration * (1.0 + glass)) and is_equal_approx(by_other, slowed.duration), [glass, given, by_other])
	target.clear()
	items.clear()
	cursed.queue_free()
	await t.step(2)


func _test_lifesteal_and_feast() -> void:
	await _as(&"assassin", 1)
	var stats: Stats = player.stats
	stats.health_regen = 0.0
	var dummy: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -4.0))
	await t.step(2)
	items.wear("vampire_fang", InventoryCommand.ANY_SLOT, 3)
	var fang: float = stats.bonus(&"physical_lifesteal")
	stats.take_damage(50.0)
	var low: float = stats.health
	Stats.find_in(dummy).take_hit(Hit.make(20.0, DamageType.Kind.PHYSICAL, SPOT, player))
	var after_physical: float = stats.health
	Stats.find_in(dummy).take_hit(Hit.make(20.0, DamageType.Kind.FIRE, SPOT, player))
	t.check("the Vampire Fang heals a share of physical damage dealt, not of magic", fang > 0.05 and is_equal_approx(after_physical, low + 20.0 * fang)
		and is_equal_approx(stats.health, after_physical), [fang, low, after_physical, stats.health])
	items.clear()
	stats.reset()
	items.wear("bone_spoon", InventoryCommand.ANY_SLOT, 3)
	var spoon: float = stats.bonus(&"kill_regen")
	var before: float = stats.health_regen_rate()
	var prey: Enemy = _still_skeleton(Vector3(0.0, 0.0, 30.0))
	await t.step(2)
	Stats.find_in(prey).take_hit(Hit.make(100000.0, DamageType.Kind.PHYSICAL, SPOT, player))
	var feasting: Array[float] = [stats.health_regen_rate(), stats.gloop_regen_rate()]
	await t.step(roundi(stats.feast_time * 60.0) + 5)
	t.check("the Bone Spoon gives health and gloop regeneration for a while after a kill", spoon > 1.0 and is_equal_approx(feasting[0], before + spoon)
		and is_equal_approx(stats.health_regen_rate(), before) and stats.feast_left == 0.0, [spoon, before, feasting])
	items.clear()
	stats.reset()
	dummy.queue_free()
	if is_instance_valid(prey):
		prey.queue_free()
	await t.step(2)


func _jump_height() -> float:
	await t.place(SPOT)
	var start: float = player.global_position.y
	var top: float = start
	t.input.jump = true
	for i: int in 70:
		await t.step(1)
		top = maxf(top, player.global_position.y)
	t.input.release_all()
	await t.step(40)
	return top - start


func _test_dandelion() -> void:
	await _as(&"assassin", 1)
	var plain: float = await _jump_height()
	items.wear("dandelion", InventoryCommand.ANY_SLOT, 3)
	var light: float = player.stats.bonus(&"lightness")
	var higher: float = await _jump_height()
	t.check("the Dandelion lowers gravity, so jumps go higher", light > 0.1 and is_equal_approx(player.movement.motor.gravity_multiplier, 1.0 - light)
		and higher > plain * 1.08, [light, plain, higher])
	items.clear()
	t.check("and only while worn", player.movement.motor.gravity_multiplier == 1.0, player.movement.motor.gravity_multiplier)


func _test_gloves() -> void:
	await _as(&"assassin", 1)
	var plain: AttackData = AttackData.new()
	for glove: Array in [["barbed_gloves", &"bleeding", &"added_physical"], ["ember_gloves", &"burning", &"added_fire"], ["venom_gloves", &"poisoned", &"added_poison"]]:
		items.clear()
		items.wear(glove[0], InventoryCommand.ANY_SLOT, 6)
		var added: float = player.stats.bonus(glove[2])
		var normal: Hit = Hit.make(10.0, DamageType.Kind.PHYSICAL, SPOT, player)
		player.combat._add_status(normal, plain)
		var critical: Hit = Hit.make(10.0, DamageType.Kind.FIRE, SPOT, player, true)
		player.combat._add_status(critical, plain)
		var adds: bool = is_equal_approx(normal.amount, 10.0 + added) if glove[2] == &"added_physical" else (normal.rider != null and is_equal_approx(normal.rider.amount, added) and is_equal_approx(normal.amount, 10.0))
		t.check("%s: critical hits of any kind give %s, others never, and physical hits add damage of its kind" % [glove[0], glove[1]], added > 0.0 and adds
			and normal.critical_status == null and critical.critical_status != null and critical.critical_status.id == glove[1]
			and is_equal_approx(critical.critical_power, ItemQuality.all()[6].multiplier) and critical.rider == null, [added, critical.critical_status])
	var dummy: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -4.0))
	await t.step(2)
	var types: Array[DamageType.Kind] = []
	Stats.find_in(dummy).damaged.connect(func(_amount: float, type: DamageType.Kind, _critical: bool) -> void: types.append(type))
	var hit: Hit = Hit.make(10.0, DamageType.Kind.PHYSICAL, SPOT, player, true)
	hit.status = load("res://resources/statuses/slowed.tres") as StatusData
	player.combat._add_status(hit, plain)
	hit.status = load("res://resources/statuses/slowed.tres") as StatusData
	Stats.find_in(dummy).take_hit(hit)
	t.check("the added poison lands with the hit", types.size() == 2 and types[0] == DamageType.Kind.PHYSICAL and types[1] == DamageType.Kind.POISON, types)
	t.check("and the critical hit's poison beside what the attack gives itself", Statuses.find_in(dummy).has(&"poisoned") and Statuses.find_in(dummy).has(&"slowed"), "")
	Statuses.find_in(dummy).clear()
	dummy.queue_free()
	items.clear()
	await t.step(2)


func _test_new_drops() -> void:
	var common: LootTable = load("res://resources/loot/dummy_loot.tres") as LootTable
	var ids: Array[StringName] = []
	for entry: LootEntry in common.entries:
		ids.append(entry.item.id)
	var missing: Array[String] = []
	for id: String in ["war_drum", "evil_eye", "hourglass", "vampire_fang", "leech_locket", "eel_scale", "dandelion", "cracked_heart", "barbed_gloves",
			"ember_gloves", "venom_gloves"]:
		if not StringName(id) in ids:
			missing.append(id)
	t.check("the new accessories and gloves drop from the common table, the Cursed Finger only from the Necromancer and the Bone Spoon only in the graveyard",
		missing.is_empty() and not &"cursed_finger" in ids and not &"bone_spoon" in ids, missing)

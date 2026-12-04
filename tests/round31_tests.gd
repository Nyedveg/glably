class_name Round31Tests
extends RefCounted
## Round 31: one shadow map and no shadows from ghosts, melee models that strike with their -Y side, twice the
## resting regeneration, pets that fight only in combat, have weight, tilt, flutter and jingle, the portal's side
## walls, enemies that find their way, jump, dash and always know where the players of an awake room are,
## stagger by a share of health, a dead character staying where it died as a puddle, the one red warning, the
## bull's sounds and no warning on the ground, the sunken pit, no bull in the bog, gates and fences on the map,
## which turns and closes with Escape, moving frames in the hotbar, texts with facts only, the one Engineer's
## Manual, slow Throwing Knives, the abilities' long form with Shift, and the pedestals' character select.

const ROOMS: String = "res://scenes/maps/graveyard/rooms/%s.tscn"
const ESTATE: String = "res://scenes/maps/estate.tscn"
## Free ground far from everything, where one room at a time stands on ground of its own.
const LONE: Vector3 = Vector3(-400.0, 0.0, -400.0)
## A field of its own for fights.
const FIELD: Vector3 = Vector3(-700.0, 0.0, 700.0)
const SPOT: Vector3 = Vector3(-30.0, 0.05, 40.0)
const SKELETON: PackedScene = preload("res://scenes/enemies/skeleton.tscn")
const ARCHER: PackedScene = preload("res://scenes/enemies/skeleton_archer.tscn")
const BULL: PackedScene = preload("res://scenes/enemies/skeleton_bull.tscn")
const BRUTE: PackedScene = preload("res://scenes/enemies/skeleton_brute.tscn")
const NECROMANCER: PackedScene = preload("res://scenes/enemies/necromancer.tscn")

var t: TestRunner
var items: ItemTests
var player: Player


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player


func run() -> void:
	items.clear()
	_test_looks()
	_test_melee_models()
	_test_items()
	_test_texts()
	_test_details()
	await _test_hotbar_frames()
	await _test_pets()
	await _test_pet_weight()
	_test_warnings()
	await _test_bull()
	await _test_stagger()
	await _test_dash()
	await _test_paths()
	await _test_round_a_hut()
	await _test_knows_players()
	await _test_pit()
	_test_entrance()
	await _test_map()
	await _test_gone()
	await _test_glide()
	await _test_character_select()
	items.clear()
	await t.place(TestRunner.OPEN_GROUND)


func _test_looks() -> void:
	for path: String in ["res://scenes/maps/graveyard.tscn", "res://scenes/maps/test_map.tscn", ESTATE]:
		var state: SceneState = (load(path) as PackedScene).get_state()
		var modes: Array[int] = []
		for i: int in state.get_node_count():
			if state.get_node_type(i) == &"DirectionalLight3D" and _property(state, i, &"shadow_enabled") == true:
				modes.append(int(_property(state, i, &"directional_shadow_mode")) if _property(state, i, &"directional_shadow_mode") != null else 2)
		t.check("%s has one shadow map, so no line where a finer one ends" % path.get_file(), not modes.is_empty() and modes.all(func(mode: int) -> bool: return mode == 0), modes)
	var casting: Array[String] = []
	for path: String in ["res://scenes/props/graveyard/spirit.tscn", "res://scenes/enemies/lane_ghost.tscn"]:
		var ghost: Node = (load(path) as PackedScene).instantiate()
		for mesh: Node in ghost.find_children("*", "GeometryInstance3D", true, false):
			if (mesh as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				casting.append("%s/%s" % [path.get_file(), mesh.name])
		ghost.free()
	for file: String in DirAccess.get_files_at("res://scenes/maps/graveyard/rooms"):
		var room: Node = (load("res://scenes/maps/graveyard/rooms/" + file) as PackedScene).instantiate()
		for motes: Node in room.find_children("*", "CPUParticles3D", true, false):
			if (motes as CPUParticles3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				casting.append("%s/%s" % [file, motes.name])
		room.free()
	t.check("spirits, ghosts and motes cast no shadows", casting.is_empty(), casting)
	t.check("out of combat health and gloop come back six times as fast", (load("res://resources/attribute_config.tres") as AttributeConfig).resting_regen == 6.0, "")


func _property(state: SceneState, node: int, key: StringName) -> Variant:
	for p: int in state.get_node_property_count(node):
		if state.get_node_property_name(node, p) == key:
			return state.get_node_property_value(node, p)
	return null


## Heads stand out along Y, the striking side at -Y, so any holder that points them up shows them to the front.
func _test_melee_models() -> void:
	var sideways: Array[String] = []
	for id: String in ["maul", "bone_crusher", "battle_axe", "handaxe"]:
		var model: Node3D = ItemTests.load_item(id).model.instantiate() as Node3D
		var box: AABB = AABB()
		var first: bool = true
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh: MeshInstance3D = node as MeshInstance3D
			var area: AABB = mesh.transform * mesh.get_aabb()
			box = area if first else box.merge(area)
			first = false
		var below: float = -box.position.y
		var above: float = box.end.y
		if box.size.y < box.size.x * 1.2 or (id.ends_with("axe") and below < above * 1.2):
			sideways.append("%s %s" % [id, box])
		model.free()
	t.check("hammers and axes strike with their -Y side, not sideways", sideways.is_empty(), sideways)


func _test_items() -> void:
	var manual: SpecialData = ItemTests.load_item("engineers_manual") as SpecialData
	var commands: Array = manual.moves.map(func(spell: Spell) -> Array: return spell.command)
	t.check("one Engineer's Manual builds the sentry and the campfire, each with its own command", manual.moves.size() == 2 and manual.subclass == "Engineer"
		and commands[0] != commands[1] and not ResourceLoader.exists("res://resources/items/survival_manual.tres") and not ResourceLoader.exists("res://resources/items/manual_of_bolts.tres"), commands)
	var knives: WeaponData = ItemTests.load_item("throwing_knives") as WeaponData
	t.check("Throwing Knives are slow and hit three times as hard", knives.pace == WeaponData.Pace.SLOW and is_equal_approx(knives.damage_factor, 3.0), knives.pace)
	var low: Array[String] = []
	for id: String in ["barbed_gloves", "ember_gloves", "venom_gloves"]:
		var data: ItemData = ItemTests.load_item(id)
		if data.lowest_tier == null or data.lowest_tier.label != "C" or not data.effect is CritStatusEffect:
			low.append(id)
	t.check("the gloves that give a status exist from C and do it with critical hits", low.is_empty(), low)
	var flail: WeaponData = ItemTests.load_item("morning_star") as WeaponData
	t.check("the Morning Star no longer stuns: its blows stagger", flail.primary.status == null and flail.special.status == null, flail.primary.status)
	var gun: AttackData = (ItemTests.load_item("blunderbuss") as WeaponData).primary
	var pistol: AttackData = (ItemTests.load_item("flintlock") as WeaponData).primary
	t.check("the Blunderbuss has a heavier shot of its own", gun.sound != null and gun.sound != pistol.sound, gun.sound)


func _test_texts() -> void:
	var flavored: Array[String] = []
	var plain: Array[String] = []
	for file: String in DirAccess.get_files_at(ItemTests.ITEM_FOLDER):
		if not file.ends_with(".tres"):
			continue
		var data: ItemData = load(ItemTests.ITEM_FOLDER + file) as ItemData
		var is_special: bool = data.category in [ItemData.Category.RELIC, ItemData.Category.LEGENDARY]
		if is_special and data.description.is_empty():
			plain.append(file)
		if not is_special and not data.description.is_empty() and data.kind in [ItemData.Kind.HAT, ItemData.Kind.ARMOR, ItemData.Kind.ACCESSORY, ItemData.Kind.HANDS]:
			flavored.append(file)
	t.check("flavor text is left on relics and legendary items only", flavored.is_empty() and plain.is_empty(), [flavored, plain])
	t.check("scrolls say that they are used up", ItemTests.load_item("scroll_of_fireball").description.contains("Used up"), "")


func _test_details() -> void:
	var tall: Array[String] = []
	var without: Array[String] = []
	for file: String in DirAccess.get_files_at(ItemTests.ITEM_FOLDER):
		var data: ItemData = load(ItemTests.ITEM_FOLDER + file) as ItemData if file.ends_with(".tres") else null
		var consumable: ConsumableData = data as ConsumableData
		if data == null or not (data is SpecialData or (consumable != null and consumable.spell != null)):
			continue
		var card: ItemCard = ItemCard.of(ItemInstance.create(data, ItemQuality.all()[mini(9, data.top_rank())]), player)
		# Arcane Focus has no ability of its own.
		if card.details.is_empty() and data.id != &"arcane_focus":
			without.append(file)
		if ItemCardView.height_of(card, true) > 360.0 - ItemCardView.TAB_HEIGHT - 2.0:
			tall.append("%s %s" % [file, ItemCardView.height_of(card, true)])
	t.check("every special, scroll and cantrip has the long form of its abilities, and it fits on the screen", tall.is_empty() and without.is_empty(), [tall, without])
	var flask: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("poison_flask")), player)
	var labels: Array = flask.details[0].rows.map(func(row: ItemCard.Row) -> String: return row.label)
	t.check("the Poison Flask's tells its range, its puddle, its damage in all and what it grows with", "Range" in labels and "Puddle" in labels and "In all" in labels
		and "Per Viscosity" in labels and flask.details[0].rows.back().value == "attributes, tier", labels)
	var sparks: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("scroll_of_sparks")), player)
	labels = sparks.details[0].rows.map(func(row: ItemCard.Row) -> String: return row.label)
	t.check("the Scroll of Sparks' what a point of Viscosity adds, and to how many enemies", "Per Viscosity" in labels and "Enemies hit" in labels, labels)
	t.check("without Shift a card keeps its short form", ItemCardView.height_of(flask) != ItemCardView.height_of(flask, true), "")


func _test_hotbar_frames() -> void:
	items.clear()
	items.wear("scroll_of_skulls", InventoryCommand.ANY_SLOT, 4)
	await t.step(2)
	var bar: SlotBar = player.get_parent().get_node("Hud/SlotBar") as SlotBar
	var before: Array = bar._state()
	# Real time: the headless run is faster than the clock the frame moves by.
	OS.delay_msec(100)
	t.check("a relic's frame moves in the hotbar too", ItemFrame.moves(player.hotbar.item_in(0)) and bar._state() != before, before)
	items.clear()
	items.wear("scroll_of_fireball")
	await t.step(2)
	before = bar._state()
	# Real time: the headless run is faster than the clock the frame moves by.
	OS.delay_msec(100)
	t.check("and nothing is drawn again for a plain one", bar._state() == before, "")
	items.clear()


# --- Pets ---

func _field() -> BlockoutBox:
	var ground: BlockoutBox = BlockoutBox.new()
	ground.size = Vector3(60.0, 2.0, 60.0)
	ground.position = FIELD + Vector3(0.0, -2.0, 0.0)
	player.get_parent().add_child(ground)
	return ground


func _pet() -> PetEffect:
	for effect: ItemEffect in player.effects.all():
		if effect is PetEffect:
			return effect as PetEffect
	return null


func _test_pets() -> void:
	var ground: BlockoutBox = _field()
	items.clear()
	await t.place(FIELD + Vector3(0.0, 0.05, 0.0))
	player.stats.reset()
	items.wear("shell_tortoise", InventoryCommand.ANY_SLOT, 6)
	await t.step(20)
	var dummy: Node3D = CombatTests.DUMMY_SCENE.instantiate() as Node3D
	dummy.position = FIELD + Vector3(0.5, 0.0, -0.8)
	player.get_parent().add_child(dummy)
	player.stats.reset()
	await t.step(60)
	var peaceful: bool = not player.stats.is_in_combat() and Stats.find_in(dummy).health == Stats.find_in(dummy).total_max_health()
	player.stats.enter_combat()
	var fought: bool = await t.step_until(func() -> bool: return Stats.find_in(dummy).health < Stats.find_in(dummy).total_max_health(), 200)
	t.check("a pet attacks only while its wearer is in combat", peaceful and fought, [peaceful, fought])
	var pet: PetEffect = _pet()
	pet.special_per_point = 1000.0
	player.attributes.total.set_value(AttributeValues.Kind.VISCOSITY, 50.0)
	var counts: Array[int] = [0, 0]
	var gift: Callable = func() -> void: counts[0] += 1
	var strike: Callable = func(_index: int, _target: Vector3) -> void: counts[1] += 1
	pet.gifted.connect(gift)
	pet.struck.connect(strike)
	player.stats.enter_combat()
	var visual: PetVisual = null
	for node: Node in player.find_children("*", "PetVisual", true, false):
		visual = node as PetVisual
	var lunge: float = visual._lunge_left
	pet._strike(0)
	pet.gifted.disconnect(gift)
	pet.struck.disconnect(strike)
	t.check("a special that helps its wearer is shown as a gift, not as an attack", counts == [1, 0] and visual._sparkles.emitting and visual._lunge_left == lunge
		and visual.jingle != null, [counts, visual.visible, visual._sparkles.emitting, lunge, visual._lunge_left])
	dummy.queue_free()
	items.clear()
	for id: String in ["lantern_moth", "flitter_bat"]:
		items.wear(id)
		await t.step(5)
		visual = null
		for node: Node in player.find_children("*", "PetVisual", true, false):
			if not node.is_queued_for_deletion():
				visual = node as PetVisual
		var wing: Node3D = visual._wings.keys()[0] if not visual._wings.is_empty() else null
		var angles: Dictionary[float, bool] = {}
		for i: int in 40:
			await t.step(1)
			if wing != null:
				angles[snappedf(wing.rotation.z, 0.01)] = true
		t.check("the %s's wings flutter, and it hovers" % id.replace("_", " "), visual._wings.size() >= 2 and angles.size() > 3 and not visual.on_ground and _pet().flies, angles.size())
		items.clear()
		await t.step(2)
	ground.queue_free()
	player.refresh_stats()
	player.statuses.clear()
	player.stats.reset()
	await t.place(SPOT)


## A walking pet stays on the ground, falls like everything, hops up and leans with the slope.
func _test_pet_weight() -> void:
	items.clear()
	await t.place(SPOT)
	items.wear("pill_bug", InventoryCommand.ANY_SLOT, 13)
	await t.step(30)
	var pet: PetEffect = _pet()
	t.input.jump = true
	var highest: float = 0.0
	for i: int in 25:
		await t.step(1)
		highest = maxf(highest, pet.positions[0].y)
	t.input.release_all()
	t.check("while its wearer jumps, a walking pet stays on the ground", highest < 0.4 and player.global_position.y > 0.5, [highest, player.global_position.y])
	await t.step(60)
	pet.positions[0] += Vector3.UP * 3.0
	pet.velocity = Vector3.ZERO
	await t.step(9)
	var fallen: float = 3.0 - pet.positions[0].y
	t.check("and falls with gravity", absf(fallen - 0.5 * pet.gravity * 0.15 * 0.15) < 0.25, fallen)
	items.clear()
	var tilted: BlockoutBox = BlockoutBox.new()
	tilted.size = Vector3(8.0, 1.0, 8.0)
	tilted.position = SPOT + Vector3(0.0, 3.0, 0.0)
	tilted.rotation.x = deg_to_rad(20.0)
	player.get_parent().add_child(tilted)
	items.wear("pill_bug", InventoryCommand.ANY_SLOT, 13)
	await t.step(5)
	var visual: PetVisual = null
	for node: Node in player.find_children("*", "PetVisual", true, false):
		if not node.is_queued_for_deletion():
			visual = node as PetVisual
	visual.set_process(false)
	visual.global_position = tilted.to_global(Vector3(0.0, 1.0, 0.0))
	var up: Vector3 = visual._ground_normal()
	t.check("on a slope it stands tilted with the ground", up.dot(tilted.global_basis.y) > 0.99 and up.y < 0.97, up)
	tilted.queue_free()
	items.clear()
	await t.step(2)


# --- Warnings, the bull ---

func _test_warnings() -> void:
	var fireball: SkyFireball = SkyFireball.new()
	var necromancer: Necromancer = NECROMANCER.instantiate() as Necromancer
	var bull: SkeletonBull = BULL.instantiate() as SkeletonBull
	t.check("every telegraphed attack warns for a second, in red", Telegraph.TIME == 1.0 and fireball.delay == 1.0 and necromancer.fireball_delay == 1.0 and bull.paw_time == 1.0
		and Telegraph.COLOR.r > 0.9 and Telegraph.COLOR.g < 0.2, [fireball.delay, necromancer.fireball_delay, bull.paw_time])
	var sounds: Array[ChipSound] = [bull.growl_sound, bull.bellow_sound, bull.ram_sound, bull.crash_sound]
	t.check("the bull growls while pawing, bellows as it charges, and is heard ramming someone or a wall", sounds.all(func(sound: ChipSound) -> bool: return sound != null), "")
	fireball.free()
	necromancer.free()
	bull.free()


func _test_bull() -> void:
	var ground: BlockoutBox = _field()
	await t.place(FIELD + Vector3(0.0, 0.05, 0.0))
	player.stats.reset()
	var bull: SkeletonBull = BULL.instantiate() as SkeletonBull
	bull.respawns = false
	bull.position = FIELD + Vector3(0.0, 0.05, -8.0)
	player.get_parent().add_child(bull)
	var pawed: bool = await t.step_until(func() -> bool: return bull.phase == SkeletonBull.Phase.PAW, 200)
	await t.step(3)
	var warnings: int = player.get_parent().find_children("*", "Telegraph", true, false).size()
	var ticks: int = 3
	while bull.phase == SkeletonBull.Phase.PAW and ticks < 120:
		await t.step(1)
		ticks += 1
	t.check("it paws for a second, without a warning on the ground", pawed and warnings == 0 and absi(ticks - 60) <= 3, [pawed, warnings, ticks])
	bull.queue_free()
	ground.queue_free()
	player.stats.reset()
	await t.place(SPOT)


# --- Stagger ---

func _test_stagger() -> void:
	var ground: BlockoutBox = _field()
	await t.place(FIELD + Vector3(0.0, 0.05, 20.0))
	var skeleton: Enemy = await _enemy(SKELETON, FIELD + Vector3(0.0, 0.05, -15.0))
	skeleton.posted = true
	var stats: Stats = Stats.find_in(skeleton)
	var whole: float = stats.total_max_health()
	stats.take_hit(_melee(whole * skeleton.poise * 0.5))
	var light: bool = skeleton.is_staggered()
	stats.take_hit(_melee(whole * skeleton.poise * 1.5))
	var held: float = skeleton._stagger_left
	stats.reset()
	await t.step(80)
	var over: bool = not skeleton.is_staggered()
	stats.take_hit(_melee(whole * 0.5))
	var longer: float = skeleton._stagger_left
	t.check("a melee hit for a share of its health staggers, a light one does not, and a heavier one for longer", not light and held > 0.3 and over and longer > held * 2.0, [light, held, over, longer])
	stats.reset()
	var ever_free: bool = false
	for i: int in 10:
		stats.take_hit(_melee(whole * 0.05))
		for j: int in 15:
			await t.step(1)
			ever_free = ever_free or not skeleton.is_staggered()
	t.check("hit again and again up close it never gets to act", not ever_free, "")
	stats.reset()
	await t.step(90)
	stats.take_hit(Hit.make(whole * 0.5, DamageType.Kind.PHYSICAL, Stats.NO_SOURCE))
	var by_shot: bool = skeleton.is_staggered()
	stats.reset()
	var cut: Enemy = await _enemy(SKELETON, FIELD + Vector3(0.0, 0.05, 18.9))
	var began: bool = await t.step_until(func() -> bool: return cut._hit_in >= 0.0, 200)
	Stats.find_in(cut).take_hit(_melee(whole * 0.1))
	t.check("it cuts an attack that has begun; only melee does", began and cut._hit_in < 0.0 and not by_shot, [began, cut._hit_in, by_shot])
	cut.queue_free()
	skeleton.queue_free()
	var immune: Array[float] = []
	for scene: PackedScene in [BRUTE, BULL, NECROMANCER]:
		var big: Enemy = scene.instantiate() as Enemy
		immune.append(big.poise)
		big.free()
	t.check("the big ones, the bull and the Necromancer cannot be staggered", immune == [0.0, 0.0, 0.0], immune)
	ground.queue_free()
	player.stats.reset()
	await t.place(SPOT)


func _melee(amount: float) -> Hit:
	var hit: Hit = Hit.make(amount, DamageType.Kind.PHYSICAL, Stats.NO_SOURCE)
	hit.is_melee = true
	return hit


func _enemy(scene: PackedScene, at: Vector3, parent: Node = null) -> Enemy:
	var enemy: Enemy = scene.instantiate() as Enemy
	enemy.respawns = false
	enemy.position = at if parent == null else (parent as Node3D).to_local(at)
	(parent if parent != null else player.get_parent()).add_child(enemy)
	enemy.reset_physics_interpolation()
	await t.step(2)
	return enemy


# --- Finding a way ---

func _test_dash() -> void:
	var ground: BlockoutBox = _field()
	await t.place(FIELD + Vector3(0.0, 0.05, 0.0))
	player.stats.reset()
	var skeleton: Enemy = await _enemy(SKELETON, FIELD + Vector3(0.0, 0.05, -6.0))
	skeleton.speed = 0.0
	skeleton._dash_wait = 0.0
	var dashed: bool = await t.step_until(func() -> bool: return skeleton._dash_left > 0.0, 60)
	var fastest: float = 0.0
	for i: int in 40:
		await t.step(1)
		fastest = maxf(fastest, Vector2(skeleton.velocity.x, skeleton.velocity.z).length())
	var near: float = skeleton.global_position.distance_to(player.global_position)
	var archer: Enemy = ARCHER.instantiate() as Enemy
	t.check("a sword skeleton closes the gap with a dash, others do not", dashed and fastest > 10.0 and near < 3.0 and archer.dash_speed == 0.0, [dashed, fastest, near])
	archer.free()
	skeleton.queue_free()
	ground.queue_free()
	player.stats.reset()
	await t.place(SPOT)


## A room of its own without enemies or a layout: a wall with a low stone beside it, a hut, a pit.
func _bare_room() -> DungeonRoom:
	var room: DungeonRoom = DungeonRoom.new()
	room.size = Vector2(20.0, 20.0)
	room.wakes_by_itself = false
	room.position = LONE
	for box: Array in [["Ground", Vector3(40.0, 2.0, 40.0), Vector3(0.0, -2.0, 0.0)], ["Wall", Vector3(12.0, 4.0, 1.0), Vector3(-4.0, 0.0, 0.0)],
			["Stone", Vector3(8.0, 1.1, 1.0), Vector3(6.0, 0.0, 0.0)]]:
		var block: BlockoutBox = BlockoutBox.new()
		block.name = box[0]
		block.size = box[1]
		block.position = box[2]
		room.add_child(block)
	return room


func _survey(room: DungeonRoom, at_once: int) -> RoomPaths:
	var paths: RoomPaths = RoomPaths.new(room)
	while not paths.is_ready():
		paths.survey(room.get_world_3d().direct_space_state, at_once)
	return paths


func _test_paths() -> void:
	var room: DungeonRoom = _bare_room()
	player.get_parent().add_child(room)
	await t.step(3)
	# A last bite larger than what is left must lay the paths too.
	var paths: RoomPaths = _survey(room, 70)
	var from: Vector3 = room.to_global(Vector3(-6.0, 0.0, 5.0))
	var to: Vector3 = room.to_global(Vector3(-6.0, 0.0, -5.0))
	var over: PackedVector3Array = paths.path(from, to, true)
	var highest: float = 0.0
	var through: bool = false
	for point: Vector3 in over:
		var local: Vector3 = room.to_local(point)
		highest = maxf(highest, local.y)
		through = through or (absf(local.z) < 0.6 and local.x < 1.5)
	t.check("a path leads round the wall, over the low stone for those that jump", over.size() > 10 and not through and absf(highest - 1.1) < 0.2, [over.size(), through, highest])
	var walked: PackedVector3Array = paths.path(from, to, false)
	var climbs: bool = false
	for point: Vector3 in walked:
		climbs = climbs or room.to_local(point).y > 0.6
	t.check("those that do not jump get as near as they can", not climbs and not walked.is_empty(), walked.size())
	t.check("level ground is walked straight, not across the stone", paths.is_level(from, from + Vector3(8.0, 0.0, 0.0)) and not paths.is_level(from, to), "")
	room.queue_free()
	await t.step(2)


func _test_round_a_hut() -> void:
	var room: DungeonRoom = _bare_room()
	player.get_parent().add_child(room)
	player.stats.reset()
	await t.place(room.to_global(Vector3(-6.0, 0.05, -4.0)))
	player.stats.undying = true
	var skeleton: Enemy = await _enemy(SKELETON, room.to_global(Vector3(-6.0, 0.05, 4.0)), room)
	skeleton.leash = 60.0
	room.wake()
	var swings: int = 0
	var reached: bool = false
	for i: int in 900:
		await t.step(1)
		if skeleton._hit_in >= 0.0 and not skeleton._can_see(player):
			swings += 1
		if skeleton.global_position.distance_to(player.global_position) < 2.0 and skeleton._can_see(player):
			reached = true
			break
	t.check("a skeleton comes round a wall and over a stone to its target, and never swings at a wall", reached and swings == 0, [reached, swings, room.to_local(skeleton.global_position)])
	player.stats.undying = false
	skeleton.queue_free()
	room.queue_free()
	player.stats.reset()
	await t.place(SPOT)


func _test_knows_players() -> void:
	var room: DungeonRoom = _bare_room()
	player.get_parent().add_child(room)
	player.stats.reset()
	await t.place(room.to_global(Vector3(-8.0, 0.05, -6.0)))
	var skeleton: Enemy = await _enemy(SKELETON, room.to_global(Vector3(-8.0, 0.05, 6.0)), room)
	skeleton.posted = true
	skeleton.sight = 0.5
	var blind: bool = skeleton._find_target() == null
	room.wake()
	var knows: bool = skeleton._find_target() == player
	t.check("in an awake room it knows where the player is without seeing them", blind and knows, [blind, knows])
	skeleton.queue_free()
	room.queue_free()
	player.stats.reset()
	await t.place(SPOT)


# --- The graveyard ---

func _test_pit() -> void:
	var room: DungeonRoom = (load(ROOMS % "mass_grave") as PackedScene).instantiate() as DungeonRoom
	var pit: Rect2 = room.pits[0] if not room.pits.is_empty() else Rect2()
	var pieces: Array[Rect2] = DungeonLayout.cut_out(Rect2(-24.0, -24.0, 48.0, 48.0), pit)
	var area: float = 0.0
	var covered: bool = false
	for piece: Rect2 in pieces:
		area += piece.get_area()
		covered = covered or piece.grow(-0.01).intersects(pit)
	t.check("the mass grave is a hole in the ground: the ground leaves it out", pit.size.x > 15.0 and not covered and absf(area - (48.0 * 48.0 - pit.get_area())) < 0.5, [pit, area])
	room.position = LONE
	player.get_parent().add_child(room)
	for piece: Rect2 in pieces:
		var ground: BlockoutBox = BlockoutBox.new()
		ground.size = Vector3(piece.size.x, 2.0, piece.size.y)
		ground.position = Vector3(piece.get_center().x, -2.0, piece.get_center().y)
		room.add_child(ground)
	await t.place(room.to_global(Vector3(0.0, 0.5, 0.0)))
	await t.step(60)
	var floor_at: float = room.to_local(player.global_position).y
	t.check("its floor lies 4.5 m below", absf(floor_at + 4.5) < 0.1, floor_at)
	var paths: RoomPaths = _survey(room, 500)
	var out: PackedVector3Array = paths.path(player.global_position, room.to_global(Vector3(0.0, 0.0, 18.0)), false)
	var last: Vector3 = room.to_local(out[-1]) if not out.is_empty() else Vector3.ZERO
	t.check("and its ramps lead out of it, for walkers too", out.size() > 10 and last.y > -0.2 and last.z > 12.0, [out.size(), last])
	room.queue_free()
	await t.place(SPOT)
	var bog: DungeonRoom = (load(ROOMS % "bog") as PackedScene).instantiate() as DungeonRoom
	var bulls: int = 0
	for spawn: EnemySpawn in bog.spawns():
		# An empty pool would roll from the whole graveyard's, bull included.
		if spawn.pool.is_empty() or spawn.pool.any(func(scene: PackedScene) -> bool: return scene == BULL):
			bulls += 1
	t.check("no bull rises in the sunken bog", bulls == 0 and bog.spawns().size() > 3, bulls)
	bog.free()


func _test_entrance() -> void:
	var map: Node = (load("res://scenes/maps/graveyard.tscn") as PackedScene).instantiate()
	var wall: Node = map.find_child("EntranceWall", true, false)
	var sides: Array[float] = []
	for node: Node in wall.get_children() if wall != null else ([] as Array[Node]):
		var shape: CollisionShape3D = node as CollisionShape3D
		if shape != null and (shape.shape as BoxShape3D).size.z > (shape.shape as BoxShape3D).size.x and (shape.shape as BoxShape3D).size.y > 20.0:
			sides.append(signf(shape.position.x))
	sides.sort()
	t.check("invisible walls close both sides of the portal home", sides == [-1.0, 1.0], sides)
	map.free()


func _test_map() -> void:
	var display: MapDisplay = player.get_parent().get_node("MapDisplay") as MapDisplay
	var camera: FollowCamera = player.get_parent().get_node("FollowCamera") as FollowCamera
	var menu: EscapeMenu = player.get_parent().get_node("EscapeMenu") as EscapeMenu
	var yaw: float = camera.yaw
	display.set_mode(MapDisplay.Mode.LARGE)
	camera.yaw = 70.0
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	t.check("the large map turns with the view", display.large_view().yaw == 70.0, display.large_view().yaw)
	camera.yaw = yaw
	t.check("and Escape is for the menu (round 32)", not menu._is_blocked(), "")
	display.set_mode(MapDisplay.Mode.SMALL)
	var gate: Node = (load("res://scenes/props/graveyard/iron_gate.tscn") as PackedScene).instantiate()
	var fence: GraveFence = GraveFence.new()
	fence.cells = [Rect2(-10.0, -10.0, 20.0, 20.0)]
	fence.doors = PackedVector2Array([Vector2(0.0, 10.0)])
	player.get_parent().add_child(fence)
	await t.step(2)
	var sides: PackedVector2Array = fence.map_sides()
	var open: bool = true
	for i: int in range(0, sides.size(), 2):
		var middle: Vector2 = (sides[i] + sides[i + 1]) * 0.5
		open = open and middle.distance_to(Vector2(0.0, 10.0)) > 1.0
	t.check("gates and fences are drawn on the map, with gaps at the doors", gate.is_in_group(MapView.GATE_GROUP) and fence.is_in_group(MapView.FENCE_GROUP) and sides.size() > 8 and open, sides.size())
	gate.free()
	fence.queue_free()


# --- Gone for good ---

func _test_gone() -> void:
	items.clear()
	await t.place(SPOT + Vector3(6.0, 0.0, 0.0))
	items.wear("short_sword")
	await t.step(5)
	var where: Vector3 = player.global_position
	var over: GameOverScreen = player.get_parent().get_node("GameOver") as GameOverScreen
	player.queue_perish()
	await t.step(30)
	var visual: BlobVisual = player.get_node("BlobVisual") as BlobVisual
	var hand: FloatingHand = player.get_node("HandRight") as FloatingHand
	t.check("gone for good it stays where it died, while the game over screen is up", player.is_gone and player.stats.is_dead() and player.global_position.distance_to(where) < 0.3 and over.visible, player.global_position)
	await t.step(100)
	t.check("its body melts into a puddle of its own slime, without hands", visual._puddle != null and not visual.body_mesh.visible and not hand._model.visible
		and ((visual._puddle.get_child(0) as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial).shader.resource_path.ends_with("slime.gdshader"), "")
	var skeleton: Enemy = await _enemy(SKELETON, where + Vector3(0.0, 0.0, -2.0))
	await t.step(30)
	t.check("enemies leave it alone", skeleton._find_target() == null, "")
	skeleton.queue_free()
	over.visible = false
	over.hud.visible = true
	player.queue_class(&"caster")
	await t.step(4)
	t.check("a character chosen then starts anew", not player.is_gone and not player.stats.is_dead() and player.character_class.id == &"caster" and player.down_left <= 0.0, player.stats.health)
	await t.step(10)
	t.check("with its body back", visual._puddle == null and visual.body_mesh.visible, "")
	ClassSelect.set_controls(player, null, true)
	player.queue_class(&"assassin")
	await t.place(SPOT)


# --- The character select ---

func _test_glide() -> void:
	var camera: FollowCamera = player.get_parent().get_node("FollowCamera") as FollowCamera
	await t.place(SPOT)
	camera.snap_to_target()
	var other: Camera3D = Camera3D.new()
	player.get_parent().add_child(other)
	other.global_position = player.global_position + Vector3(0.0, 2.0, -9.0)
	other.look_at(player.global_position + Vector3.UP)
	other.make_current()
	var arrivals: Array[int] = [0]
	var count: Callable = func() -> void: arrivals[0] += 1
	camera.arrived.connect(count)
	camera.glide_from(other, 0.5)
	var furthest: float = 0.0
	var nearest: float = INF
	var last: Vector3 = camera.global_position
	var starts_there: bool = last.distance_to(other.global_position) < 0.1
	for i: int in 45:
		await t.get_tree().process_frame
		furthest = maxf(furthest, camera.global_position.distance_to(last))
		nearest = minf(nearest, camera.global_position.distance_to(player.global_position))
		last = camera.global_position
	camera.arrived.disconnect(count)
	var settled: Vector3 = camera.global_position
	camera.snap_to_target()
	t.check("the camera glides from another's view round its target into its place, without a jump or cutting through it", starts_there and arrivals[0] == 1 and furthest < 2.5 and nearest > 2.0
		and settled.distance_to(camera.global_position) < 0.3, [starts_there, arrivals[0], furthest, nearest])
	other.queue_free()


func _test_character_select() -> void:
	items.clear()
	player.queue_class(&"tank")
	await t.step(3)
	SaveSlots.write(TestRunner.SAVE_FILE, 0, CharacterSave.dict_of(player))
	var save: CharacterSave = CharacterSave.from_dict(CharacterSave.dict_of(player))
	t.check("a saved character has its gear score", is_equal_approx(GearScore.of_save(save), GearScore.of_equipment(player.inventory.equipment)) and GearScore.of_save(save) > 0.0, GearScore.of_save(save))
	var runner: Node = t.map.get_parent()
	runner.remove_child(t.map)
	var estate: Node = (load(ESTATE) as PackedScene).instantiate()
	(estate.get_node("Shell/StartMenu") as StartMenu).loads_settings = false
	(estate.get_node("Shell/CharacterSlots") as CharacterSlots).save_path = TestRunner.SAVE_FILE
	runner.add_child(estate)
	await t.step(5)
	var shell: GameShell = estate.get_node("Shell") as GameShell
	var slots: CharacterSlots = shell.get_node("CharacterSlots") as CharacterSlots
	var camera: FollowCamera = shell.get_node("FollowCamera") as FollowCamera
	var guest: Player = shell.get_node("Player") as Player
	var source: LocalInputSource = guest.input_source as LocalInputSource
	(shell.get_node("StartMenu") as StartMenu).visible = false
	slots.open()
	await t.step(2)
	var cards: SlotCards = slots.get_node("Cards") as SlotCards
	t.check("small cards stand under the pedestals, without the HUD", cards.card_size().y < 70.0 and cards.card_rect(0).position.y > 280.0 and not (shell.get_node("Hud") as CanvasLayer).visible, cards.card_rect(0))
	slots.choose(0)
	await t.step(5)
	var waiting: bool = camera.is_current() and camera.is_gliding() and not source.input_enabled
	for i: int in 120:
		await t.get_tree().process_frame
	t.check("choosing one glides the camera to it, then the player gets the controls and the HUD", waiting and not camera.is_gliding() and source.input_enabled
		and (shell.get_node("Hud") as CanvasLayer).visible, [waiting, source.input_enabled])
	guest.interactor.interacted.emit(shell.pedestals[0])
	await t.step(2)
	var shown: bool = shell.pedestals[0].has_statue() and (shell.selection_view.cull_mask & VisualLayers.CHARACTER) == 0
	slots._close()
	await t.step(2)
	t.check("the character being played stands on its pedestal too while switching, and leaves it after", shown and not shell.pedestals[0].has_statue() and slots.active == 0, shown)
	estate.queue_free()
	await t.step(3)
	runner.add_child(t.map)
	await t.step(5)
	SaveSlots.write(TestRunner.SAVE_FILE, 0, null)
	player.queue_class(&"assassin")
	await t.step(3)

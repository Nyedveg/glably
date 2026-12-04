class_name Round30Tests
extends RefCounted
## Round 30. Stage A: no attacks while sliding down a wall, dearer wands, the Downhill Stone gone,
## lifesteal as stats under Vitals, "apply" and coloured keywords, lowest tiers, relics and legendary
## items, the skin's ground rim, weapon damage with damage bonuses. Stage B: the ghastly room's optional
## fight, loot in every room, sealed coffins. Stage C: the gear score. Stage D: the Shell Tortoise and the
## Flitter Bat. Stage E: the sea in the sky and the airships (in round28's estate tests). Stage F: the pit
## closed (now a hole, see round 31), the sharp title, the Skeleton Brute, rooms waking towards every exit and flame walls that let
## players in, the Necromancer's sky fireball, the flask's range. Stagger and the pit changed in round 31.

const ROOMS: String = "res://scenes/maps/graveyard/rooms/%s.tscn"
const ROOM_FILES: Array[String] = ["graveyard", "graveyard_long", "graveyard_xl", "graverobber", "haunted_church", "ghastly", "giant_graveyard",
	"urn_crypt", "mass_grave", "bog", "gallows_hill", "mausoleum_maze", "ritual"]
## Free ground far from everything, where one room at a time stands on ground of its own.
const LONE: Vector3 = Vector3(-400.0, 0.0, -400.0)
## A field of its own for fights.
const FIELD: Vector3 = Vector3(-700.0, 0.0, 700.0)
const SPOT: Vector3 = Vector3(-30.0, 0.05, 40.0)
const SKELETON: PackedScene = preload("res://scenes/enemies/skeleton.tscn")
const BRUTE: PackedScene = preload("res://scenes/enemies/skeleton_brute.tscn")
const NECROMANCER: PackedScene = preload("res://scenes/enemies/necromancer.tscn")
const COFFIN: PackedScene = preload("res://scenes/props/graveyard/sealed_coffin.tscn")

var t: TestRunner
var items: ItemTests
var player: Player


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player


func run() -> void:
	items.clear()
	await _test_wall_slide_attack()
	_test_wands_and_flask()
	_test_stone_gone()
	_test_lifesteal_rows()
	_test_wording_and_keywords()
	_test_lowest_tiers()
	_test_relics()
	_test_skin_rim()
	await _test_weapon_damage_bonus()
	_test_loot_everywhere()
	await _test_sealed_coffin()
	await _test_ghastly_choice()
	await _test_exit_triggers()
	await _test_flames_let_in()
	_test_title_sharp()
	_test_brute()
	await _test_sky_fireball()
	_test_gear_score()
	await _test_gear_score_worn()
	await _test_pets()
	items.clear()
	await t.place(TestRunner.OPEN_GROUND)


# --- Stage A ---

func _test_wall_slide_attack() -> void:
	items.clear()
	items.wear("short_sword")
	await t.place(Vector3(28.95, 4.5, -23.0), false)
	var slid: bool = await t.step_until(func() -> bool: return t.state() == MovementState.WALL_SLIDE, 20)
	t.input.attack = true
	await t.step(2)
	var none: bool = player.combat.current == null and t.state() == MovementState.WALL_SLIDE
	t.input.attack = false
	t.input.move = TestRunner.EAST
	await t.step(4)
	t.input.move = Vector2.ZERO
	t.input.attack = true
	var swung: bool = await t.step_until(func() -> bool: return player.combat.current != null, 10)
	t.input.release_all()
	t.check("sliding down a wall, a press starts no attack; off the wall it does", slid and none and swung, [slid, none, swung])
	items.clear()
	await t.place(SPOT)


func _test_wands_and_flask() -> void:
	var costs: Array[float] = []
	for element: String in ["arcane", "fire", "frost", "storm"]:
		costs.append((load("res://resources/attacks/wand_%s_shot.tres" % element) as AttackData).gloop_cost)
	var flask: ProjectileData = load("res://resources/projectiles/poison_flask.tres") as ProjectileData
	var reach: float = flask.speed * flask.speed / flask.gravity
	t.check("wands cost 5 gloop a shot; the poison flask flies about 20 m", costs == [5.0, 5.0, 5.0, 5.0] and reach > 19.0, [costs, reach])


func _test_stone_gone() -> void:
	var gone: bool = not ResourceLoader.exists("res://resources/items/downhill_stone.tres") and not ResourceLoader.exists("res://scenes/items/downhill_stone.tscn")
	var listed: bool = (load("res://resources/loot/dummy_loot.tres") as LootTable).entries.any(func(entry: LootEntry) -> bool: return entry.item.id == &"downhill_stone")
	t.check("the Downhill Stone is gone", gone and not listed, "")


func _test_lifesteal_rows() -> void:
	items.clear()
	items.wear("vampire_fang", InventoryCommand.ANY_SLOT, 3)
	var card: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("vampire_fang"), ItemQuality.all()[3]), player)
	var vitals: Array[String] = []
	for row: CharacterSheet.Row in CharacterSheet.rows(player):
		if row.group == 1:
			vitals.append(row.label)
	t.check("lifesteal is a stat: a row on the card, not a written effect, and under Vitals on the stats page", not &"physical_lifesteal" in StatBonuses.WRITTEN
		and not &"magic_lifesteal" in StatBonuses.WRITTEN and card.row("Physical lifesteal") != null and "Physical lifesteal" in vitals and "Magic lifesteal" in vitals, vitals)
	items.clear()


func _test_wording_and_keywords() -> void:
	var gives: Array[String] = []
	for file: String in DirAccess.get_files_at(ItemTests.ITEM_FOLDER):
		if not file.ends_with(".tres"):
			continue
		var data: ItemData = load(ItemTests.ITEM_FOLDER + file) as ItemData
		var texts: Array[String] = [data.description]
		if data.effect != null:
			texts.append(data.effect.description)
		if texts.any(func(text: String) -> bool: return "you give" in text.to_lower()):
			gives.append(String(data.id))
	t.check("no item says \"you give\": statuses are applied", gives.is_empty() and "apply" in StatBonuses.sentence(&"status_duration", 0.15), gives)
	var runs: Array[Dictionary] = Keywords.spans("Burning you apply becomes Hellfire, burnished.", Color.WHITE)
	var colored: Array[String] = []
	for span: Dictionary in runs:
		if span["color"] != Color.WHITE:
			colored.append(span["text"])
	t.check("keywords are coloured in descriptions, whole words only", colored == ["Burning", "Hellfire"] and runs[0]["color"] == Keywords.FIRE, colored)


func _test_lowest_tiers() -> void:
	var brimstone: ItemData = ItemTests.load_item("brimstone")
	var fang: ItemData = ItemTests.load_item("vampire_fang")
	var lowest: Dictionary[String, String] = {}
	for id: String in ["brimstone", "plague_bell", "bloodstone", "vampire_fang", "leech_locket", "undying_emblem"]:
		lowest[id] = ItemQuality.all()[ItemTests.load_item(id).bottom_rank()].label
	t.check("the status changers exist from A, lifesteal and the Undying Emblem from C", lowest == {"brimstone": "A", "plague_bell": "A", "bloodstone": "A",
		"vampire_fang": "C", "leech_locket": "C", "undying_emblem": "C"}, lowest)
	t.check("asked for lower, one is made at its lowest tier", ItemInstance.create(brimstone, ItemQuality.lowest()).quality.label == "A"
		and ItemInstance.create(fang, ItemQuality.all()[1]).quality.label == "C" and ItemInstance.create(fang, ItemQuality.all()[6]).quality.label == "S", "")
	var table: LootTable = load("res://resources/loot/dummy_loot.tres") as LootTable
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 30
	var too_low: Array[String] = []
	var seen: int = 0
	for i: int in 4000:
		var item: ItemInstance = table.roll_one(random, 3.0)
		if item == null:
			continue
		if item.data.lowest_tier != null:
			seen += 1
			if item.quality.rank < item.data.bottom_rank():
				too_low.append("%s %s" % [item.data.id, item.quality.label])
	t.check("loot never rolls one below its lowest tier, but they still drop", too_low.is_empty() and seen > 0, [too_low.slice(0, 4), seen])
	var gobshas: Merchant = (load("res://scenes/npcs/gobshas.tscn") as PackedScene).instantiate() as Merchant
	var combined: Array[String] = []
	for i: int in 400:
		var made: ItemData = gobshas._pick_gear(ItemQuality.all()[1])
		if made != null and made.lowest_tier != null:
			combined.append(String(made.id))
	t.check("nor does Gobshas combine one into a tier below it", combined.is_empty(), combined.slice(0, 4))
	gobshas.free()


func _test_relics() -> void:
	var crusher: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("bone_crusher")), player)
	var categories: Array[ItemData.Category] = []
	for id: String in ["bone_crusher", "budget_phylactery", "scroll_of_skulls", "kicking_crossbow", "baggy_skin"]:
		categories.append(ItemTests.load_item(id).category)
	var legend: ItemData = ItemTests.load_item("leaf_pin").duplicate() as ItemData
	legend.category = ItemData.Category.LEGENDARY
	var legendary: ItemCard = ItemCard.of(ItemInstance.create(legend), player)
	t.check("artifacts and the Necromancer's items are relics; a boss's legendary item says so first", categories.all(func(category: ItemData.Category) -> bool: return category == ItemData.Category.RELIC)
		and crusher.kind_text.ends_with(", relic") and legendary.kind_text == "Legendary accessory", [crusher.kind_text, legendary.kind_text])


func _test_skin_rim() -> void:
	var code: String = (load("res://shaders/artifact_skin.gdshader") as Shader).code
	t.check("patterned parts take the ground items' light rim too", "instance uniform float highlight" in code, "")


func _test_weapon_damage_bonus() -> void:
	items.clear()
	items.wear("short_sword")
	items.wear("pill_bug")
	await t.step(2)
	var sword: ItemInstance = player.combat.item_in(CombatController.Hand.RIGHT)
	var attack: AttackData = (sword.data as WeaponData).primary
	var factor: float = player.stats.lasting_factor(DamageType.Kind.PHYSICAL)
	var card: ItemCard = ItemCard.of(sword, player)
	var parts: Array[String] = []
	for part: ItemCard.Row in card.row("Damage").parts:
		parts.append(part.label)
	var sheet: CharacterSheet.Row = CharacterSheet.rows(player).filter(func(row: CharacterSheet.Row) -> bool: return row.key == &"weapon_right")[0]
	var shown: String = str(roundi(player.combat.total_damage(attack, sword) * factor))
	t.check("physical damage bonuses show in the weapon's damage, on its card and the stats page", factor > 1.01 and card.row("Damage").value == shown
		and sheet.value == shown and "Physical damage" in parts, [factor, card.row("Damage").value, sheet.value, shown])
	items.clear()


# --- Stage B ---

func _room(file: String) -> DungeonRoom:
	return (load(ROOMS % file) as PackedScene).instantiate() as DungeonRoom


## Stands [param room] at [constant LONE] on ground of its own, without a layout (so without enemies).
func _stand_alone(room: DungeonRoom) -> BlockoutBox:
	room.position = LONE
	var ground: BlockoutBox = BlockoutBox.new()
	ground.size = Vector3(90.0, 2.0, 90.0)
	ground.position = LONE + Vector3(0.0, -2.0, 0.0)
	player.get_parent().add_child(ground)
	player.get_parent().add_child(room)
	await t.step(2)
	return ground


func _loot_givers(room: Node) -> int:
	var count: int = 0
	for node: Node in room.find_children("*", "", true, false):
		if node is DugGrave or node is LootChest or (node is Breakable and node.find_children("*", "LootDropper", false, false).size() > 0):
			count += 1
	return count


func _test_loot_everywhere() -> void:
	var counts: Dictionary[String, int] = {}
	for file: String in ROOM_FILES:
		var room: DungeonRoom = _room(file)
		counts[file] = _loot_givers(room)
		room.free()
	t.check("every room has things to break or search for loot", counts.values().all(func(count: int) -> bool: return count >= 2), counts)


func _test_sealed_coffin() -> void:
	var coffin: DugGrave = COFFIN.instantiate() as DugGrave
	coffin.position = SPOT + Vector3(-3.0, 0.0, -3.0)
	player.get_parent().add_child(coffin)
	await t.step(2)
	var lid: Vector3 = coffin.lid.position
	coffin.search(player)
	await t.step(2)
	var found: int = player.get_tree().get_nodes_in_group(WorldItem.GROUP).filter(func(node: Node) -> bool: return (node as Node3D).global_position.distance_to(coffin.global_position) < 4.0).size()
	t.check("a sealed coffin is searched once with E: an item (or, in a run, a skeleton) and its lid slides aside", coffin.prompt == "Search" and coffin.is_searched
		and found == 1 and coffin.lid.position.distance_to(lid) > 0.3, found)
	for node: Node in player.get_tree().get_nodes_in_group(WorldItem.GROUP):
		if (node as Node3D).global_position.distance_to(coffin.global_position) < 4.0:
			node.queue_free()
	coffin.queue_free()
	await t.step(1)


func _south_door(room: DungeonRoom) -> DungeonRoom.Door:
	return room.doors().filter(func(door: DungeonRoom.Door) -> bool: return door.side() == DungeonRoom.Side.SOUTH)[0]


func _test_ghastly_choice() -> void:
	var room: DungeonRoom = _room("ghastly")
	var south: Array[DungeonRoom.Door] = [_south_door(room)]
	room.open(south, south)
	var ground: BlockoutBox = await _stand_alone(room)
	await t.place(room.to_global(Vector3(0.0, 0.05, 16.0)))
	await t.step(3)
	await t.place(room.to_global(Vector3(3.0, 0.05, -14.0)))
	await t.step(20)
	var slept: bool = not room.is_awake and not room.walls[0].is_lit
	var chest: LootChest = room.get_node("Hut/Chest") as LootChest
	chest.open()
	t.check("the ghastly room never wakes by itself, even past halfway; opening the hut's chest starts its fight", slept and room.trigger == chest
		and room.is_awake and room.walls[0].is_lit and not room.wakes_by_itself, [slept, room.is_awake])
	room.queue_free()
	ground.queue_free()
	player.statuses.clear()
	await t.place(SPOT)


func _test_exit_triggers() -> void:
	var room: DungeonRoom = _room("graveyard")
	var ground: BlockoutBox = await _stand_alone(room)
	await t.place(room.to_global(Vector3(0.0, 0.05, 17.0)))
	await t.step(3)
	await t.place(room.to_global(Vector3(3.0, 0.05, 12.0)))
	await t.step(3)
	var before: bool = room.is_awake
	await t.place(room.to_global(Vector3(16.0, 0.05, 4.0)))
	await t.step(3)
	t.check("a room wakes when a player nears a way out other than the one they came in by, before halfway", not before and room.is_awake, [before, room.is_awake])
	room.queue_free()
	ground.queue_free()
	await t.place(SPOT)


func _test_flames_let_in() -> void:
	var room: DungeonRoom = _room("graveyard")
	var south: Array[DungeonRoom.Door] = [_south_door(room)]
	room.open(south, south)
	# Someone standing far in, so the room stays awake.
	var guard: Enemy = SKELETON.instantiate() as Enemy
	guard.respawns = false
	guard.posted = true
	guard.position = Vector3(0.0, 0.05, -16.0)
	room.add_child(guard)
	var ground: BlockoutBox = await _stand_alone(room)
	await t.place(room.to_global(Vector3(0.0, 0.05, 24.0)))
	room.wake()
	await t.step(2)
	t.input.move = TestRunner.NORTH
	var walked_in: bool = await t.step_until(func() -> bool: return room.to_local(player.global_position).z < 17.0, 90)
	t.input.move = TestRunner.SOUTH
	await t.step(90)
	var held: bool = room.to_local(player.global_position).z < 20.0
	room._clear()
	var left: bool = await t.step_until(func() -> bool: return room.to_local(player.global_position).z > 21.0, 90)
	t.input.release_all()
	t.check("a burning flame wall lets a player outside walk in, holds those inside, and lets them out once cleared", room.walls[0].is_lit == false
		and walked_in and held and left, [walked_in, held, left])
	room.queue_free()
	ground.queue_free()
	await t.place(SPOT)


# --- Stage F ---

func _test_title_sharp() -> void:
	var transition: AreaTransition = AreaTransition.new()
	t.check("the area's name is drawn without filtering, so it stays sharp", transition._canvas.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "")
	transition.free()


func _test_brute() -> void:
	var brute: Enemy = BRUTE.instantiate() as Enemy
	var skeleton: Enemy = SKELETON.instantiate() as Enemy
	var weapon: Node = brute.get_node("Pivot/Model/Hips/Torso/ShoulderRight/ElbowRight/HandRight/Weapon")
	var state: SceneState = (load("res://scenes/maps/graveyard.tscn") as PackedScene).get_state()
	var pooled: bool = false
	for i: int in state.get_node_count():
		if state.get_node_name(i) == &"Dungeon":
			for p: int in state.get_node_property_count(i):
				if state.get_node_property_name(i, p) == &"pool":
					pooled = (state.get_node_property_value(i, p) as Array).any(func(scene: PackedScene) -> bool: return scene.resource_path.ends_with("skeleton_brute.tscn"))
	t.check("the Skeleton Brute: a larger skeleton with a hammer, weight 3 like the bull and the caster, in the graveyard", brute.weight == 3
		and (brute.get_node("Pivot") as Node3D).scale.x > 1.3 and weapon.scene_file_path.ends_with("maul.tscn") and Stats.find_in(brute).max_health > Stats.find_in(skeleton).max_health * 2.0
		and brute.damage > skeleton.damage and pooled, pooled)
	brute.free()
	skeleton.free()


func _field() -> BlockoutBox:
	var ground: BlockoutBox = BlockoutBox.new()
	ground.size = Vector3(60.0, 2.0, 60.0)
	ground.position = FIELD + Vector3(0.0, -2.0, 0.0)
	player.get_parent().add_child(ground)
	return ground


func _test_sky_fireball() -> void:
	var ground: BlockoutBox = _field()
	await t.place(FIELD + Vector3(0.0, 0.05, 0.0))
	player.stats.reset()
	var hits: Array[int] = [0]
	var count: Callable = func(_amount: float, _type: DamageType.Kind, _critical: bool) -> void: hits[0] += 1
	player.stats.damaged.connect(count)
	var fireball: SkyFireball = SkyFireball.call_down(player.get_parent(), player.global_position, null)
	await t.step(3)
	var marked: bool = is_instance_valid(fireball) and fireball.ball_height() > 5.0 and hits[0] == 0
	var landed: bool = await t.step_until(func() -> bool: return hits[0] > 0, 70)
	await t.step(2)
	var thrown: bool = player.velocity.y > 1.0
	player.stats.damaged.disconnect(count)
	t.check("a fireball called from the sky is marked first, lands a second later, hurts and throws", marked and landed and thrown, [marked, landed, thrown])
	var necromancer: Necromancer = NECROMANCER.instantiate() as Necromancer
	t.check("the Necromancer calls it down, and nothing staggers him", necromancer._cooldowns.has(Necromancer.Action.FIREBALL) and necromancer.fireball_damage >= 40.0
		and is_equal_approx(necromancer.poise, 0.0), "")
	necromancer.free()
	ground.queue_free()
	player.stats.reset()
	await t.place(SPOT)


# --- Stage C ---

func _test_gear_score() -> void:
	var off: Array[String] = []
	var weapons: Array[float] = []
	for file: String in DirAccess.get_files_at(ItemTests.ITEM_FOLDER):
		if not file.ends_with(".tres"):
			continue
		var data: ItemData = load(ItemTests.ITEM_FOLDER + file) as ItemData
		if data is ConsumableData or data.category != ItemData.Category.REGULAR or data.boss_tier != null:
			continue
		var weapon: WeaponData = data as WeaponData
		if weapon != null and weapon.style != WeaponData.Style.SHIELD:
			weapons.append(GearScore.of_item(ItemInstance.create(data)))
			continue
		for quality: ItemQuality in ItemQuality.all():
			if not data.exists_at(quality):
				continue
			var score: float = GearScore.of_item(ItemInstance.create(data, quality))
			# Pets count double (round 32).
			var expected: float = quality.value * (200.0 if data.kind == ItemData.Kind.PET else 100.0)
			# Below C a percentage primary has no flat line to keep what it loses (as in the value test).
			if score < expected * (0.8 if quality.rank in [1, 2] else 0.95) - 1.0 or score > expected * 1.05 + 1.0:
				off.append("%s %s %d" % [data.id, quality.label, roundi(score)])
	var mean: float = 0.0
	for score: float in weapons:
		mean += score / weapons.size()
	t.check("a regular item scores 100 times its tier's value", off.is_empty(), off.slice(0, 6))
	t.check("the mean weapon at F scores about 100", absf(mean - 100.0) < 8.0, mean)
	var crusher: float = GearScore.of_item(ItemInstance.create(ItemTests.load_item("bone_crusher")))
	var maul: float = GearScore.of_item(ItemInstance.create(ItemTests.load_item("maul"), ItemQuality.all()[3]))
	t.check("a relic scores above a regular item of its tier", crusher > maul, [crusher, maul])
	t.check("scores read as tiers: F at 100, A at its value", GearScore.tier_of(100.0).label == "F" and GearScore.tier_of(ItemQuality.all()[5].value * 100.0).label == "A"
		and GearScore.tier_of(0.0).label == "F", "")
	var card: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("mushroom_cap"), ItemQuality.all()[3]), player)
	var jelly: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("red_jelly")), player)
	t.check("item cards show the score last; consumables have none", card.gear_score > 150.0 and is_zero_approx(jelly.gear_score), card.gear_score)


func _test_gear_score_worn() -> void:
	items.clear()
	var worn: Array[ItemInstance] = []
	for id: String in ["leaf_pin", "brass_bell", "eel_scale", "mushroom_cap", "bark_vest", "dagger", "pill_bug"]:
		worn.append(items.wear(id))
	await t.step(1)
	var total: float = 0.0
	for item: ItemInstance in worn:
		total += GearScore.of_item(item)
	var score: float = GearScore.of_equipment(player.inventory.equipment)
	t.check("a character's score is the mean of its ten gear slots, empty ones as 0", is_equal_approx(score, total / 10.0) and GearScore.tier_of(score).label in ["F", "E"], [score, total])
	items.clear()


# --- Stage D ---

func _test_pets() -> void:
	var ground: BlockoutBox = _field()
	await t.place(FIELD + Vector3(0.0, 0.05, 0.0))
	var dummy: Node3D = CombatTests.DUMMY_SCENE.instantiate() as Node3D
	dummy.position = FIELD + Vector3(0.5, 0.0, -0.8)
	player.get_parent().add_child(dummy)
	var given: Dictionary[String, bool] = {}
	for pair: Array in [["shell_tortoise", &"shelled"], ["flitter_bat", &"blurred"]]:
		items.clear()
		player.statuses.clear()
		items.wear(pair[0])
		await t.step(20)
		var pet: PetEffect = null
		for effect: ItemEffect in player.effects.all():
			if effect is PetEffect:
				pet = effect as PetEffect
		pet.special_per_point = 1000.0
		player.attributes.total.set_value(AttributeValues.Kind.VISCOSITY, 50.0)
		player.stats.enter_combat()
		var struck: bool = pet._strike(0)
		given[pair[0]] = struck and pet.last_was_special and player.statuses.has(pair[1])
		var card: ItemCard = ItemCard.of(pet.item, player)
		given[pair[0] + " card"] = card.sections.size() == 2 and card.sections[1].rows[0].label.begins_with("You get")
	t.check("the Shell Tortoise's special shells you up, the Flitter Bat's blurs you, as their cards say", given.values().all(func(ok: bool) -> bool: return ok), given)
	items.clear()
	player.statuses.clear()
	player.refresh_stats()
	dummy.queue_free()
	ground.queue_free()
	await t.place(SPOT)

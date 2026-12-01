class_name Round16Tests
extends RefCounted
## The inventory view, soft caps, the redesigned items and their new stats, aiming thrown attacks,
## bars and statuses above enemies and players, and sparks of good gear.

const SPOT: Vector3 = Vector3(-30.0, 0.05, 46.0)
const FLASK: AttackData = preload("res://resources/attacks/flask_throw.tres")
const POISONED: StatusData = preload("res://resources/statuses/poisoned.tres")
const RALLIED: StatusData = preload("res://resources/statuses/rallied.tres")
const GIANT: StatusData = preload("res://resources/statuses/giant.tres")
const NEW_ITEMS: Array[String] = ["tin_barrel", "moss_shawl", "spiked_mitts", "oven_mitts", "rubber_band"]

var t: TestRunner
var items: ItemTests
var player: Player


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player


func run() -> void:
	await _test_camera_size()
	_test_soft_caps()
	_test_item_rules()
	await _test_damage_types()
	await _test_primed_zoom()
	await _test_throw_arc()
	await _test_enemy_bars()
	await _test_nameplate_pips()
	await _test_sparks()
	player.queue_class(&"assassin")
	await t.step(2)


# --- Inventory ---

func _test_camera_size() -> void:
	player.queue_class(&"tank")
	await t.place(SPOT)
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	var screen: InventoryScreen = player.get_parent().get_node("InventoryScreen") as InventoryScreen
	var lens: Camera3D = (screen.get_node("Panel") as InventoryPanel).view.camera()
	screen.set_open(true)
	await t.step(60)
	var before: float = lens.global_position.distance_to(player.global_position)
	var small: float = player.stats.total_size()
	player.statuses.apply(GIANT, player)
	await t.step(2)
	var grown: float = player.stats.total_size()
	var soon: float = lens.global_position.distance_to(player.global_position)
	await t.step(90)
	var later: float = lens.global_position.distance_to(player.global_position)
	t.check("more Might does not make the character's view jump", grown > small + 0.05 and soon < before + (later - before) * 0.5, [before, soon, later])
	t.check("but follows it", later > before * (1.0 + (grown - small) / small * 0.8), [before, later, small, grown])
	screen.set_open(false)
	player.statuses.clear()
	t.use_config(TestRunner.neutral_config())
	await t.step(60)


# --- Soft caps ---

func _test_soft_caps() -> void:
	var config: AttributeConfig = load("res://resources/attribute_config.tres") as AttributeConfig
	var points: AttributeValues = AttributeValues.new()
	points.dexterity = 200.0
	points.elasticity = 200.0
	var gives: StatBonuses = config.bonuses_for(points)
	t.check("200 Dexterity give 50% dodge", is_equal_approx(Stats.soft(gives.dodge_chance, config.dodge_half), 0.5), Stats.soft(gives.dodge_chance, config.dodge_half))
	t.check("200 Elasticity give 50% magic resistance", is_equal_approx(Stats.soft(gives.magic_resistance, config.magic_resistance_half), 0.5), gives.magic_resistance)
	t.check("more always gives more, never all", Stats.soft(4.0, 1.0) > Stats.soft(2.0, 1.0) and Stats.soft(1000.0, 1.0) < 1.0 and Stats.soft(0.0, 1.0) == 0.0, "")
	t.check("without a curve a share is as it is, at most all", Stats.soft(0.3, 0.0) == 0.3 and Stats.soft(2.0, 0.0) == 1.0, "")
	var sizes: Array[float] = []
	for might: float in [50.0, 200.0, 10000.0]:
		sizes.append(config.base_size + config.size_of(might))
	t.check("Might grows the size ever slower: 1.35 at 50, 2 at 200, never 3", absf(sizes[0] - 1.35) < 0.01 and absf(sizes[1] - 2.0) < 0.01 and sizes[2] < 3.02, sizes)


# --- Items ---

## The user's slot rules for regular items, and the new ones.
func _test_item_rules() -> void:
	var wrong: Array[String] = []
	# Gloves give a chance of a status first, with added damage of its kind from C.
	var hand_stats: Array[StringName] = [&"unarmed_damage", &"attack_speed", &"physical_damage", &"magic_damage", &"bleed_chance", &"burn_chance", &"poison_chance"]
	for file: String in DirAccess.get_files_at(ItemTests.ITEM_FOLDER):
		var data: ItemData = load(ItemTests.ITEM_FOLDER + file) as ItemData
		if data == null or data.category != ItemData.Category.REGULAR or data.bonuses == null:
			continue
		if data.kind in [ItemData.Kind.HAT, ItemData.Kind.ARMOR] and data.bonuses.max_armor <= 0.0:
			wrong.append("%s: no armor in its primary" % data.id)
		if data.kind == ItemData.Kind.HANDS and not hand_stats.any(func(field: StringName) -> bool: return data.bonuses.value_of(field) > 0.0):
			wrong.append("%s: hands give damage or speed first" % data.id)
	t.check("hats and body armor give armor first, hands damage or speed", wrong.is_empty(), wrong)
	var bucket: ItemData = ItemTests.load_item("dented_bucket")
	var barrel: ItemData = ItemTests.load_item("tin_barrel")
	var shawl: ItemData = ItemTests.load_item("moss_shawl")
	t.check("pure armor keeps armor in its lines, light armor trades it", barrel.secondary.max_armor > 0.0 and is_equal_approx(barrel.bonuses.max_armor, 20.0) and shawl.bonuses.max_armor < 10.0 and bucket.bonuses.max_armor > ItemTests.load_item("mushroom_cap").bonuses.max_armor, "")
	var loot: LootTable = load("res://resources/loot/dummy_loot.tres") as LootTable
	var dropped: Array[StringName] = []
	for entry: LootEntry in loot.entries:
		dropped.append(entry.item.id)
	var missing: Array[String] = []
	for id: String in NEW_ITEMS:
		if StringName(id) not in dropped or ItemTests.load_item(id).model == null:
			missing.append(id)
	t.check("the new items have models and drop from dummies", missing.is_empty(), missing)


func _test_damage_types() -> void:
	player.queue_class(&"assassin")
	await t.place(SPOT)
	items.clear()
	items.wear("spiked_mitts")
	await t.step(2)
	var physical: float = Hit.make(10.0, DamageType.Kind.PHYSICAL, SPOT, player).amount
	var fire: float = Hit.make(10.0, DamageType.Kind.FIRE, SPOT, player).amount
	t.check("physical damage grows physical hits only", is_equal_approx(physical, 10.0 * (1.0 + 0.1333)) and is_equal_approx(fire, 10.0), [physical, fire])
	items.wear("oven_mitts")
	await t.step(2)
	var magic: float = Hit.make(10.0, DamageType.Kind.FROST, SPOT, player).amount
	var poison: float = Hit.make(10.0, DamageType.Kind.POISON, SPOT, player).amount
	t.check("magic damage grows fire, frost, lightning and arcane, not poison", is_equal_approx(magic, 10.0 * (1.0 + 0.1333)) and is_equal_approx(poison, 10.0), [magic, poison])
	var labels: Array[String] = []
	for row: CharacterSheet.Row in CharacterSheet.rows(player):
		labels.append(row.label)
	t.check("both are on the stats page", "Physical damage" in labels and "Magic damage" in labels, labels)
	items.clear()


# --- Throwing ---

func _test_primed_zoom() -> void:
	player.queue_class(&"tank")
	await t.place(SPOT)
	await t.step(2)
	player.combat.prime(FLASK)
	t.input.attack_alt = true
	await t.step(4)
	t.check("a primed throw takes the right button to aim, even with a shield", player.combat.is_zooming and not player.block.is_blocking, [player.combat.is_zooming, player.block.is_blocking])
	t.input.attack_alt = false
	player.combat.clear_primed()
	await t.step(2)
	t.input.attack_alt = true
	await t.step(4)
	t.check("without one the shield blocks again", player.block.is_blocking and not player.combat.is_zooming, "")
	t.input.attack_alt = false
	await t.step(30)


func _test_throw_arc() -> void:
	player.queue_class(&"assassin")
	await t.place(SPOT)
	var arc: ThrowArc = player.get_node("ThrowArc") as ThrowArc
	t.input.look = Vector3(0.0, 0.35, -1.0).normalized()
	player.combat.prime(FLASK)
	await t.step(2)
	t.check("no arc before aiming", not arc.visible, "")
	t.input.attack_alt = true
	await t.step(4)
	t.check("aiming a throw shows its arc and where it lands", arc.visible and arc.lands, [arc.visible, arc.lands])
	var landing: Vector3 = arc.landing
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	t.input.attack_alt = false
	var zone: GroundZone = null
	for i: int in 90:
		await t.step(1)
		for node: Node in player.get_parent().get_children():
			if node is GroundZone:
				zone = node as GroundZone
		if zone != null:
			break
	var off: float = Vector2(zone.global_position.x - landing.x, zone.global_position.z - landing.z).length() if zone != null else INF
	t.check("the flask lands where the arc said", off < 0.6, [off, landing, zone.global_position if zone != null else Vector3.INF])
	await t.step(2)
	t.check("and the arc is gone with the throw", not arc.visible, "")
	if zone != null:
		await t.step(20)
		var shown: float = zone._puddle.modulate.a
		zone.time_left = 0.5
		await t.step(2)
		t.check("the puddle shows, and fades before it dries up", shown > 0.9 and zone._puddle.modulate.a < 0.6, [shown, zone._puddle.modulate.a])
	t.input.look = InputFrame.DEFAULT_LOOK
	await t.step(30)


# --- Above enemies and players ---

func _test_enemy_bars() -> void:
	var prompts: WorldPrompts = player.get_parent().get_node("WorldPrompts") as WorldPrompts
	await t.step(2)
	var dummy: Node3D = null
	for node: Node in t.get_tree().get_nodes_in_group(MapView.TARGET_GROUP):
		if node is TrainingDummy:
			dummy = node as Node3D
	var panel: WorldPanel = prompts.enemy_bar_of(dummy)
	var stats: Stats = Stats.find_in(dummy)
	stats.reset()
	await t.step(2)
	t.check("every enemy has a bar, hidden while unhurt", panel != null and not panel.active, panel)
	stats.take_damage(10.0)
	await t.step(2)
	t.check("shown once it is hurt", panel.active, "")
	var bar: EnemyBar = panel.content as EnemyBar
	var plain: float = bar.content_size().y
	(dummy.get_node("Statuses") as Statuses).apply(POISONED, player)
	await t.step(2)
	t.check("its statuses stand above it, with their time", bar.running().size() == 1 and bar.content_size().y > plain and bar.running()[0].time_left < POISONED.duration, bar.running().size())
	t.check("each with its own picture", StatusPips.icon_of(POISONED) == &"poison", StatusPips.icon_of(POISONED))
	(dummy.get_node("Statuses") as Statuses).clear()
	stats.reset()
	await t.step(2)
	t.check("unhurt and without statuses it hides again", not panel.active, "")


func _test_nameplate_pips() -> void:
	var prompts: WorldPrompts = player.get_parent().get_node("WorldPrompts") as WorldPrompts
	var other: Player = t.map.get_node("TestPlayer") as Player
	var plate: Nameplate = prompts.nameplate_of(other).content as Nameplate
	var plain: float = plate.content_size().y
	other.statuses.apply(RALLIED, other)
	await t.step(2)
	t.check("other players show their statuses above their name", plate.content_size().y >= plain + StatusPips.height(), [plain, plate.content_size().y])
	other.statuses.clear()
	await t.step(2)


# --- Sparks ---

func _test_sparks() -> void:
	player.queue_class(&"assassin")
	await t.place(SPOT)
	var looks: EquipmentVisual = player.get_node("EquipmentVisual") as EquipmentVisual
	items.wear("mushroom_cap", Equipment.Slot.HAT, 5)
	items.wear("leaf_pin", Equipment.Slot.ACCESSORY_1, 4)
	await t.step(2)
	t.check("tier A and better sparks now and then, worse does not", looks._spark_left.has(Equipment.Slot.HAT) and not looks._spark_left.has(Equipment.Slot.ACCESSORY_1), looks._spark_left.keys())
	var spark: CPUParticles3D = looks.spark(Equipment.Slot.HAT)
	var tint: Color = ((spark.mesh as SphereMesh).material as ShaderMaterial).get_shader_parameter(&"dust_color")
	t.check("in the colour of its tier, where it sits", tint == ItemQuality.all()[5].color and spark.global_position.distance_to(player.global_position) < 3.0, tint)
	looks._spark_left[Equipment.Slot.HAT] = 0.0
	var before: int = _sparks_of(looks)
	await t.step(1)
	t.check("when its time comes it sparks by itself", _sparks_of(looks) > before, _sparks_of(looks))
	items.clear()


func _sparks_of(looks: EquipmentVisual) -> int:
	var count: int = 0
	for child: Node in looks.get_children():
		count += 1 if child is CPUParticles3D else 0
	return count

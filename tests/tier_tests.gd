class_name TierTests
extends RefCounted
## Tiers, how they are shown, things on the ground and on the map, and the comparison.

const ARENA: Vector3 = Vector3(-18.0, 0.05, 38.0)

var t: TestRunner
var items: ItemTests
var inventory: Inventory
var tiers: Array[ItemQuality]


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	inventory = t.player.inventory
	tiers = ItemQuality.all()


func run() -> void:
	t.use_config(TestRunner.neutral_config())
	t.player.queue_class(&"assassin")
	await t.place(ARENA)
	items.clear()
	_test_ladder()
	_test_drop_weights()
	_test_scaled_bonuses()
	_test_gear_numbers()
	await _test_weapon_numbers()
	await _test_scroll_tier()
	_test_tooltips()
	_test_marks()
	_test_frames()
	await _test_ground()
	await _test_map_markers()
	_test_comparison()
	await _test_debug_drop()
	items.clear()
	t.player.queue_class(&"assassin")
	await t.place(ARENA)
	items.clear()


# --- The ladder ---

func _test_ladder() -> void:
	t.check("14 tiers", tiers.size() == 14, tiers.size())
	var labels: Array[String] = []
	for i: int in tiers.size():
		var tier: ItemQuality = tiers[i]
		labels.append(tier.label)
		t.check("%s has its rank" % tier.label, tier.rank == i, tier.rank)
		t.check("%s: worth 17%% more than the one below, in lines that add up" % tier.label, absf(tier.value - pow(8.0, i / 13.0)) < 0.005 and absf(tier.multiplier + tier.secondary + tier.tertiary - tier.value) < 0.005, tier.value)
		t.check("%s: a second line from C, a third from S" % tier.label, (tier.secondary > 0.0) == (i >= 3) and (tier.tertiary > 0.0) == (i >= 6), [tier.secondary, tier.tertiary])
		t.check("%s: percentages grow at most twice" % tier.label, tier.share_multiplier <= 2.0 and tier.share_multiplier >= 1.0, tier.share_multiplier)
		if i > 0:
			t.check("%s is better than the one below" % tier.label, tier.multiplier > tiers[i - 1].multiplier and tier.share_multiplier > tiers[i - 1].share_multiplier, tier.multiplier)
	t.check("from F to Void+", labels == ["F", "E", "D", "C", "B", "A", "S", "SS", "Triangle", "Triangle+", "Square", "Square+", "Void", "Void+"], labels)
	t.check("Void+ is worth 8 times F, Void 6.8", tiers[0].value == 1.0 and tiers[13].value == 8.0 and absf(tiers[12].value - 6.815) < 0.01 and tiers[13].multiplier == 4.0 and tiers[13].share_multiplier == 2.0, "")
	var pairs: Array[Color] = []
	for i: int in range(0, 14, 2):
		t.check("%s and %s share a colour" % [tiers[i].label, tiers[i + 1].label], tiers[i].color == tiers[i + 1].color, "")
		pairs.append(tiers[i].color)
	var closest: float = 10.0
	for i: int in pairs.size():
		for j: int in i:
			closest = minf(closest, Vector3(pairs[i].r, pairs[i].g, pairs[i].b).distance_to(Vector3(pairs[j].r, pairs[j].g, pairs[j].b)))
	t.check("no two pairs look alike", closest > 0.3, closest)
	var symbols: Array[int] = []
	for tier: ItemQuality in tiers:
		symbols.append(tier.symbol * 2 + (1 if tier.has_plus else 0))
	t.check("letters, triangles, squares, Void", symbols == [0, 0, 0, 0, 0, 0, 0, 0, 2, 3, 4, 5, 6, 7], symbols)
	t.check("items have the lowest tier by default", ItemInstance.create(ItemTests.load_item("dagger")).quality == ItemQuality.lowest() and ItemQuality.lowest() == tiers[0], "")


func _test_drop_weights() -> void:
	for i: int in range(1, 14):
		if tiers[i].weight >= tiers[i - 1].weight or tiers[i].luck_factor <= tiers[i - 1].luck_factor:
			t.check("%s is rarer than the one below and gains more from luck" % tiers[i].label, false, tiers[i].weight)
	t.check("luck never makes F likelier", tiers[0].weight_with(5.0) == tiers[0].weight, "")
	t.check("luck helps the best most", tiers[13].weight_with(1.0) / tiers[13].weight > tiers[7].weight_with(1.0) / tiers[7].weight, "")
	var sum: float = 0.0
	for tier: ItemQuality in tiers:
		sum += tier.weight
	t.check("Void+ is super rare", tiers[13].weight / sum < 0.0001 and tiers[13].weight > 0.0, tiers[13].weight / sum)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 9
	var seen: Dictionary[int, bool] = {}
	for i: int in 60000:
		seen[LootTable.roll_quality(random, 4.0).rank] = true
	t.check("every tier can drop", seen.size() == 14, seen.size())


# --- What tiers do ---

func _test_scaled_bonuses() -> void:
	var one: StatBonuses = StatBonuses.new()
	for field: StringName in StatBonuses.LABELS:
		one.set(field, 0.1)
	one.attributes = AttributeValues.new()
	one.attributes.luck = 2.0
	var scaled: StatBonuses = one.scaled(3.0, 2.0)
	for field: StringName in StatBonuses.LABELS:
		var wanted: float = 0.2 if field in StatBonuses.PERCENT else 0.3
		if not is_equal_approx(scaled.value_of(field), wanted):
			t.check("%s is scaled" % field, false, scaled.value_of(field))
	t.check("flat values and percentages are scaled apart", scaled.max_health > scaled.move_speed and is_equal_approx(scaled.attributes.luck, 6.0), scaled.attributes.luck)
	one.wall_jump_discount = 1.0
	t.check("free cannot become freer", one.scaled(4.0, 2.0).wall_jump_discount == 1.0, one.scaled(4.0, 2.0).wall_jump_discount)
	var change: StatBonuses = scaled.minus(one)
	t.check("differences", is_equal_approx(change.max_health, 0.2) and is_equal_approx(change.attributes.luck, 4.0) and is_equal_approx(change.move_speed, 0.1), [change.max_health, change.move_speed])
	t.check("of things without attributes too", StatBonuses.new().minus(one).attributes.luck == -2.0 and one.minus(StatBonuses.new()).attributes.luck == 2.0, "")


func _test_gear_numbers() -> void:
	items.clear()
	var points: Dictionary[StringName, String] = {
		&"mushroom_cap": "elasticity", &"bark_vest": "hardness", &"leaf_pin": "dexterity", &"brass_bell": "viscosity", &"glow_bead": "luck", &"stone_fists": "might",
	}
	for id: StringName in points:
		var low: StatBonuses = ItemInstance.create(ItemTests.load_item(id)).bonuses()
		var middle: StatBonuses = ItemInstance.create(ItemTests.load_item(id), tiers[3]).bonuses()
		var high: StatBonuses = ItemInstance.create(ItemTests.load_item(id), tiers[13]).bonuses()
		# A primary may give more than one thing, like armor and health.
		var first: int = ItemTests.load_item(id).bonuses.describe().size()
		t.check("%s gives its primary at F, %s from C" % [id, points[id]], low.describe().size() == first and middle.describe().size() == first + 1 and middle.attribute(AttributeValues.NAMES.find_key(String(points[id]).capitalize())) > 0.0 and high.describe().size() == first + 2, [low.describe(), middle.describe(), high.describe()])
	items.wear("mushroom_cap", InventoryCommand.ANY_SLOT, 13)
	items.wear("bark_vest", InventoryCommand.ANY_SLOT, 13)
	t.check("the primary times 4", is_equal_approx(t.player.stats.total_max_health(), 100.0 + (10.0 + 10.0) * 4.0), t.player.stats.total_max_health())
	items.wear("eel_scale", InventoryCommand.ANY_SLOT, 13)
	t.check("armor too", is_equal_approx(t.player.stats.total_max_armor(), (7.5 + 15.0) * 4.0), t.player.stats.total_max_armor())
	t.check("percentages at most times 2", is_equal_approx(t.player.inventory.total_bonuses().dodge_chance, ItemTests.load_item("eel_scale").bonuses.dodge_chance * 2.0), t.player.inventory.total_bonuses().dodge_chance)
	t.check("secondary attributes times 2.2", is_equal_approx(t.player.attributes.gear.elasticity, 5.0 * 2.2) and is_equal_approx(t.player.attributes.gear.hardness, 8.0 * 2.2), [t.player.attributes.gear.elasticity, t.player.attributes.gear.hardness])
	items.clear()


func _test_weapon_numbers() -> void:
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	t.player.progression.queue_level(20)
	await t.step(2)
	var dagger: ItemInstance = items.wear("dagger", InventoryCommand.ANY_SLOT, 13)
	var combat: CombatController = t.player.combat
	var dagger_data: WeaponData = dagger.data as WeaponData
	var attack: AttackData = dagger_data.primary
	var base: float = attack.total_damage() * 4.0
	t.check("base damage times 4", is_equal_approx(combat.base_damage(attack, dagger), base), combat.base_damage(attack, dagger))
	# The dagger's own Dexterity counts too.
	var scaling: float = 4.0 * ((46.0 + 6.0 * 2.2) * dagger_data.scaling.dexterity + 38.0 * dagger_data.scaling.luck)
	t.check("scaling times 4 as well", is_equal_approx(combat.scaling_damage(attack, dagger), scaling), combat.scaling_damage(attack, dagger))
	var card: ItemCard = ItemCard.of(dagger, t.player)
	var per_dexterity: String = AttributeValues.number(dagger_data.scaling.dexterity * 4.0, 2)
	var dexterity: String = "Dexterity ×%s (+%d)" % [per_dexterity, roundi(4.0 * (46.0 + 6.0 * 2.2) * dagger_data.scaling.dexterity)]
	t.check("the card says the same", card.row("Damage").value == str(roundi(base + scaling)) and dexterity in Round22InventoryTests.parts_of(card), [card.row("Damage").value, Round22InventoryTests.parts_of(card)])
	var dummy: Node3D = CombatTests.DUMMY_SCENE.instantiate() as Node3D
	dummy.position = ARENA + Vector3(0.0, 0.0, -1.2)
	t.player.get_parent().add_child(dummy)
	t.player.stats.critical_chance = -1.0
	await t.step(2)
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(30)
	t.player.stats.critical_chance = 0.0
	t.check("and so do hits", absf(100.0 - Stats.find_in(dummy).health - minf(base + scaling, 100.0)) < 0.05, 100.0 - Stats.find_in(dummy).health)
	dummy.queue_free()
	items.clear()
	t.use_config(TestRunner.neutral_config())
	await t.step(2)


func _test_scroll_tier() -> void:
	t.player.queue_class(&"caster")
	await t.place(ARENA)
	items.clear()
	items.wear("staff", InventoryCommand.ANY_SLOT, 13)
	var scroll: ItemInstance = items.wear("scroll_of_fireball", InventoryCommand.ANY_SLOT, 4)
	var combat: CombatController = t.player.combat
	t.player.casting.spells[0].cast(t.player, scroll)
	t.check("a spell remembers its scroll", combat.primed_source == scroll, combat.primed_source)
	t.input.look = Vector3.UP
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	t.check("its tier counts, not that of the staff", combat.current_weapon == scroll and is_equal_approx(combat.base_damage(combat.current, combat.current_weapon), 35.0 * tiers[4].multiplier), combat.base_damage(combat.current, combat.current_weapon))
	t.check("the spell scales with its own mix and the scroll's tier", is_equal_approx(combat.scaling_damage(combat.current, scroll), combat.current.scaling.dot(t.player.attributes.total) * scroll.quality.multiplier), combat.scaling_damage(combat.current, scroll))
	t.player.attributes.total.viscosity = 10.0
	t.check("and the mix of the spell", ItemCard.of(scroll, t.player).moves[0].value == str(roundi((35.0 + 0.9 * 10.0) * tiers[4].multiplier)), ItemCard.of(scroll, t.player).moves[0].value)
	t.player.refresh_stats()
	t.check("nothing is left behind", combat.primed == null and combat.primed_source == null, "")
	await t.step(60)
	t.player.queue_class(&"assassin")
	await t.place(ARENA)
	items.clear()


func _test_tooltips() -> void:
	var shield: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("shield"), tiers[13]), t.player)
	t.check("shields bash harder", shield.row("Bash").value == "30", shield.row("Bash").value)


# --- How tiers look ---

func _test_marks() -> void:
	var too_wide: Array[String] = []
	for tier: ItemQuality in tiers:
		var width: float = TierMark.width_of(tier, ItemTile.MARK_SIZE)
		if width < 3.0 or width > InventoryPanel.CELL - 5.0:
			too_wide.append("%s %.1f" % [tier.label, width])
	t.check("every mark fits into one cell", too_wide.is_empty(), too_wide)
	t.check("a plus is wider", TierMark.width_of(tiers[9], 8.0) > TierMark.width_of(tiers[8], 8.0) + 2.0, "")
	var square: PackedVector2Array = TierMark.square(Vector2.ZERO, 10.0)
	var triangle: PackedVector2Array = TierMark.triangle(Vector2.ZERO, 10.0)
	t.check("triangle and square are closed", square.size() == 5 and square[0] == square[4] and triangle.size() == 4 and triangle[0] == triangle[3], "")
	var frames: Array[Array] = []
	var is_open: bool = true
	for i: int in 3:
		var pixels: Array[Vector2i] = TierMark.void_pixels(i * TierMark.VOID_PERIOD)
		frames.append(pixels)
		var rim: int = 0
		var core: int = 0
		for pixel: Vector2i in pixels:
			var is_rim: bool = pixel.x in [0, 6] or pixel.y in [0, 6]
			rim += 1 if is_rim else 0
			core += 0 if is_rim else 1
			is_open = is_open and Rect2i(0, 0, 7, 7).has_point(pixel)
		# A closed square would have 24.
		is_open = is_open and rim < 22 and rim > 14 and core == 1
	t.check("the Void symbol is a square that does not close, with a core", is_open, frames)
	t.check("and does not hold still", frames[0] != frames[1] and frames[1] != frames[2], "")


func _test_frames() -> void:
	var rect: Rect2 = Rect2(10.0, 10.0, 18.0, 18.0)
	var still: PackedVector2Array = ItemFrame.wobbling(rect, 0.0)
	t.check("artifact frames are closed", still.size() > 12 and still[0] == still[-1], still.size())
	t.check("and wobble", still != ItemFrame.wobbling(rect, 0.4), "")
	var furthest: float = 0.0
	for point: Vector2 in still:
		furthest = maxf(furthest, maxf(maxf(rect.position.x - point.x, point.x - rect.end.x), maxf(rect.position.y - point.y, point.y - rect.end.y)))
	t.check("without leaving the cell", furthest <= 1.01, furthest)
	var dots: PackedVector2Array = ItemFrame.dots(rect, 4)
	t.check("one dot per piece, inside the frame", dots.size() == 4 and dots[0].x - ItemFrame.DOT_RADIUS > rect.position.x and dots[3].x + ItemFrame.DOT_RADIUS < rect.end.x, dots)


# --- On the ground ---

func _test_ground() -> void:
	await t.place(ARENA)
	var where: Vector3 = ARENA + Vector3(4.0, 0.0, 0.0)
	var plain: WorldItem = _spawn("dagger", 5, where, 300.0)
	var golden: WorldItem = _spawn("dagger", 6, where + Vector3(1.0, 0.0, 0.0), 300.0)
	var best: WorldItem = _spawn("dagger", 13, where + Vector3(2.0, 0.0, 0.0), 300.0)
	t.check("every item has light", _light_of(plain) != null and _light_of(golden) != null and _light_of(best) != null, "")
	t.check("denser for better tiers", LootLight.density_of(tiers[13]) > LootLight.density_of(tiers[0]) * 1.5, LootLight.density_of(tiers[0]))
	var glow: LootGlow = null
	for child: Node in best.get_children():
		if child is LootGlow:
			glow = child as LootGlow
	t.check("and shines on the ground, on nothing else", glow != null and glow.cull_mask == VisualLayers.WORLD and Color(glow.modulate, 1.0) == Color(tiers[13].color, 1.0) and glow.reach().x < best.global_position.y + 0.5, glow)
	var dim: LootGlow = LootGlow.create(tiers[0])
	t.check("more for better tiers", glow.emission_energy > dim.emission_energy * 2.0, glow.emission_energy)
	dim.free()
	t.check("taller for better tiers", LootLight.height_of(tiers[13]) > LootLight.height_of(tiers[6]) + 2.0, LootLight.height_of(tiers[13]))
	t.check("in the colour of the tier", ((_light_of(best).mesh as CylinderMesh).material as ShaderMaterial).get_shader_parameter(&"light_color") == tiers[13].color, "")
	var steady: bool = true
	for i: int in 40:
		plain.time_left = 20.1 + i * 0.37
		steady = steady and plain.is_shown()
	t.check("it does not blink early", steady, "")
	var shown: int = 0
	for i: int in 100:
		plain.time_left = 0.2 + i * 0.19
		shown += 1 if plain.is_shown() else 0
	t.check("it blinks for the last 20 seconds", shown > 35 and shown < 65, shown)
	plain.time_left = 0.0
	t.check("things that stay never blink", plain.is_shown(), "")
	plain.set_physics_process(false)
	var seen: Array[bool] = []
	for time: float in [10.1, 10.4, 9.6]:
		plain.time_left = time
		await t.step(3)
		seen.append(plain.visible)
	t.check("blinking is seen", seen == [true, false, true], seen)
	for world_item: WorldItem in [plain, golden, best]:
		world_item.remove_from_group(WorldItem.GROUP)
		world_item.queue_free()
	# Items placed in a map, as there were before the creative menu: they stay, and may have a tier.
	var placed: WorldItem = WorldItem.new()
	placed.data = ItemTests.load_item("kicking_crossbow")
	placed.quality = tiers[5]
	placed.position = ARENA + Vector3(4.0, 0.0, 0.0)
	t.player.get_parent().add_child(placed)
	await t.step(2)
	t.check("pickups placed in a map stay", placed.time_left == 0.0 and placed.visible, placed.time_left)
	t.check("and may have a tier", placed.item.quality == tiers[5], placed.item.quality.label)
	placed.remove_from_group(WorldItem.GROUP)
	placed.queue_free()
	await t.step(2)


func _test_map_markers() -> void:
	await t.place(ARENA)
	await t.step(10)
	var display: MapDisplay = t.player.get_parent().get_node("MapDisplay") as MapDisplay
	var view: MapView = display.get_node("Small") as MapView
	var best: WorldItem = _spawn("dagger", 12, ARENA + Vector3(3.0, 0.0, 0.0), 300.0)
	var low: WorldItem = _spawn("dagger", 1, ARENA + Vector3(3.5, 0.0, 0.0), 300.0)
	var middle: WorldItem = _spawn("dagger", 7, ARENA + Vector3(4.0, 0.0, 0.0), 300.0)
	var project: Transform2D = view.projection()
	var shown: Array[WorldItem] = view.items_to_draw(project)
	t.check("the best item is drawn last", shown.find(low) >= 0 and shown.find(low) < shown.find(middle) and shown.find(middle) < shown.find(best), [shown.find(low), shown.find(middle), shown.find(best)])
	low.time_left = 10.1
	t.check("items that blink, blink on the map", (low in view.items_to_draw(project)) == low.is_shown(), "")
	low.time_left = 10.4
	t.check("both ways", (low in view.items_to_draw(project)) == low.is_shown(), "")
	low.time_left = 100.0
	view.map = ExploredMap.new(display.bounds)
	t.check("not where nobody was", view.items_to_draw(project).is_empty(), "")
	view.map = display.map
	t.check("only there", low in view.items_to_draw(project), "")
	for world_item: WorldItem in [best, low, middle]:
		world_item.remove_from_group(WorldItem.GROUP)
		world_item.queue_free()
	await t.step(2)


# --- Comparison ---

func _test_comparison() -> void:
	items.clear()
	var worn: ItemInstance = items.wear("mushroom_cap", InventoryCommand.ANY_SLOT, 2)
	t.check("worn items are not compared", ItemCard.of(worn, t.player).is_worn and _changes(worn).is_empty() and ItemCard.of(worn, t.player).replaced.is_empty(), _changes(worn))
	var better: ItemInstance = items.give("mushroom_cap", 8)
	var bag_before: Dictionary = inventory.bag.snapshot()
	var worn_before: Dictionary[Equipment.Slot, ItemInstance] = inventory.equipment.snapshot()
	var health_before: float = t.player.stats.total_max_health()
	var changes: Dictionary[String, String] = _changes(better)
	t.check("it knows what would be replaced", ItemCard.of(better, t.player).replaced == [worn], "")
	t.check("more is better", changes == {"Health": "+9", "Armor": "+7", "Jump height": "+7%", "Elasticity": "+4"}, changes)
	t.check("looking changes nothing", inventory.bag.snapshot() == bag_before and inventory.equipment.snapshot() == worn_before and t.player.stats.total_max_health() == health_before, "")
	var other: ItemInstance = items.give("frying_pan", 0)
	changes = _changes(other)
	t.check("less is worse", changes == {"Health": "-14", "Armor": "-3", "Unarmed damage": "+3"}, changes)
	t.check("what the item does not give is a line too", ItemCard.of(other, t.player).row("Health").value == "-", ItemCard.of(other, t.player).row("Health").value)
	items.clear()
	items.wear("dagger")
	items.wear("dagger")
	var sword: ItemInstance = items.give("short_sword", 3)
	changes = _changes(sword)
	t.check("weapons compare their damage and speed", changes == {"Damage": "+8", "Attacks per second": "-2.0", "Might": "+0.8"}, changes)
	items.clear()
	items.wear("short_sword", InventoryCommand.ANY_SLOT, 3)
	items.wear("short_sword", InventoryCommand.ANY_SLOT, 3)
	changes = _changes(items.give("dagger"))
	t.check("both ways", changes == {"Damage": "-9", "Attacks per second": "+2.0", "Might": "-0.8"}, changes)
	items.clear()
	items.wear("short_sword", InventoryCommand.ANY_SLOT, 3)
	t.check("nor are worn weapons", _changes(items.wear("dagger")).is_empty(), "")
	items.clear()
	items.wear("dagger")
	items.wear("short_sword")
	var staff: ItemInstance = items.give("staff")
	# Against the stronger of the two it replaces.
	var stronger: String = "+%d" % (roundi(CombatTests.hit_of("staff")) - roundi(CombatTests.hit_of("short_sword")))
	t.check("two-handed weapons replace both", ItemCard.of(staff, t.player).replaced.size() == 2 and _changes(staff).get("Damage") == stronger, _changes(staff))
	items.clear()
	changes = _changes(items.give("leaf_pin"))
	t.check("a first item is all gain", changes == {"Dexterity": "+4.4"}, changes)
	var chalice: ItemInstance = items.give("chalice")
	t.check("what cannot be worn is not compared", _changes(chalice).is_empty() and not ItemCard.of(chalice, t.player).is_usable, _changes(chalice))
	ItemTests.use_test_set(true)
	items.wear("test_hood")
	var drop: ItemInstance = items.give("test_drop")
	changes = _changes(drop)
	t.check("items and sets are told apart", changes == {"Gloop": "+22", "set Gloop": "+15"}, changes)
	for piece: String in ["test_coat", "test_glove"]:
		items.wear(piece)
	t.check("a buff that would be gained", _changes(drop).get("set Test Buff") == "+gained", _changes(drop))
	inventory.apply(InventoryCommand.to_slot(drop))
	changes = _changes(items.give("mushroom_cap"))
	t.check("or lost, with the bonuses that stay left out", changes.get("set Test Buff") == "-lost" and not changes.has("set Gloop"), changes)
	ItemTests.use_test_set(false)
	var foreign: ItemInstance = ItemInstance.create(ItemTests.load_item("mushroom_cap"), tiers[8])
	t.check("items of others can be compared too", _changes(foreign).get("Armor") == "+17", _changes(foreign))
	for i: int in 60:
		inventory.pick_up(ItemInstance.create(ItemTests.load_item("leaf_pin")))
	t.check("even with a full bag", _changes(foreign).get("Armor") == "+17", _changes(foreign))
	items.clear()


func _test_debug_drop() -> void:
	var controls: DebugControls = t.player.get_parent().get_node("DebugControls") as DebugControls
	var event: InputEventAction = InputEventAction.new()
	event.action = &"debug_creative"
	event.pressed = true
	controls._unhandled_input(event)
	await t.step(2)
	t.check("F9 opens the creative menu instead of dropping items", controls.creative.is_open, "")
	t.check("and is bound to it", (InputMap.action_get_events(&"debug_creative")[0] as InputEventKey).physical_keycode == KEY_F9, "")
	controls.creative.set_open(false)
	await t.step(2)


# --- Helpers ---

func _spawn(id: String, rank: int, where: Vector3, lifetime: float) -> WorldItem:
	return WorldItem.spawn(t.player.get_parent(), ItemInstance.create(ItemTests.load_item(id), tiers[rank]), where, lifetime)


func _light_of(world_item: WorldItem) -> LootLight:
	for child: Node in world_item.get_children():
		if child is LootLight:
			return child as LootLight
	return null


## Every change by its label; those through sets have "set " in front.
func _changes(item: ItemInstance) -> Dictionary[String, String]:
	var result: Dictionary[String, String] = {}
	var card: ItemCard = ItemCard.of(item, t.player)
	for row: ItemCard.Row in card.rows:
		if not row.change.is_empty():
			result[row.label] = ("+" if row.direction > 0 else "-") + row.change
	for row: ItemCard.Row in card.other_changes:
		result["set " + row.label] = ("+" if row.direction > 0 else "-") + row.change
	return result

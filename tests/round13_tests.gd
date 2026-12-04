class_name Round13Tests
extends RefCounted
## Item value by tier, sizes of consumables, and the attributes in the menu.

const SPOT: Vector3 = Vector3(-26.0, 0.05, 44.0)
const JELLY_SIZES: Array[String] = ["Small Red Jelly", "Red Jelly", "Large Red Jelly", "XL Red Jelly", "XXL Red Jelly", "Refined Red Jelly", "Pure Red Jelly"]

var t: TestRunner
var items: ItemTests
var player: Player
var tiers: Array[ItemQuality]


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player
	tiers = ItemQuality.all()


func run() -> void:
	_test_value()
	_test_percentages()
	_test_sizes()
	_test_jelly_amounts()
	await _test_jelly_use()
	_test_size_loot()
	_test_size_looks()
	await _test_attribute_grid()
	items.clear()


# --- Value ---

## Every item is worth its budget times the value of its tier. Lines are written as the whole budget.
func _test_value() -> void:
	var values: ItemValues = ItemValues.get_values()
	var wrong: Array[String] = []
	var checked: int = 0
	for file: String in DirAccess.get_files_at(ItemTests.ITEM_FOLDER):
		if not file.ends_with(".tres"):
			continue
		var data: ItemData = load(ItemTests.ITEM_FOLDER + file) as ItemData
		if data is ConsumableData:
			continue
		var has_primary: bool = data.bonuses != null
		var budget: float = values.points_of(data.bonuses if has_primary else data.secondary)
		if budget <= 0.0:
			wrong.append("%s has no lines" % data.id)
			continue
		for line: StatBonuses in [data.secondary, data.tertiary]:
			if line == null or absf(values.points_of(line) - budget) > budget * 0.02:
				wrong.append("%s: every line is worth the budget" % data.id)
		# A boss's own item only ever exists at its tier.
		var item_tiers: Array[ItemQuality] = tiers.filter(func(quality: ItemQuality) -> bool: return data.exists_at(quality))
		if data.boss_tier != null:
			item_tiers = [data.boss_tier]
		for quality: ItemQuality in item_tiers:
			var factor: float = quality.value if has_primary else quality.secondary + quality.tertiary
			var expected: float = budget * factor
			var got: float = values.points_of(ItemInstance.create(data, quality).bonuses())
			# Below C a percentage primary has no flat line to put what it loses into.
			var low: float = expected * (0.8 if quality.rank in [1, 2] else 0.97)
			if got < low - 0.01 or got > expected * 1.03 + 0.01:
				wrong.append("%s %s: %.1f instead of %.1f" % [data.id, quality.label, got, expected])
			checked += 1
	t.check("every item is worth its budget times its tier", wrong.is_empty() and checked > 500, wrong)
	var cap: ItemData = ItemTests.load_item("mushroom_cap")
	var at_f: float = values.points_of(ItemInstance.create(cap).bonuses())
	t.check("a Void+ item is worth 8 times F, a Void one 6.8", is_equal_approx(values.points_of(ItemInstance.create(cap, tiers[13]).bonuses()) / at_f, 8.0) and absf(values.points_of(ItemInstance.create(cap, tiers[12]).bonuses()) / at_f - 6.815) < 0.01, at_f)
	# The cap's primary gives two things: armor and health.
	var first: int = cap.bonuses.describe().size()
	t.check("one line up to D, two up to A, three from S", _lines(cap, 2) == first and _lines(cap, 3) == first + 1 and _lines(cap, 5) == first + 1 and _lines(cap, 6) == first + 2, [_lines(cap, 2), _lines(cap, 3), _lines(cap, 6)])
	t.check("slots of a kind have one budget", is_equal_approx(values.points_of(cap.bonuses), values.points_of(ItemTests.load_item("frying_pan").bonuses)) and is_equal_approx(values.points_of(ItemTests.load_item("leaf_pin").bonuses), values.points_of(ItemTests.load_item("glow_bead").bonuses)), "")
	var staff: ItemData = ItemTests.load_item("staff")
	var void_staff: StatBonuses = ItemInstance.create(staff, tiers[13]).bonuses()
	t.check("a Void+ staff brings Viscosity and gloop of its own", void_staff.attribute(AttributeValues.Kind.VISCOSITY) > 19.0 and void_staff.gloop_regen > 3.0, void_staff.describe())


## Percentages grow no faster than the slow curve; what they miss goes into flat stats.
func _test_percentages() -> void:
	var vane: ItemData = ItemTests.load_item("weather_vane")
	var at_f: StatBonuses = ItemInstance.create(vane).bonuses()
	var top: StatBonuses = ItemInstance.create(vane, tiers[13]).bonuses()
	t.check("move speed only doubles", is_equal_approx(top.move_speed, at_f.move_speed * 2.0) and at_f.move_speed > 0.0, [at_f.move_speed, top.move_speed])
	var plain: float = vane.bonuses.max_armor * tiers[13].multiplier
	t.check("the rest goes into the armor of the same line", top.max_armor > plain + 1.0, [top.max_armor, plain])
	var worst: float = 0.0
	for file: String in DirAccess.get_files_at(ItemTests.ITEM_FOLDER):
		var data: ItemData = load(ItemTests.ITEM_FOLDER + file) as ItemData if file.ends_with(".tres") else null
		if data == null or data is ConsumableData:
			continue
		# A percentage may stand in more than one line (the Wizard Hat's discount): it grows at most twice
		# what all its lines say together.
		var grown: StatBonuses = ItemInstance.create(data, tiers[13]).bonuses()
		for field: StringName in StatBonuses.PERCENT:
			var written: float = 0.0
			for line: StatBonuses in [data.bonuses, data.secondary, data.tertiary]:
				written += maxf(line.value_of(field), 0.0) if line != null else 0.0
			if written > 0.0:
				worst = maxf(worst, grown.value_of(field) / written)
	t.check("no percentage on any item grows more than twice", worst <= 2.0001 and worst > 1.0, worst)


func _lines(data: ItemData, rank: int) -> int:
	return ItemInstance.create(data, tiers[rank]).bonuses().describe().size()


# --- Consumables ---

func _test_sizes() -> void:
	var red: ItemData = ItemTests.load_item("red_jelly")
	var names: Array[String] = []
	for size: int in 7:
		names.append(ItemInstance.create(red, tiers[size * 2]).title())
	t.check("jellies have sizes instead of tiers", names == JELLY_SIZES, names)
	t.check("two tiers make one size", ItemInstance.create(red, tiers[1]).title() == "Small Red Jelly" and ItemInstance.create(red, tiers[13]).title() == "Pure Red Jelly", "")
	var small: ItemInstance = ItemInstance.create(red, tiers[0])
	t.check("nothing stacks, not even the same size", not small.stacks_with(ItemInstance.create(red, tiers[1])) and not small.stacks_with(ItemInstance.create(red, tiers[2])), "")
	t.check("consumables have no tier", not small.has_tier() and ItemInstance.create(ItemTests.load_item("dagger")).has_tier(), "")
	var ooze: ItemInstance = ItemInstance.create(ItemTests.load_item("ooze_of_might"), tiers[5])
	t.check("oozes have sizes too, in the colours of their tiers", ooze.title() == "Large Ooze of Might" and ooze.color() == tiers[5].color and not ooze.has_tier(), ooze.title())
	t.check("sizes keep the colours of their tiers", small.color() == tiers[0].color and ItemInstance.create(red, tiers[12]).color() == tiers[12].color, "")


func _test_jelly_amounts() -> void:
	var red: ItemData = ItemTests.load_item("red_jelly")
	var amounts: Array[String] = []
	for size: int in 7:
		amounts.append(ItemCard.of(ItemInstance.create(red, tiers[size * 2]), player).row("Health").value)
	t.check("they heal more with every size", amounts == ["+40", "+55", "+76", "+104", "+144", "+198", "+273"], amounts)
	var fizzy: ItemData = ItemTests.load_item("fizzy_jelly")
	var lasts: String = ItemCard.of(ItemInstance.create(fizzy, tiers[6]), player).row("Fizzy for").value
	t.check("buffs of larger ones last longer", lasts == "%s s" % AttributeValues.number(10.0 * tiers[6].value, 1), lasts)


func _test_jelly_use() -> void:
	await t.place(SPOT)
	items.clear()
	var fizzy: ItemInstance = ItemInstance.create(ItemTests.load_item("fizzy_jelly"), tiers[8])
	(fizzy.data as ConsumableData).use(player, fizzy.quality)
	var entry: Statuses.Running = player.statuses.all()[0]
	t.check("an XXL fizzy jelly lasts 3.6 times as long", is_equal_approx(entry.time_left, 10.0 * tiers[8].value) and is_equal_approx(entry.duration, entry.time_left), entry.time_left)
	player.statuses.clear()
	player.stats.reset()
	player.stats.take_damage(90.0)
	var health: float = player.stats.health
	var jelly: ItemInstance = ItemInstance.create(ItemTests.load_item("red_jelly"), tiers[4])
	(jelly.data as ConsumableData).use(player, jelly.quality)
	t.check("a large red jelly heals 76", is_equal_approx(player.stats.health - health, 40.0 * tiers[4].value), player.stats.health - health)
	player.stats.reset()


func _test_size_loot() -> void:
	var table: LootTable = load("res://resources/loot/dummy_loot.tres") as LootTable
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 31
	var odd: Array[String] = []
	var seen: int = 0
	for i: int in 400:
		for item: ItemInstance in table.roll(random, 1.0, 50.0):
			if item.data is ConsumableData and (item.data as ConsumableData).has_size():
				seen += 1
				if item.quality.rank % 2 == 1:
					odd.append(item.title())
	t.check("consumables drop only as the lower tier of their size", odd.is_empty() and seen > 10, [odd, seen])
	var boss: LootTable = load("res://resources/loot/ooze_drops.tres") as LootTable
	var ranks: Array[int] = []
	for i: int in 40:
		for item: ItemInstance in boss.roll(random, 0.0, 0.0):
			ranks.append(item.quality.rank)
	t.check("oozes too", ranks.all(func(rank: int) -> bool: return rank % 2 == 0) and not ranks.is_empty(), ranks)


func _test_size_looks() -> void:
	var red: ItemData = ItemTests.load_item("red_jelly")
	var small: Node3D = ItemInstance.create(red, tiers[0]).create_model()
	var large: Node3D = ItemInstance.create(red, tiers[8]).create_model()
	var refined: Node3D = ItemInstance.create(red, tiers[10]).create_model()
	var pure: Node3D = ItemInstance.create(red, tiers[12]).create_model()
	t.check("larger sizes look larger", small.scale.x < large.scale.x and is_equal_approx(large.scale.x, refined.scale.x), [small.scale, large.scale])
	t.check("refined ones get a band, pure ones a glowing bead too", refined.get_child_count() == large.get_child_count() + 1 and pure.get_child_count() == large.get_child_count() + 2, [large.get_child_count(), refined.get_child_count(), pure.get_child_count()])
	t.check("every size has its own icon", ItemIcons.key_of(ItemInstance.create(red, tiers[0])) != ItemIcons.key_of(ItemInstance.create(red, tiers[2])) and ItemIcons.key_of(ItemInstance.create(red, tiers[0])) == ItemIcons.key_of(ItemInstance.create(red, tiers[1])), "")
	for model: Node3D in [small, large, refined, pure]:
		model.free()


# --- Attributes in the menu ---

func _test_attribute_grid() -> void:
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	player.queue_class(&"tank")
	await t.place(SPOT)
	items.clear()
	t.check("the base is white", AttributeGrid.color_of(player, AttributeValues.Kind.MIGHT) == ItemCardView.TEXT, "")
	items.wear("frying_pan", InventoryCommand.ANY_SLOT, 3)
	t.check("above the base green", AttributeGrid.color_of(player, AttributeValues.Kind.MIGHT) == AttributeGrid.ABOVE, player.attributes.total.might)
	player.attributes.total.might = player.attributes.own.might - 3.0
	t.check("below it red", AttributeGrid.color_of(player, AttributeValues.Kind.MIGHT) == AttributeGrid.BELOW, "")
	player.refresh_stats()
	items.clear()
	player.attributes.eat_ooze(AttributeValues.Kind.LUCK)
	player.attributes.eat_ooze(AttributeValues.Kind.LUCK)
	player.refresh_stats()
	t.check("oozes eaten are counted", AttributeGrid.oozes_of(player, AttributeValues.Kind.LUCK) == 2 and AttributeGrid.oozes_of(player, AttributeValues.Kind.MIGHT) == 0, "")
	var colors: Array[Color] = []
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		colors.append(AttributeGrid.ooze_color(kind))
	var differ: bool = true
	for i: int in colors.size():
		for j: int in i:
			differ = differ and colors[i] != colors[j]
	t.check("each in the colour of its ooze", differ, colors)
	var menu: Rect2 = Rect2(Vector2.ZERO, InventoryPanel.PANEL_SIZE)
	var inside: bool = true
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		var rect: Rect2 = AttributeGrid.rect_of(kind)
		inside = inside and menu.encloses(rect) and rect.end.y < InventoryPanel.HOTBAR_TOP - 8.0
		var row: CharacterSheet.Row = AttributeGrid.row_at(player, rect.get_center())
		inside = inside and row != null and row.kind == kind
	t.check("all six fit above the hotbar and explain themselves", inside, "")
	t.check("the maximum is no longer shown", AttributeGrid.bottom() < InventoryPanel.HOTBAR_TOP, AttributeGrid.bottom())
	player.attributes.clear_oozes()
	player.queue_class(&"assassin")
	t.use_config(TestRunner.neutral_config())
	await t.place(SPOT)
	items.clear()

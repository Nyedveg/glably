class_name LootTests
extends RefCounted
## Loot and the screens that show levels, attributes and tiers.

const ARENA: Vector3 = Vector3(-18.0, 0.05, 38.0)

var t: TestRunner
var items: ItemTests
var table: LootTable


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	table = load("res://resources/loot/dummy_loot.tres") as LootTable


func run() -> void:
	t.player.queue_class(&"assassin")
	await t.place(ARENA)
	items.clear()
	_test_table()
	_test_seeded()
	_test_luck()
	await _test_drops()
	await _test_despawn()
	_test_replacing()
	await _test_quality_is_kept()
	await _test_level_bar()
	_test_sheet()
	await _test_notice_and_prompt()
	await _test_debug_keys()
	_test_cards()
	items.clear()
	t.use_config(TestRunner.neutral_config())
	await t.step(2)


# --- Loot ---

func _test_table() -> void:
	t.check("the table has every regular item and the pets", table.entries.size() == 118, table.entries.size())
	for entry: LootEntry in table.entries:
		if entry.item == null or entry.weight <= 0.0 or entry.item.category != ItemData.Category.REGULAR:
			t.check("every entry has a regular item and a weight", false, entry)


func _test_seeded() -> void:
	var first: Array[String] = _roll_names(42, 60)
	t.check("same seed, same loot", _roll_names(42, 60) == first and not first.is_empty(), first.size())
	t.check("another seed, other loot", _roll_names(43, 60) != first, "")


func _test_luck() -> void:
	var plain: Array[ItemInstance] = _roll(1, 2000, 0.0, 0.0)
	var lucky: Array[ItemInstance] = _roll(1, 2000, 1.0, 1.0)
	t.check("without luck every second kill drops something", absi(plain.size() - 1000) < 90, plain.size())
	t.check("luck 50 doubles that", absi(lucky.size() - 2000) < 90, lucky.size())
	var plain_share: float = _share_above_lowest(plain)
	var lucky_share: float = _share_above_lowest(lucky)
	t.check("without luck half are better than F", absf(plain_share - 0.5) < 0.05, plain_share)
	t.check("luck makes better ones likelier", absf(lucky_share - 0.6) < 0.04, lucky_share)
	var kinds: Dictionary[StringName, bool] = {}
	# Enough kills that the rarest (pets) turn up too.
	for item: ItemInstance in _roll(7, 8000, 0.0, 0.0):
		kinds[item.data.id] = true
	# Items that exist only from A (ItemData.lowest_tier) are too rare to count on here.
	var expected: int = table.entries.filter(func(entry: LootEntry) -> bool: return entry.item.bottom_rank() < 5).size()
	t.check("everything in the table can drop", kinds.size() >= expected, [kinds.size(), expected])
	var golden: int = plain.filter(func(item: ItemInstance) -> bool: return item.quality.rank >= 6).size()
	t.check("S and above is rare", golden > 0 and golden < 35, golden)
	var several: LootTable = table.duplicate() as LootTable
	several.amount = 2.5
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 5
	var counts: Array[int] = []
	for i: int in 50:
		var count: int = several.roll(random, 0.0, 0.0).size()
		if count not in counts:
			counts.append(count)
	counts.sort()
	t.check("tables can drop several things", counts == [2, 3], counts)
	var empty: LootTable = LootTable.new()
	empty.amount = 3.0
	t.check("an empty table drops nothing", empty.roll(random, 0.0, 0.0).is_empty(), "")


func _test_drops() -> void:
	var dummy: Node3D = _add_dummy()
	# Only a dummy that can go down drops anything.
	Stats.find_in(dummy).undying = false
	var dropper: LootDropper = dummy.get_node("LootDropper") as LootDropper
	dropper.table = table.duplicate() as LootTable
	dropper.table.amount = 3.0
	await t.step(2)
	var dummy_stats: Stats = Stats.find_in(dummy)
	dummy_stats.take_damage(1000.0)
	await t.step(2)
	t.check("without a killer nothing drops", _drops().is_empty(), _drops().size())
	dummy_stats.reset()
	dummy_stats.take_hit(Hit.make(1000.0, DamageType.Kind.PHYSICAL, Vector3.ZERO, t.player))
	await t.step(2)
	var drops: Array[WorldItem] = _drops()
	t.check("the dead drop loot", drops.size() == 3, drops.size())
	var spread: bool = true
	for i: int in drops.size():
		var away: float = Vector2(drops[i].global_position.x - dummy.global_position.x, drops[i].global_position.z - dummy.global_position.z).length()
		spread = spread and away > 0.5 and away < 2.0 and absf(drops[i].global_position.y) < 0.1
		for j: int in i:
			spread = spread and drops[i].global_position.distance_to(drops[j].global_position) > 0.6
	t.check("around them, on the ground", spread, drops.map(func(drop: WorldItem) -> Vector3: return drop.global_position))
	items.clear()
	await t.step(2)
	# A new level would work the bonuses out anew.
	t.player.progression.reset()
	var bonus: StatBonuses = StatBonuses.new()
	bonus.drop_amount = 1.0
	t.player.stats.set_bonuses(bonus)
	dummy_stats.reset()
	dummy_stats.take_hit(Hit.make(1000.0, DamageType.Kind.PHYSICAL, Vector3.ZERO, t.player))
	await t.step(2)
	t.check("the killer's luck counts", _drops().size() == 6, _drops().size())
	t.player.refresh_stats()
	dummy.queue_free()
	items.clear()
	await t.step(2)


func _test_despawn() -> void:
	var where: Vector3 = ARENA + Vector3(3.0, 0.0, 0.0)
	var brief: WorldItem = WorldItem.spawn(t.player.get_parent(), ItemInstance.create(ItemTests.load_item("dagger")), where, 0.5)
	var lasting: WorldItem = WorldItem.spawn(t.player.get_parent(), ItemInstance.create(ItemTests.load_item("dagger")), where)
	await t.step(25)
	t.check("loot waits", is_instance_valid(brief), "")
	await t.step(10)
	t.check("and vanishes after its time", not is_instance_valid(brief), "")
	t.check("other things stay", is_instance_valid(lasting), "")
	lasting.queue_free()
	var dummy: Node3D = _add_dummy()
	t.check("five minutes for loot", (dummy.get_node("LootDropper") as LootDropper).lifetime == 300.0, "")
	dummy.queue_free()
	await t.step(2)


func _test_replacing() -> void:
	items.clear()
	var inventory: Inventory = t.player.inventory
	_wear_quality("brass_bell", 2, Equipment.Slot.ACCESSORY_1)
	_wear_quality("leaf_pin", 0, Equipment.Slot.ACCESSORY_2)
	_wear_quality("glow_bead", 1, Equipment.Slot.ACCESSORY_3)
	var fresh: ItemInstance = items.give("rubber_band")
	inventory.apply(InventoryCommand.to_slot(fresh))
	t.check("the lowest tier goes", inventory.equipment.slot_of(fresh) == Equipment.Slot.ACCESSORY_2, inventory.equipment.slot_of(fresh))
	items.clear()
	_wear_quality("glow_bead", 13, Equipment.Slot.ACCESSORY_1)
	_wear_quality("leaf_pin", 12, Equipment.Slot.ACCESSORY_2)
	_wear_quality("brass_bell", 13, Equipment.Slot.ACCESSORY_3)
	fresh = items.give("rubber_band")
	inventory.apply(InventoryCommand.to_slot(fresh))
	t.check("whatever item it is", inventory.equipment.slot_of(fresh) == Equipment.Slot.ACCESSORY_2, inventory.equipment.slot_of(fresh))
	items.clear()


func _test_quality_is_kept() -> void:
	await t.place(ARENA)
	var rare: ItemInstance = ItemInstance.create(ItemTests.load_item("dagger"), ItemQuality.all()[2])
	t.player.inventory.pick_up(rare)
	t.player.queue_command(InventoryCommand.drop(rare))
	await t.step(3)
	var found: WorldItem = t.player.interactor.candidate
	t.check("a dropped item keeps its tier", found != null and found.item.quality.rank == 2, "")
	t.check("and vanishes after five minutes", found != null and found.time_left > 299.0 and found.time_left <= 300.0, "")
	t.input.interact = true
	await t.step(3)
	t.input.interact = false
	t.check("and after picking it up again", t.player.inventory.bag.items().size() == 1 and t.player.inventory.bag.items()[0].quality.rank == 2, "")
	items.clear()


# --- Screens ---

func _test_level_bar() -> void:
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	var bar: LevelBar = t.player.get_parent().get_node("Hud/LevelBar") as LevelBar
	var vitals: VitalsBar = t.player.get_parent().get_node("Hud/Vitals") as VitalsBar
	var slots: SlotBar = t.player.get_parent().get_node("Hud/SlotBar") as SlotBar
	await t.step(2)
	var line: PackedVector2Array = bar.line_to(1.0)
	t.check("a straight line from the first slot to the last", is_equal_approx(line[0].x, slots.item_rect(0).position.x) and line[-1].x > slots.item_rect(4).end.x - 1.0 and is_equal_approx(line[0].y, line[-1].y), [line[0], line[-1]])
	t.check("over the hotbar, between the blobs", line[0].y < slots.item_rect(0).position.y - 2.0 and line[0].x > vitals.shape.center.x + vitals.shape.radius and line[-1].x < vitals.gloop_shape.center.x - vitals.gloop_shape.radius, line[0])
	t.check("as far along as the experience", is_equal_approx(bar.line_to(0.5)[-1].x, (line[0].x + line[-1].x) * 0.5), bar.line_to(0.5)[-1])
	var first: float = t.player.progression.needed()
	t.player.progression.add_xp(first * 0.5)
	t.check("it shows the experience", is_equal_approx(bar.xp.ratio(), 0.5) and bar._level == 1, bar.xp.ratio())
	t.player.progression.add_xp(first * 0.5)
	t.check("and starts anew with a level", bar.xp.ratio() == 0.0 and bar._level == 2 and bar.xp.flash > 0.5, [bar.xp.ratio(), bar._level])
	await t.step(60)
	t.player.progression.queue_level(20)
	await t.step(3)
	t.check("the numbers follow a new maximum, even if the bar stays full", vitals.health.current == t.player.stats.health and vitals.health.maximum == t.player.stats.total_max_health(), vitals.health.current)
	t.check("at the highest it counts towards renown", bar.xp.ratio() == 0.0 and bar._level == 20 and bar._is_highest, bar.xp.ratio())


func _test_sheet() -> void:
	var sheet: Dictionary[String, CharacterSheet.Row] = _sheet()
	t.check("level", _records().has("Level 20") and _records()["Level 20"].value == "0 / 18509 xp" and _records()["Renown"].value == "0", _records().keys())
	t.check("attributes against the class maximum", sheet["Dexterity"].value == "46 / 46" and is_equal_approx(sheet["Dexterity"].share, 1.0), sheet["Dexterity"].value)
	t.check("dodge, attack speed and magic resistance", sheet["Dodge chance"].value == "19%" and sheet["Attack speed"].value == "146%" and sheet["Magic resist"].value == "13%", [sheet["Dodge chance"].value, sheet["Attack speed"].value, sheet["Magic resist"].value])
	t.check("flat reduction and size", sheet["Flat reduction"].value == "0.6" and sheet["Size and reach"].value == "103%", [sheet["Flat reduction"].value, sheet["Size and reach"].value])
	t.check("the class action by its name", sheet["Dash"].value == "136%", sheet["Dash"].value)
	items.wear("dagger")
	sheet = _sheet()
	t.check("weapon damage with its parts", sheet["Right hand"].value == "19" and sheet["Right hand"].extra == "4 + 15" and sheet["Right hand"].icon == &"physical", [sheet["Right hand"].value, sheet["Right hand"].extra])
	var ring: ItemData = ItemTests.load_item("leaf_pin").duplicate() as ItemData
	ring.bonuses = StatBonuses.new()
	ring.bonuses.attributes = AttributeValues.new()
	ring.bonuses.attributes.might = 4.0
	var item: ItemInstance = ItemInstance.create(ring)
	t.player.inventory.pick_up(item)
	t.player.inventory.apply(InventoryCommand.to_slot(item))
	t.check("attributes from gear", _sheet()["Might"].gear == "+4" and _sheet()["Might"].value == "12 / 12", [_sheet()["Might"].gear, _sheet()["Might"].value])
	items.clear()
	t.player.progression.reset()
	sheet = _sheet()
	t.check("experience below the highest level", _records()["Level 1"].value == "0 / 300 xp" and sheet["Luck"].value == "10 / 38", [_records()["Level 1"].value, sheet["Luck"].value])
	t.check("everything fits on the page", StatsPage.height_of(t.player) < InventoryPanel.PANEL_SIZE.y - 4.0, StatsPage.height_of(t.player))
	var pictured: bool = true
	var widest: float = 0.0
	for row: CharacterSheet.Row in CharacterSheet.rows(t.player):
		pictured = pictured and StatIcon.SHAPES.has(row.icon)
		widest = maxf(widest, PixelFont.width_of(row.label) + PixelFont.width_of(row.value))
	t.check("every line has a picture", pictured, "")
	t.check("and fits", StatsPage.LABEL_X + widest + 4.0 < StatsPage.VALUE_X, widest)


func _test_notice_and_prompt() -> void:
	await t.place(ARENA)
	var hud: Node = t.player.get_parent().get_node("Hud")
	t.player.progression.add_xp(t.player.progression.needed())
	t.check("a level is announced", (hud.get_node("Notice") as Label).text == "Level 2", (hud.get_node("Notice") as Label).text)
	var rare: ItemInstance = ItemInstance.create(ItemTests.load_item("dagger"), ItemQuality.all()[2])
	var world_item: WorldItem = WorldItem.spawn(t.player.get_parent(), rare, t.player.position)
	await t.step(3)
	var prompts: WorldPrompts = t.player.get_parent().get_node("WorldPrompts") as WorldPrompts
	var prompt: ItemPrompt = prompts.item_panel.content as ItemPrompt
	t.check("the prompt shows the item", prompt.item == rare and prompts.item_panel.active, prompt.item)
	world_item.time_left = 0.05
	await t.step(8)
	t.check("and goes away when the item vanishes", not prompts.item_panel.active and t.player.interactor.candidate == null, "")
	t.player.stats.dodged.emit()
	t.check("a dodge is announced", (hud.get_node("Notice") as Label).text == "Dodged", (hud.get_node("Notice") as Label).text)


func _test_debug_keys() -> void:
	t.player.progression.reset()
	var controls: DebugControls = t.player.get_parent().get_node("DebugControls") as DebugControls
	controls._unhandled_input(_event(&"debug_level_up"))
	t.check("a level waits for the tick", t.player.progression.level == 1, t.player.progression.level)
	await t.step(2)
	t.check("one level up", t.player.progression.level == 2, t.player.progression.level)
	controls._unhandled_input(_event(&"debug_highest_level"))
	await t.step(2)
	t.check("the highest level", t.player.progression.level == 20, t.player.progression.level)
	t.check("both keys are bound", _key_of(&"debug_level_up") == KEY_F6 and _key_of(&"debug_highest_level") == KEY_F7, "")


func _test_cards() -> void:
	var cards: ClassCards = t.player.get_parent().get_node("ClassSelect/Cards") as ClassCards
	var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(640.0, 360.0))
	var fits: bool = true
	for i: int in 4:
		fits = fits and screen.encloses(cards.card_rect(i))
		if i > 0:
			fits = fits and not cards.card_rect(i).intersects(cards.card_rect(i - 1))
	t.check("four cards fit on the screen", fits, cards.card_rect(0))
	var chosen: Array[StringName] = []
	var listen: Callable = func(class_id: StringName, special_id: StringName) -> void: chosen.append_array([class_id, special_id])
	cards.chosen.connect(listen)
	cards.show_classes()
	_press_card_key(cards, KEY_5)
	t.check("keys 1 to 4 choose a class, and there are four", cards.shown_class() == null, "")
	_press_card_key(cards, KEY_1)
	t.check("then its specials are shown, three for the Caster", cards.shown_class() != null and cards.shown_class().id == &"caster" and cards.count() == 3 and chosen.is_empty(), cards.count())
	var fits_specials: bool = true
	for i: int in cards.count():
		fits_specials = fits_specials and screen.encloses(cards.card_rect(i))
	t.check("and they fit on the screen", fits_specials, cards.card_rect(0))
	t.check("back returns to the classes", cards.back() and cards.shown_class() == null and not cards.back(), "")
	_press_card_key(cards, KEY_4)
	t.check("the Ranger has three, without the Ammo Pouch, which needs a gun", chosen.is_empty() and cards.count() == 3, cards.count())
	_press_card_key(cards, KEY_2)
	cards.chosen.disconnect(listen)
	t.check("a number chooses the special too", chosen == [&"ranger", &"grapnel"], chosen)
	cards.show_classes()


func _press_card_key(cards: ClassCards, key: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = key
	event.pressed = true
	cards.handle_button(event)


# --- Helpers ---

func _add_dummy() -> Node3D:
	var dummy: Node3D = CombatTests.DUMMY_SCENE.instantiate() as Node3D
	dummy.position = ARENA + Vector3(0.0, 0.0, -4.0)
	t.player.get_parent().add_child(dummy)
	return dummy


func _drops() -> Array[WorldItem]:
	var result: Array[WorldItem] = []
	for node: Node in t.get_tree().get_nodes_in_group(WorldItem.GROUP):
		if node.get_parent() == t.player.get_parent():
			result.append(node as WorldItem)
	return result


func _roll(seed_value: int, kills: int, drop_amount: float, drop_quality: float) -> Array[ItemInstance]:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = seed_value
	var result: Array[ItemInstance] = []
	for i: int in kills:
		result.append_array(table.roll(random, drop_amount, drop_quality))
	return result


func _roll_names(seed_value: int, kills: int) -> Array[String]:
	var names: Array[String] = []
	for item: ItemInstance in _roll(seed_value, kills, 0.0, 0.0):
		names.append("%s %s" % [item.quality.label, item.title()])
	return names


func _share_above_lowest(list: Array[ItemInstance]) -> float:
	return float(list.filter(func(item: ItemInstance) -> bool: return item.quality.rank > 0).size()) / list.size()


func _wear_quality(id: String, rank: int, slot: Equipment.Slot) -> void:
	var item: ItemInstance = ItemInstance.create(ItemTests.load_item(id), ItemQuality.all()[rank])
	t.player.inventory.pick_up(item)
	t.player.inventory.apply(InventoryCommand.to_slot(item, slot))


func _records() -> Dictionary[String, CharacterSheet.Row]:
	var result: Dictionary[String, CharacterSheet.Row] = {}
	for row: CharacterSheet.Row in CharacterSheet.record_rows(t.player):
		result[row.label] = row
	return result


func _sheet() -> Dictionary[String, CharacterSheet.Row]:
	var result: Dictionary[String, CharacterSheet.Row] = {}
	for row: CharacterSheet.Row in CharacterSheet.rows(t.player):
		result[row.label] = row
	return result


func _event(action: StringName) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _key_of(action: StringName) -> Key:
	return (InputMap.action_get_events(action)[0] as InputEventKey).physical_keycode

class_name HotbarTests
extends RefCounted
## Consumables (which do not stack), the bars at the bottom of the screen, and casting mode on the HUD.

const SPOT: Vector3 = Vector3(10.0, 0.05, 40.0)

var t: TestRunner
var items: ItemTests
var player: Player
var inventory: Inventory
var tiers: Array[ItemQuality]


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player
	inventory = t.player.inventory
	tiers = ItemQuality.all()


func run() -> void:
	t.use_config(TestRunner.neutral_config())
	player.queue_class(&"assassin")
	await t.place(SPOT)
	items.clear()
	_test_stacking()
	_test_moving()
	await _test_use()
	await _test_rules()
	await _test_from_ground()
	await _test_trade()
	_test_random()
	await _test_bar()
	await _test_casting_panel()
	items.clear()
	player.queue_class(&"assassin")
	await t.place(SPOT)
	items.clear()


func _test_stacking() -> void:
	items.clear()
	var first: ItemInstance = _give("red_jelly", 1)
	var second: ItemInstance = _give("red_jelly", 1)
	t.check("equal ones do not stack: each takes a cell of its own", inventory.bag.items() == [first, second] and first.count == 1 and second.count == 1, inventory.bag.items().size())
	t.check("not even of the same size", not first.stacks_with(second) and first.stack_limit() == 1, "")
	items.clear()
	while inventory.pick_up(ItemInstance.create(ItemTests.load_item("leaf_pin"))):
		pass
	var more: ItemInstance = _make("red_jelly", 1)
	t.check("a full bag takes none", not inventory.pick_up(more) and inventory.find(more.uid) == null, "")
	items.clear()


func _test_moving() -> void:
	items.clear()
	var red: ItemInstance = _give("red_jelly", 1)
	t.check("they go into the first free slot", inventory.apply(InventoryCommand.to_slot(red)) and inventory.equipment.slot_of(red) == Equipment.Slot.CONSUMABLE_1, inventory.equipment.slot_of(red))
	var green: ItemInstance = _give("green_jelly", 1)
	inventory.apply(InventoryCommand.to_slot(green))
	t.check("the next one into the next", inventory.equipment.slot_of(green) == Equipment.Slot.CONSUMABLE_2, inventory.equipment.slot_of(green))
	t.check("nowhere else", not inventory.apply(InventoryCommand.to_slot(green, Equipment.Slot.ACCESSORY_1)) and not inventory.apply(InventoryCommand.to_slot(items.give("leaf_pin"), Equipment.Slot.CONSUMABLE_3)), "")
	var another: ItemInstance = _give("red_jelly", 1)
	t.check("a new one goes into the bag, not onto the one in the slot", red.count == 1 and inventory.bag.find(another.uid) == another, red.count)
	inventory.apply(InventoryCommand.to_slot(another))
	t.check("and into a slot of its own", inventory.equipment.slot_of(another) == Equipment.Slot.CONSUMABLE_3 and red.count == 1, inventory.equipment.slot_of(another))
	inventory.apply(InventoryCommand.to_bag(another))
	var cell: Vector2i = inventory.bag.cell_of(another)
	var other: ItemInstance = _make("red_jelly", 1)
	inventory.bag.add(other)
	var other_cell: Vector2i = inventory.bag.cell_of(other)
	inventory.apply(InventoryCommand.to_bag(other, cell))
	t.check("dropped onto each other, equal ones swap like any others", inventory.bag.cell_of(other) == cell and inventory.bag.cell_of(another) == other_cell and other.count == 1 and another.count == 1, [inventory.bag.cell_of(other), cell])
	inventory.apply(InventoryCommand.to_bag(red))
	t.check("a slot can be emptied", inventory.equipment.slot_of(red) < 0 and inventory.bag.find(red.uid) == red, "")
	inventory.apply(InventoryCommand.to_slot(green, Equipment.Slot.CONSUMABLE_5))
	inventory.apply(InventoryCommand.to_slot(red, Equipment.Slot.CONSUMABLE_5))
	t.check("different ones are swapped", inventory.equipment.get_item(Equipment.Slot.CONSUMABLE_5) == red and inventory.bag.find(green.uid) == green, "")
	t.check("bonuses do not change", inventory.total_bonuses().describe().is_empty(), inventory.total_bonuses().describe())
	items.clear()


func _test_use() -> void:
	items.clear()
	await t.place(SPOT)
	var red: ItemInstance = _give("red_jelly", 2)
	inventory.apply(InventoryCommand.to_slot(red))
	player.stats.health_regen = 0.0
	player.stats.gloop_regen = 0.0
	player.stats.take_damage(70.0)
	await _use(0)
	t.check("key 1 heals", absf(player.stats.health - 70.0) < 0.1 and red.count == 1, [player.stats.health, red.count])
	await _use(0)
	t.check("not again at once", absf(player.stats.health - 70.0) < 0.1 and red.count == 1, player.stats.health)
	await t.step(60)
	await _use(0)
	t.check("the last one empties the slot", player.stats.health == 100.0 and player.hotbar.item_in(0) == null and inventory.find(red.uid) == null, player.stats.health)
	var green: ItemInstance = _give("green_jelly", 3, 13)
	inventory.apply(InventoryCommand.to_slot(green, Equipment.Slot.CONSUMABLE_4))
	player.stats.spend_gloop(100.0)
	await t.step(60)
	await _use(3)
	t.check("the tier counts", player.stats.gloop == 100.0 and green.count == 2, player.stats.gloop)
	await t.step(60)
	var notices: Array[String] = []
	var listen: Callable = func(text: String) -> void: notices.append(text)
	inventory.message.connect(listen)
	await _use(3)
	t.check("nothing is wasted", green.count == 2 and notices == ["Not needed now"] and player.hotbar.wait_left == 0.0, notices)
	inventory.message.disconnect(listen)
	var fizzy: ItemInstance = _give("fizzy_jelly", 1)
	inventory.apply(InventoryCommand.to_slot(fizzy, Equipment.Slot.CONSUMABLE_5))
	await _use(4)
	t.check("others give a buff", player.statuses.has(&"fizzy") and player.hotbar.item_in(4) == null, "")
	player.statuses.clear()
	await _use(2)
	t.check("empty slots do nothing", player.hotbar.wait_left > 0.0 and player.hotbar.wait_left < 1.0, player.hotbar.wait_left)
	player.refresh_stats()
	items.clear()


func _test_rules() -> void:
	var red: ItemInstance = _give("red_jelly", 5)
	inventory.apply(InventoryCommand.to_slot(red))
	player.stats.health_regen = 0.0
	await t.step(60)
	player.stats.take_damage(90.0)
	t.input.cast = true
	await t.step(3)
	await _use(0)
	t.check("not while casting", red.count == 5, red.count)
	t.input.release_all()
	await t.step(3)
	t.input.use = [0]
	await t.step(130)
	t.check("holding the key uses one", red.count == 4, red.count)
	t.input.use = []
	t.check("the wait is over by then", player.hotbar.wait_left == 0.0, player.hotbar.wait_left)
	player.stats.health = 50.0
	await _use(0)
	player.queue_respawn()
	await t.step(2)
	t.check("a respawn ends the wait", player.hotbar.wait_left == 0.0, player.hotbar.wait_left)
	t.check("menus block the keys", InputActions.USE.all(func(action: StringName) -> bool: return action in LocalInputSource.BLOCKABLE and action not in InputActions.TOKENS), "")
	var keys: Array[String] = []
	for action: StringName in InputActions.USE:
		keys.append(CommandArrows.key_name(action))
	t.check("they are 1 to 9", keys == ["1", "2", "3", "4", "5", "6", "7", "8", "9"], keys)
	player.refresh_stats()
	player.stats.reset()
	items.clear()


func _test_from_ground() -> void:
	items.clear()
	await t.place(SPOT)
	var lying: ItemInstance = _make("red_jelly", 1)
	WorldItem.spawn(player.get_parent(), lying, SPOT + Vector3(0.5, 0.0, 0.0))
	await t.step(2)
	t.input.equip = true
	await t.step(2)
	t.input.equip = false
	t.check("Q puts it into a slot", player.hotbar.item_in(0) == lying and lying.count == 1, "")
	await t.step(2)
	var next: ItemInstance = _make("red_jelly", 1)
	WorldItem.spawn(player.get_parent(), next, SPOT + Vector3(0.5, 0.0, 0.0))
	await t.step(2)
	t.input.equip = true
	await t.step(2)
	t.input.equip = false
	t.check("an equal one into the next slot, not onto it", lying.count == 1 and player.hotbar.item_in(1) == next and inventory.bag.items().is_empty(), lying.count)
	items.clear()
	await t.step(2)
	while inventory.pick_up(ItemInstance.create(ItemTests.load_item("leaf_pin"))):
		pass
	var heap: WorldItem = WorldItem.spawn(player.get_parent(), _make("green_jelly", 1), SPOT + Vector3(0.5, 0.0, 0.0))
	await t.step(2)
	t.input.interact = true
	await t.step(2)
	t.input.interact = false
	t.check("with a full bag it stays on the ground", is_instance_valid(heap) and not heap.is_queued_for_deletion() and inventory.find(heap.item.uid) == null, "")
	items.clear()
	await t.step(2)


func _test_trade() -> void:
	var social: SocialTests = SocialTests.new(t)
	social.other = t.map.get_node("TestPlayer") as Player
	social.auto = social.other.get_node("AutoTrader") as AutoTrader
	social.auto.set_physics_process(false)
	var session: TradeSession = await social._begin()
	items.clear()
	var jelly: ItemInstance = _give("red_jelly", 1)
	player.queue_trade(TradeCommand.offer(jelly))
	await t.step(70)
	social.other.queue_trade(TradeCommand.accept(session.revision))
	await t.step(3)
	t.check("a jelly can be offered", session.accepted.has(true), session.accepted)
	await social._accept_both(session)
	t.check("what was agreed on changes hands", session.is_over and social.other.inventory.bag.find(jelly.uid) == jelly and jelly.count == 1, jelly.count)
	social.auto.set_physics_process(true)
	social._restock()
	items.clear()
	# A trade leaves the menu open.
	(player.get_parent().get_node("InventoryScreen") as InventoryScreen).set_open(false)
	await t.step(25)


## Many random moves. The number of jellies may never change.
func _test_random() -> void:
	items.clear()
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 4711
	for i: int in 9:
		inventory.bag.add(_make(["red_jelly", "green_jelly"][i % 2], random.randi_range(1, 6), i % 2))
	var total: int = _count()
	var wrong: int = 0
	for i: int in 600:
		var all_items: Array[ItemInstance] = inventory.bag.items() + inventory.equipment.items()
		var item: ItemInstance = all_items[random.randi() % all_items.size()]
		var command: InventoryCommand = InventoryCommand.to_bag(item, Vector2i(random.randi_range(0, 7), random.randi_range(0, 4)))
		match random.randi_range(0, 3):
			0:
				command = InventoryCommand.to_slot(item)
			1:
				command = InventoryCommand.to_slot(item, Hotbar.SLOTS[random.randi() % 5])
		inventory.can_apply(command)
		inventory.apply(command)
		wrong += 0 if _count() == total else 1
	t.check("moving never loses or doubles any", wrong == 0, [wrong, _count(), total])
	t.check("no stack is ever empty or too large", (inventory.bag.items() + inventory.equipment.items()).all(func(item: ItemInstance) -> bool: return item.count >= 1 and item.count <= 6), "")
	items.clear()


# --- On the screen ---

func _test_bar() -> void:
	var bar: SlotBar = player.get_parent().get_node("Hud/SlotBar") as SlotBar
	player.queue_class(&"assassin")
	await t.place(SPOT)
	items.clear()
	await t.step(2)
	var screen: Rect2 = Rect2(Vector2.ZERO, bar.size)
	t.check("the slots are at the bottom, in the middle", screen.encloses(bar.item_rect(0)) and bar.item_rect(0).position.y > bar.size.y - 40.0 and absf(bar.group_rect().position.x + bar.group_rect().end.x - bar.size.x) < 4.0, bar.item_rect(0))
	t.check("without a special there are only these", not bar.has_specials(), "")
	items.wear("cloak")
	await t.step(2)
	var moves: int = (ItemTests.load_item("cloak") as SpecialData).moves.size()
	var last: int = moves - 1
	t.check("with one the specials stand beside them", bar.has_specials() and bar.special_rect(0).position.x > bar.item_rect(Hotbar.SLOTS.size() - 1).end.x and screen.encloses(bar.special_rect(last)), bar.special_rect(0))
	t.check("one slot for each of its moves, no empty ones", moves < SpecialData.MAX_MOVES and is_equal_approx(bar.special_rect(last).end.x, bar.slots_span().y), [moves, bar.slots_span()])
	t.check("all of it in the middle", absf(bar.group_rect().position.x + bar.group_rect().end.x - bar.size.x) < 4.0 and screen.encloses(bar.group_rect()), bar.group_rect())
	var vitals: VitalsBar = player.get_parent().get_node("Hud/Vitals") as VitalsBar
	await t.step(1)
	t.check("between the health and the gloop", bar.item_rect(0).position.x > vitals.shape.center.x + vitals.shape.radius and bar.special_rect(last).end.x < vitals.gloop_shape.center.x - vitals.gloop_shape.radius, bar.item_rect(0))
	var missing: Array[String] = []
	for file: String in DirAccess.get_files_at("res://resources/spells/"):
		var spell: Spell = load("res://resources/spells/" + file) as Spell
		if not StatIcon.SHAPES.has(spell.icon) or spell.command.is_empty() or spell.display_name.is_empty():
			missing.append(file)
	t.check("every spell has a picture, a command and a name", missing.is_empty(), missing)
	var screen_menu: InventoryScreen = player.get_parent().get_node("InventoryScreen") as InventoryScreen
	screen_menu.set_open(true)
	await t.step(25)
	var panel_width: float = InventoryPanel.PANEL_SIZE.x
	t.check("an open menu leaves the blobs beside it", bar.group_rect().end.x < bar.size.x - panel_width and bar.group_rect().position.x > 0.0, bar.group_rect())
	var last_slot: Rect2 = bar.item_rect(Hotbar.SLOTS.size() - 1)
	t.check("and the slots too, or sinks them where they do not fit", bar.item_rect(0).position.y >= bar.size.y or last_slot.end.x <= bar.size.x - panel_width, [bar.item_rect(0), last_slot])
	screen_menu.set_open(false)
	await t.step(25)
	t.check("and lets them back", absf(bar.group_rect().position.x + bar.group_rect().end.x - bar.size.x) < 4.0, bar.group_rect())
	var seen: Array = []
	var changes: Array[int] = [0]
	var look: Callable = func() -> void:
		if bar._drawn != seen:
			seen.assign(bar._drawn)
			changes[0] += 1
	look.call()
	await t.step(20)
	look.call()
	t.check("nothing is drawn anew for nothing", changes[0] == 1, changes[0])
	var jelly: ItemInstance = _give("red_jelly", 2)
	for action: Callable in [
		func() -> void: inventory.apply(InventoryCommand.to_slot(jelly)),
		func() -> void: jelly.count = 1,
		func() -> void: player.hotbar.wait_left = 0.5,
		func() -> void: player.stats.gloop = 1.0,
	]:
		changes[0] = 0
		look.call()
		action.call()
		await t.step(2)
		look.call()
		t.check("but every change is", changes[0] >= 1, action)
	player.stats.reset()
	player.hotbar.reset()
	items.clear()
	t.check("taking it off hides them", not bar.has_specials(), "")


func _test_casting_panel() -> void:
	var display: CastDisplay = player.get_parent().get_node("Hud/CastDisplay") as CastDisplay
	player.queue_class(&"caster")
	await t.place(SPOT)
	items.clear()
	for id: String in ["scroll_of_fireball", "scroll_of_frost", "scroll_of_sparks"]:
		items.wear(id)
	await t.step(2)
	t.check("the panel is hidden at first", display.openness == 0.0, display.openness)
	t.input.cast = true
	await t.step(15)
	t.check("in casting mode it slides up", display.openness == 1.0, display.openness)
	var bar: SlotBar = player.get_parent().get_node("Hud/SlotBar") as SlotBar
	t.check("in place of the bars", bar.item_rect(0).position.y > bar.size.y, bar.item_rect(0))
	t.check("onto the screen, with a line for each spell", Rect2(Vector2.ZERO, display.size).encloses(display.panel_rect()) and display.panel_rect().size.y > CastDisplay.LINE * 3.0, display.panel_rect())
	var widest: float = 0.0
	for spell: Spell in player.casting.spells:
		widest = maxf(widest, PixelFont.width_of(spell.display_name))
	t.check("names leave room for the arrows", widest + 11.0 < 110.0, widest)
	await t.tap(InputActions.MOVE_LEFT)
	var fireball: Spell = player.casting.spells[0]
	t.check("arrows light up as they are entered", CastDisplay.progress_of(fireball, player.casting.tokens) == 1, CastDisplay.progress_of(fireball, player.casting.tokens))
	await t.tap(InputActions.MOVE_RIGHT)
	t.check("one after the other", CastDisplay.progress_of(fireball, player.casting.tokens) == 2, "")
	await t.tap(InputActions.MOVE_RIGHT)
	t.check("a wrong one starts anew", CastDisplay.progress_of(fireball, player.casting.tokens) == 0, CastDisplay.progress_of(fireball, player.casting.tokens))
	for key: StringName in [InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT, InputActions.MOVE_LEFT]:
		await t.tap(key)
	t.check("what would be cast is known", CastDisplay.progress_of(fireball, player.casting.tokens) == 3 and player.casting.current_match() == fireball, "")
	t.input.cast = false
	await t.step(15)
	t.check("then it slides away and names what was cast", display.openness == 0.0 and display._spell_name == "Fireball", [display.openness, display._spell_name])
	player.combat.clear_primed()
	items.clear()


# --- Helpers ---

func _make(id: String, count: int, rank: int = 0) -> ItemInstance:
	var item: ItemInstance = ItemInstance.create(ItemTests.load_item(id), tiers[rank])
	item.count = count
	return item


func _give(id: String, count: int, rank: int = 0) -> ItemInstance:
	var item: ItemInstance = _make(id, count, rank)
	inventory.pick_up(item)
	return item


func _count() -> int:
	var total: int = 0
	for item: ItemInstance in inventory.bag.items() + inventory.equipment.items():
		total += item.count
	return total


func _use(index: int) -> void:
	t.input.use = [index]
	await t.step(2)
	t.input.use = []
	await t.step(1)

class_name Round15Tests
extends RefCounted
## Pace of weapons, oozes that stayed with a new class, saved characters and their slots.

const SPOT: Vector3 = Vector3(-30.0, 0.05, 46.0)

var t: TestRunner
var items: ItemTests
var player: Player
var slots: CharacterSlots
var select: ClassSelect


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player
	slots = player.get_parent().get_node("CharacterSlots") as CharacterSlots
	select = player.get_parent().get_node("ClassSelect") as ClassSelect


func run() -> void:
	await _test_pace()
	_test_pace_keeps_damage()
	await _test_pace_in_pairs()
	_test_pace_card()
	await _test_new_class_forgets()
	await _test_round_trip()
	_test_hostile_save()
	_test_slot_file()
	await _test_slots_screen()
	await _test_gone_from_slot()
	_test_slot_layout()
	TestRunner.clear_saves()
	slots.active = -1
	slots.visible = false
	ClassSelect.set_controls(player, null, true)
	player.queue_class(&"rogue")
	await t.step(2)


# --- Pace ---

func _test_pace() -> void:
	player.queue_class(&"rogue")
	await t.place(SPOT)
	items.clear()
	var speed: float = player.stats.total_attack_speed()
	var ticks: Dictionary[WeaponData.Pace, int] = {}
	for pace: WeaponData.Pace in WeaponData.PACE_RATES:
		ticks[pace] = await _attack_ticks(_paced("short_sword", pace))
	var fits: bool = true
	for pace: WeaponData.Pace in ticks:
		fits = fits and absf(ticks[pace] - 60.0 / (WeaponData.PACE_RATES[pace] * speed)) <= 2.0
	t.check("a weapon makes as many attacks per second as its pace says", fits and ticks[WeaponData.Pace.SLUGGISH] > 100, ticks)
	var dagger: ItemInstance = _paced("dagger", WeaponData.Pace.SLOW)
	var data: WeaponData = dagger.data as WeaponData
	t.check("its special attack slows down as much", is_equal_approx(data.pace_factor(), data.primary.duration()), data.pace_factor())
	t.check("punches and attacks of specials run as they are", CombatController.pace_of(null) == 1.0 and CombatController.pace_of(ItemInstance.create(ItemTests.load_item("pact"))) == 1.0, "")
	items.clear()


## Each weapon got a pace; its hits changed so that it deals what it did per second before.
func _test_pace_keeps_damage() -> void:
	var before: Dictionary[String, float] = {
		"dagger": 8.0 / 0.26, "short_sword": 14.0 / 0.44, "staff": 14.0 / 0.67, "twig_bow": 15.0 / 0.58,
		"crossbow": 22.0 / 0.70, "kicking_crossbow": 16.0 / 0.70, "flintlock": 30.0 / 1.01, "blunderbuss": 7.0 / 1.38, "maul": 24.0 / 0.90,
	}
	var wanted: Dictionary[String, WeaponData.Pace] = {
		"dagger": WeaponData.Pace.VERY_FAST, "short_sword": WeaponData.Pace.NORMAL, "staff": WeaponData.Pace.SLOW,
		"twig_bow": WeaponData.Pace.NORMAL, "crossbow": WeaponData.Pace.SLOW, "kicking_crossbow": WeaponData.Pace.SLOW,
		"flintlock": WeaponData.Pace.SLOW, "blunderbuss": WeaponData.Pace.SLUGGISH, "maul": WeaponData.Pace.SLOW,
	}
	var wrong: Array[String] = []
	for id: String in before:
		var weapon: WeaponData = ItemTests.load_item(id) as WeaponData
		var per_second: float = weapon.primary.total_damage() * WeaponData.PACE_RATES[weapon.pace]
		# Round 18 halved the base damage of every weapon.
		if weapon.pace != wanted[id] or absf(per_second - before[id] * 0.5) > before[id] * 0.002:
			wrong.append("%s: %s, %.2f instead of %.2f" % [id, WeaponData.PACE_NAMES[weapon.pace], per_second, before[id] * 0.5])
	t.check("every weapon has its pace and deals half its old base damage per second", wrong.is_empty(), wrong)


func _test_pace_in_pairs() -> void:
	items.clear()
	_hold_in(_paced("dagger", WeaponData.Pace.FAST), Equipment.Slot.WEAPON_RIGHT)
	_hold_in(_paced("short_sword", WeaponData.Pace.NORMAL), Equipment.Slot.WEAPON_LEFT)
	await t.step(2)
	var starts: Array[int] = []
	var hands: Array[int] = []
	var listen: Callable = func(hand: CombatController.Hand, _attack: AttackData) -> void:
		starts.append(player.tick)
		hands.append(hand)
	player.combat.attack_started.connect(listen)
	t.input.attack = true
	await t.step(120)
	t.input.attack = false
	await t.step(40)
	player.combat.attack_started.disconnect(listen)
	var speed: float = player.stats.total_attack_speed()
	var dagger: float = 60.0 / (WeaponData.PACE_RATES[WeaponData.Pace.FAST] * speed)
	var sword: float = 60.0 / (WeaponData.PACE_RATES[WeaponData.Pace.NORMAL] * speed)
	var each_own: bool = starts.size() >= 4
	for i: int in starts.size() - 1:
		var hand_wants: float = dagger if hands[i] == CombatController.Hand.RIGHT else sword
		each_own = each_own and hands[i] != hands[i + 1] and absf(starts[i + 1] - starts[i] - hand_wants) <= 2.0
	t.check("with two weapons each hand swings at its own pace", each_own, [hands, starts, dagger, sword])
	items.clear()


func _test_pace_card() -> void:
	var card: ItemCard = ItemCard.of(_paced("short_sword", WeaponData.Pace.SLOW), player)
	var expected: float = player.stats.total_attack_speed() * WeaponData.PACE_RATES[WeaponData.Pace.SLOW]
	t.check("the card shows attacks per second and names the pace", card.row("Attacks per second").value == "%.1f" % expected and card.row("Pace").value == "Slow", [card.row("Attacks per second").value, card.row("Pace").value])


# --- A new class is a new character ---

func _test_new_class_forgets() -> void:
	player.queue_class(&"rogue")
	await t.step(2)
	player.attributes.eat_ooze(AttributeValues.Kind.LUCK)
	player.records.dealt(30.0)
	player.refresh_stats()
	t.check("an ooze was eaten", player.attributes.oozes.luck == 1.0, player.attributes.oozes.luck)
	player.queue_class(&"knight")
	await t.step(2)
	t.check("another class starts without the oozes", player.attributes.oozes.sum() == 0.0 and player.attributes.total.luck == player.attributes.own.luck + player.attributes.gear.luck, player.attributes.oozes.sum())
	t.check("and without records", player.records.damage_dealt == 0.0, player.records.damage_dealt)


# --- Saved characters ---

func _test_round_trip() -> void:
	player.queue_class(&"wizard")
	await t.place(SPOT)
	player.progression.queue_level(9)
	await t.step(2)
	player.progression.add_xp(40.0)
	player.attributes.eat_ooze(AttributeValues.Kind.VISCOSITY)
	player.attributes.eat_ooze(AttributeValues.Kind.VISCOSITY)
	player.attributes.eat_ooze(AttributeValues.Kind.LUCK)
	player.records.dealt(123.5)
	player.records.monsters_killed = 4
	player.records.bosses_killed = 1
	player.records.distance_walked = 812.0
	var inventory: Inventory = player.inventory
	var jelly: ItemInstance = items.give("red_jelly", 2)
	jelly.count = 4
	inventory.apply(InventoryCommand.to_slot(jelly, Equipment.Slot.CONSUMABLE_2))
	var stone: ItemInstance = items.give("downhill_stone", 9)
	stone.pattern = 417
	stone.version = 1
	inventory.apply(InventoryCommand.to_slot(stone, Equipment.Slot.ACCESSORY_2))
	var cap: ItemInstance = items.give("mushroom_cap", 6)
	inventory.apply(InventoryCommand.to_bag(cap, Vector2i(5, 3)))
	player.refresh_stats()
	var xp: float = player.progression.xp
	var dexterity: float = player.attributes.total.dexterity
	var save: CharacterSave = CharacterSave.from_dict(JSON.parse_string(JSON.stringify(CharacterSave.dict_of(player))) as Dictionary)
	t.check("a character reads back from its text", save != null and save.character_class.id == &"wizard" and save.level == 9, "")
	player.queue_class(&"knight")
	await t.step(2)
	var respawns: Array[int] = [0]
	var listen: Callable = func() -> void: respawns[0] += 1
	player.respawned.connect(listen)
	player.queue_character(save)
	t.check("a saved character waits for the tick", player.character_class.id == &"knight", player.character_class.id)
	await t.step(2)
	player.respawned.disconnect(listen)
	t.check("it comes back with class, level and experience, at the spawn", player.character_class.id == &"wizard" and player.progression.level == 9 and is_equal_approx(player.progression.xp, xp) and respawns[0] == 1, [player.character_class.id, player.progression.level, player.progression.xp])
	t.check("with its oozes", player.attributes.oozes.viscosity == 2.0 and player.attributes.oozes.luck == 1.0 and is_equal_approx(player.attributes.total.dexterity, dexterity), player.attributes.oozes.sum())
	var records: Records = player.records
	t.check("and its records", records.damage_dealt == 123.5 and records.monsters_killed == 4 and records.bosses_killed == 1 and records.distance_walked == 812.0, records.damage_dealt)
	var worn: Equipment = player.inventory.equipment
	var focus_back: ItemInstance = worn.get_item(Equipment.Slot.SPECIAL)
	var scroll_back: ItemInstance = worn.get_item(Equipment.Slot.CONSUMABLE_1)
	t.check("the special and the scroll in the hotbar come back, and the spell is known", focus_back != null and focus_back.data.id == &"arcane_focus" and scroll_back != null and scroll_back.data.id == &"scroll_of_fireball" and player.casting.spells.size() == 1, player.casting.spells.size())
	var stone_back: ItemInstance = worn.get_item(Equipment.Slot.ACCESSORY_2)
	t.check("worn items keep slot, tier and skin", stone_back != null and stone_back.data.id == &"downhill_stone" and stone_back.quality == ItemQuality.all()[9] and stone_back.pattern == 417 and stone_back.version == 1 and worn.get_item(Equipment.Slot.WEAPON_RIGHT).data.id == &"staff", "")
	var jelly_back: ItemInstance = worn.get_item(Equipment.Slot.CONSUMABLE_2)
	var spares: Array[ItemInstance] = player.inventory.bag.items().filter(func(item: ItemInstance) -> bool: return item.data.id == &"red_jelly" and item.quality == ItemQuality.all()[2] and item.count == 1)
	t.check("an old stack comes back as single ones of its size, the rest in the bag", jelly_back != null and jelly_back.count == 1 and jelly_back.quality == ItemQuality.all()[2] and spares.size() == 3, [jelly_back.count if jelly_back != null else -1, spares.size()])
	var cap_back: ItemInstance = player.inventory.bag.item_at(Vector2i(5, 3))
	t.check("the bag keeps where things lie", cap_back != null and cap_back.data.id == &"mushroom_cap" and player.inventory.bag.cell_of(cap_back) == Vector2i(5, 3) and player.inventory.bag.items().size() == 4, player.inventory.bag.items().size())


func _test_hostile_save() -> void:
	t.check("an unknown class cannot be read", CharacterSave.from_dict({}) == null and CharacterSave.from_dict({"class": "dragon"}) == null, "")
	var save: CharacterSave = CharacterSave.from_dict({
		"class": "rogue",
		"level": "high",
		"xp": INF,
		"oozes": {"dexterity": 9999, "luck": -5, "might": 2.7},
		"records": {"damage_dealt": -10, "monsters_killed": 1e30},
		"worn": {
			"hat": {"id": "../../project", "tier": 0},
			"weapon_right": {"id": "dagger", "tier": 99, "count": 50},
			"consumable_1": {"id": "red_jelly", "tier": 0, "count": 99},
			"special": {"id": "wizards_tome", "written": [{"id": "scroll_of_frost"}, {"id": "scroll_of_frost"}, {"id": "dagger"}, {"id": "scroll_of_sparks", "written": [{"id": "scroll_of_fireball"}]}]},
			"armor": "not an item",
		},
		"bag": [{"cell": [1, 1], "item": {"id": "leaf_pin"}}, {"item": {"id": "brass_bell"}}, 7, {"cell": "x", "item": {"id": "nothing_here"}}],
	})
	t.check("bad numbers become safe ones", save.level == 1 and save.xp == 0.0 and save.damage_dealt == 0.0 and save.monsters_killed == 1000000000, [save.level, save.xp, save.monsters_killed])
	t.check("oozes stay within the class and whole", save.oozes.dexterity == 46.0 and save.oozes.luck == 0.0 and save.oozes.might == 2.0, [save.oozes.dexterity, save.oozes.luck, save.oozes.might])
	var dagger: ItemInstance = save.worn.get(Equipment.Slot.WEAPON_RIGHT)
	var spares: int = save.bag.keys().filter(func(item: ItemInstance) -> bool: return item.data.id == &"red_jelly").size()
	var scrolls: Array[StringName] = []
	for item: ItemInstance in save.bag:
		if item.data.id.begins_with("scroll"):
			scrolls.append(item.data.id)
	t.check("unknown items and paths are left out", not save.worn.has(Equipment.Slot.HAT) and not save.worn.has(Equipment.Slot.ARMOR) and save.bag.size() - spares - scrolls.size() == 2, [save.worn.keys(), save.bag.size()])
	t.check("tiers and counts are kept within bounds", dagger.quality == ItemQuality.all().back() and dagger.count == 1 and (save.worn.get(Equipment.Slot.CONSUMABLE_1) as ItemInstance).count == 1, [dagger.count])
	t.check("a stack of 99 comes back as no more single ones than a stack held", spares == ConsumableData.OLD_STACK - 1, spares)
	t.check("an old tome is gone, its scrolls are in the bag: only scrolls, as many as its pages, nothing nested", not save.worn.has(Equipment.Slot.SPECIAL) and scrolls == [&"scroll_of_frost", &"scroll_of_frost", &"scroll_of_sparks"], scrolls)
	var without_cell: Array[Vector2i] = []
	without_cell.assign(save.bag.values())
	t.check("a bag item without a cell goes anywhere", InventoryGrid.NO_CELL in without_cell and Vector2i(1, 1) in without_cell, without_cell)


func _test_slot_file() -> void:
	var path: String = TestRunner.SAVE_FILE
	TestRunner.clear_saves()
	t.check("without a file every slot is empty", SaveSlots.read(path) == [null, null, null], SaveSlots.read(path))
	SaveSlots.write(path, 1, {"class": "knight"})
	SaveSlots.write(path, 2, {"class": "dragon"})
	var read: Array = SaveSlots.read(path)
	t.check("a slot is written, the others stay, readable or not", read[0] == null and (read[1] as Dictionary)["class"] == "knight" and (read[2] as Dictionary)["class"] == "dragon", read)
	t.check("nothing half written is left beside it", not FileAccess.file_exists(path + ".tmp"), "")
	SaveSlots.write(path, 1, null)
	t.check("null empties a slot", SaveSlots.read(path)[1] == null and SaveSlots.read(path)[2] != null, "")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{ not json")
	file.close()
	t.check("a broken file reads as empty and is kept beside", SaveSlots.read(path) == [null, null, null] and FileAccess.file_exists(path + ".broken") and not FileAccess.file_exists(path), "")
	TestRunner.clear_saves()


func _test_slots_screen() -> void:
	var path: String = TestRunner.SAVE_FILE
	var cards: ClassCards = select.get_node("Cards") as ClassCards
	TestRunner.clear_saves()
	slots.active = -1
	slots.open()
	t.check("the slots open empty", slots.visible and slots.saves.size() == SaveSlots.COUNT and slots.saves.all(func(save: CharacterSave) -> bool: return save == null), "")
	slots.choose(0)
	t.check("an empty slot asks for a class", select.visible and not slots.visible, "")
	select._unhandled_input(_action(&"ui_cancel"))
	t.check("Escape there goes back to the slots", not select.visible and slots.visible and slots.active == -1, "")
	slots.choose(0)
	cards.chosen.emit(&"brute")
	await t.step(2)
	t.check("the new character is played and saved at once", not select.visible and player.character_class.id == &"brute" and slots.active == 0 and (SaveSlots.read(path)[0] as Dictionary)["class"] == "brute", SaveSlots.read(path))
	slots.open()
	slots.choose(1)
	cards.chosen.emit(&"knight")
	await t.step(2)
	player.progression.queue_level(5)
	await t.step(2)
	slots.open()
	t.check("opening the slots saves the one being played", slots.saves[1] != null and slots.saves[1].level == 5 and slots.saves[0].character_class.id == &"brute", "")
	var respawns: Array[int] = [0]
	var listen: Callable = func() -> void: respawns[0] += 1
	player.respawned.connect(listen)
	slots.choose(1)
	await t.step(2)
	t.check("choosing the one being played just goes back", not slots.visible and respawns[0] == 0 and player.progression.level == 5, respawns[0])
	slots.open()
	slots.choose(0)
	await t.step(2)
	player.respawned.disconnect(listen)
	t.check("another one is played from its slot", player.character_class.id == &"brute" and slots.active == 0 and respawns[0] == 1, [player.character_class.id, slots.active])
	slots.open()
	slots.delete(1)
	t.check("Delete asks once more", slots.saves[1] != null, "")
	slots.delete(1)
	t.check("and then empties the slot", slots.saves[1] == null and SaveSlots.read(path)[1] == null and slots.active == 0, "")
	SaveSlots.write(path, 2, {"class": "dragon"})
	slots.open()
	slots.choose(2)
	t.check("a slot that cannot be read is not played or overwritten", slots.visible and not select.visible and SaveSlots.read(path)[2] != null, "")
	slots.delete(2)
	slots.delete(2)
	t.check("but can be deleted", SaveSlots.read(path)[2] == null, "")
	slots._unhandled_input(_action(&"ui_cancel"))
	var start: StartMenu = player.get_parent().get_node("StartMenu") as StartMenu
	t.check("Escape on the slots goes back to the title", start.visible and not slots.visible, "")
	start.visible = false
	ClassSelect.set_controls(player, null, true)


func _test_gone_from_slot() -> void:
	var path: String = TestRunner.SAVE_FILE
	slots.active = 0
	slots.save_current()
	player.stats.take_damage(100000.0)
	await t.step(2)
	t.check("the player is down", player.is_downed(), "")
	slots.save_current()
	t.check("while down the last save stays", SaveSlots.read(path)[0] != null and slots.active == 0, "")
	slots._leave()
	t.check("leaving while down ends the character", SaveSlots.read(path)[0] == null and slots.active == -1, "")
	player.queue_respawn()
	await t.step(2)
	slots.active = 0
	slots.save_current()
	player.queue_perish()
	await t.step(2)
	var over: GameOverScreen = player.get_parent().get_node("GameOver") as GameOverScreen
	t.check("a character gone for good empties its slot, and the game is over", SaveSlots.read(path)[0] == null and slots.active == -1 and over.visible and not slots.visible, "")
	over.visible = false
	ClassSelect.set_controls(player, null, true)


func _test_slot_layout() -> void:
	var cards: SlotCards = slots.get_node("Cards") as SlotCards
	var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(640.0, 360.0))
	var fits: bool = true
	for i: int in SaveSlots.COUNT:
		fits = fits and screen.encloses(cards.card_rect(i)) and cards.card_rect(i).encloses(cards.delete_rect(i))
		if i > 0:
			fits = fits and not cards.card_rect(i).intersects(cards.card_rect(i - 1))
	var gear: float = SlotCards.GEAR_SLOTS.size() * SlotCards.TILE
	t.check("three cards fit on the screen, with their gear and buttons", fits and gear <= SlotCards.CARD_SIZE.x - 8.0, cards.card_rect(0))


# --- Helpers ---

## A copy of a weapon with another pace, so the definition stays as it is.
func _paced(id: String, pace: WeaponData.Pace) -> ItemInstance:
	var data: WeaponData = ItemTests.load_item(id).duplicate() as WeaponData
	data.pace = pace
	return ItemInstance.create(data)


func _hold_in(item: ItemInstance, slot: Equipment.Slot) -> void:
	player.inventory.pick_up(item)
	player.inventory.apply(InventoryCommand.to_slot(item, slot))


## Ticks from a click until the attack is over, with the item in the right hand.
func _attack_ticks(item: ItemInstance) -> int:
	items.clear()
	_hold_in(item, Equipment.Slot.WEAPON_RIGHT)
	player.stats.reset()
	await t.step(2)
	t.input.attack = true
	await t.step(1)
	t.input.attack = false
	await t.step_until(func() -> bool: return player.combat.current != null, 5)
	var ticks: int = 0
	while player.combat.current != null and ticks < 400:
		await t.step(1)
		ticks += 1
	return ticks


func _action(action: StringName) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	return event

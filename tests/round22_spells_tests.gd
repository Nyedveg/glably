class_name Round22SpellsTests
extends RefCounted
## Round 22: tomes are gone. Scrolls are consumables cast from a hotbar of nine, used up by a cast unless
## Arcane Focus is worn; cantrips for every class are never used up; a spell's key only says how to cast
## it; old saves keep their scrolls.

const SPOT: Vector3 = Vector3(-8.0, 0.05, 40.0)
const CANTRIPS: Array[String] = ["mote", "salve", "feather"]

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
	_test_buttons()
	_test_slots()
	await _test_scroll_adds_command()
	await _test_scroll_used_up()
	await _test_arcane_focus()
	await _test_duplicates()
	await _test_cantrips()
	_test_cantrip_commands()
	await _test_key_notice()
	_test_no_bonuses()
	await _test_old_saves()
	await _test_slots_saved()
	_test_single_count()
	_test_cast_panel()
	items.clear()
	player.queue_class(&"rogue")
	await t.place(SPOT)
	items.clear()


# --- The hotbar of nine ---

func _test_buttons() -> void:
	var before: Array[StringName] = [
		&"jump", &"crouch", &"cast", &"move_left", &"move_right", &"move_up", &"move_down", &"attack", &"attack_alt",
		&"interact", &"trade", &"equip", &"use_1", &"use_2", &"use_3", &"use_4", &"use_5",
	]
	t.check("buttons 0 to 16 keep their bits", InputActions.BUTTONS.slice(0, 17) == before, InputActions.BUTTONS)
	t.check("use_6 to use_9 are appended", InputActions.BUTTONS.slice(17) == [&"use_6", &"use_7", &"use_8", &"use_9"] and InputActions.USE == InputActions.BUTTONS.slice(12), InputActions.USE)
	var keys: Array[int] = []
	for action: StringName in InputActions.USE:
		keys.append((InputMap.action_get_events(action)[0] as InputEventKey).physical_keycode)
	t.check("keys 1 to 9 use the slots", keys == [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9], keys)
	var settled: bool = InputActions.USE.all(func(action: StringName) -> bool: return action in GameSettings.REBINDABLE and GameSettings.ACTION_NAMES.has(action) and action in LocalInputSource.BLOCKABLE)
	t.check("each can be rebound and is blocked by menus", settled, "")


func _test_slots() -> void:
	var consumable: bool = Hotbar.SLOTS.all(func(slot: Equipment.Slot) -> bool: return Equipment.KIND_OF[slot] == ItemData.Kind.CONSUMABLE)
	t.check("the hotbar has nine slots, the new ones appended after the pet", Hotbar.SLOTS.size() == 9 and consumable and Equipment.Slot.CONSUMABLE_6 == Equipment.Slot.PET + 1 and Equipment.Slot.CONSUMABLE_9 == Equipment.Slot.PET + 4, Hotbar.SLOTS)


# --- Scrolls ---

func _test_scroll_adds_command() -> void:
	player.queue_class(&"rogue")
	await t.place(SPOT)
	items.clear()
	items.wear("cloak")
	var scroll: ItemInstance = items.give("scroll_of_frost")
	t.check("a scroll in the bag teaches nothing", _names() == ["Vanish"], _names())
	inventory.apply(InventoryCommand.to_slot(scroll))
	t.check("in the hotbar any class casts it, after the special's moves", inventory.equipment.slot_of(scroll) == Equipment.Slot.CONSUMABLE_1 and _names() == ["Vanish", "Frostbolt"], _names())
	inventory.apply(InventoryCommand.to_slot(scroll, Equipment.Slot.CONSUMABLE_7))
	t.check("from the seventh slot too", inventory.equipment.slot_of(scroll) == Equipment.Slot.CONSUMABLE_7 and _names() == ["Vanish", "Frostbolt"], _names())
	inventory.apply(InventoryCommand.to_bag(scroll))
	t.check("taken out it is forgotten", _names() == ["Vanish"], _names())
	items.clear()


func _test_scroll_used_up() -> void:
	items.clear()
	player.stats.reset()
	var scroll: ItemInstance = items.wear("scroll_of_frost", InventoryCommand.ANY_SLOT, 6)
	await _cast(_spell("scroll_of_frost").command)
	t.check("a rogue's cast uses the scroll up", inventory.find(scroll.uid) == null and player.combat.primed != null and player.combat.primed_source == scroll, inventory.find(scroll.uid))
	t.check("its spell is forgotten, and its tier still counts for what it primed", player.casting.spells.is_empty() and player.combat.primed_source.quality == tiers[6], _names())
	player.combat.clear_primed()
	var second: ItemInstance = items.wear("scroll_of_frost")
	player.stats.spend_gloop(player.stats.gloop - 1.0)
	await _cast(_spell("scroll_of_frost").command)
	t.check("without enough gloop nothing is used", inventory.find(second.uid) == second and player.combat.primed == null, player.stats.gloop)
	player.stats.reset()
	items.clear()


func _test_arcane_focus() -> void:
	player.queue_class(&"wizard")
	await t.place(SPOT)
	var focus: ItemInstance = inventory.equipment.get_item(Equipment.Slot.SPECIAL)
	var scroll: ItemInstance = inventory.equipment.get_item(Equipment.Slot.CONSUMABLE_1)
	await _cast(_spell("scroll_of_fireball").command)
	t.check("a wizard with Arcane Focus casts without using the scroll", focus.data.id == &"arcane_focus" and (focus.data as SpecialData).keeps_scrolls and inventory.equipment.get_item(Equipment.Slot.CONSUMABLE_1) == scroll and player.combat.primed != null, "")
	player.combat.clear_primed()
	player.stats.reset()
	inventory.apply(InventoryCommand.to_bag(focus))
	await _cast(_spell("scroll_of_fireball").command)
	t.check("without it the scroll goes", inventory.find(scroll.uid) == null and player.combat.primed != null, "")
	player.combat.clear_primed()
	player.stats.reset()
	items.clear()


func _test_duplicates() -> void:
	items.clear()
	var first: ItemInstance = items.wear("scroll_of_fireball", InventoryCommand.ANY_SLOT, 2)
	var second: ItemInstance = items.wear("scroll_of_fireball", InventoryCommand.ANY_SLOT, 9)
	t.check("two scrolls of a spell are listed once", _names() == ["Fireball"], _names())
	await _cast(_spell("scroll_of_fireball").command)
	t.check("the one in the first slot is cast and used", inventory.find(first.uid) == null and player.combat.primed_source == first and inventory.find(second.uid) == second and _names() == ["Fireball"], _names())
	player.combat.clear_primed()
	player.stats.reset()
	await _cast(_spell("scroll_of_fireball").command)
	t.check("then the other", inventory.find(second.uid) == null and player.combat.primed_source == second and _names().is_empty(), _names())
	player.combat.clear_primed()
	player.stats.reset()
	items.clear()


# --- Cantrips ---

func _test_cantrips() -> void:
	player.queue_class(&"rogue")
	await t.place(SPOT)
	items.clear()
	for id: String in CANTRIPS:
		var cantrip: ItemInstance = items.wear(id, InventoryCommand.ANY_SLOT, 13)
		var spell: Spell = _spell(id)
		player.stats.gloop_regen = 0.0
		player.stats.gloop = 100.0
		await _cast(spell.command)
		t.check("%s is cast by a rogue for a little gloop and kept" % id, inventory.equipment.slot_of(cantrip) >= 0 and absf(player.stats.gloop - (100.0 - spell.gloop_cost)) < 0.5 and spell.gloop_cost <= 10.0, player.stats.gloop)
		var card: ItemCard = ItemCard.of(cantrip, player)
		t.check("%s's card calls it a cantrip that is never used up" % id, card.kind_text == "Cantrip" and card.effect_lines.has("Cast from the hotbar. Never used up") and card.moves.size() == 1, card.kind_text)
	var mote: AttackData = (_spell("mote") as PrimeAttackSpell).attack
	t.check("Mote primes an arcane mote", player.combat.primed == mote and player.combat.primed_source.data.id == &"mote", player.combat.primed)
	var source: ItemInstance = ItemInstance.create(ItemTests.load_item("mote"), tiers[13])
	t.check("its damage grows with its tier", mote.projectile.damage_type == DamageType.Kind.ARCANE and player.combat.base_damage(mote, source) > player.combat.base_damage(mote, ItemInstance.create(source.data)), player.combat.base_damage(mote, source))
	t.check("Salve heals over time", player.statuses.has(&"salved"), "")
	var feather: Statuses.Running = null
	for entry: Statuses.Running in player.statuses.all():
		feather = entry if entry.status.id == &"feathered" else feather
	t.check("Feather slows the fall for longer at a higher tier", feather != null and is_equal_approx(feather.duration, feather.status.duration * tiers[13].share_multiplier) and player.statuses.fall_scale() < 1.0, feather.duration if feather != null else -1.0)
	player.combat.clear_primed()
	player.stats.reset()
	items.clear()


## Cantrips go with any special and any scroll, so no command may be the end of another.
func _test_cantrip_commands() -> void:
	var others: Array[Spell] = []
	var cantrips: Array[Spell] = []
	for file: String in DirAccess.get_files_at(ItemTests.ITEM_FOLDER):
		var data: ItemData = load(ItemTests.ITEM_FOLDER + file) as ItemData if file.ends_with(".tres") else null
		var consumable: ConsumableData = data as ConsumableData
		if data is SpecialData:
			others.append_array((data as SpecialData).moves)
		elif consumable != null and consumable.spell != null:
			if consumable.keeps:
				cantrips.append(consumable.spell)
			else:
				others.append(consumable.spell)
			t.check("%s is for every class" % data.id, data.classes.is_empty() and data.bonuses == null and data.secondary == null and data.tertiary == null, data.classes)
	var clashes: Array[String] = []
	for cantrip: Spell in cantrips:
		for other: Spell in others + cantrips:
			if other != cantrip and (_ends_with(cantrip.command, other.command) or _ends_with(other.command, cantrip.command)):
				clashes.append("%s / %s" % [cantrip.display_name, other.display_name])
	t.check("three cantrips, whose commands neither equal nor end another's", cantrips.size() == 3 and clashes.is_empty(), clashes)


# --- The key of a spell ---

func _test_key_notice() -> void:
	items.clear()
	player.stats.reset()
	var notice: NoticeLabel = player.get_parent().get_node("Hud/Notice") as NoticeLabel
	var scroll: ItemInstance = items.wear("scroll_of_frost")
	var notices: Array[String] = []
	var listen: Callable = func(text: String) -> void: notices.append(text)
	inventory.message.connect(listen)
	t.input.use = [0]
	await t.step(2)
	t.input.use = []
	await t.step(1)
	t.check("a scroll's key casts and uses nothing", inventory.equipment.get_item(Equipment.Slot.CONSUMABLE_1) == scroll and player.combat.primed == null and player.hotbar.wait_left == 0.0 and player.stats.gloop == player.stats.total_max_gloop(), "")
	t.check("it says to hold the cast key, drawn as its key", notices == [Hotbar.CAST_HINT] and notice._key == InputActions.CAST and notice.text.is_empty() and notice._before == "Hold " and notice._after == " to cast this spell", [notices, notice._key])
	player.queue_command(InventoryCommand.use(scroll))
	await t.step(2)
	t.check("so does using it from the menu", notices.size() == 2 and inventory.find(scroll.uid) == scroll, notices)
	player.hotbar.wait_left = 0.5
	player.queue_command(InventoryCommand.use(scroll))
	await t.step(2)
	t.check("also while the hotbar waits after a jelly", notices.size() == 3 and inventory.find(scroll.uid) == scroll, notices)
	player.hotbar.reset()
	inventory.message.disconnect(listen)
	notice.notify("Bag is full")
	t.check("plain notices stay plain text", notice.text == "Bag is full" and notice._key.is_empty(), notice.text)
	items.clear()


func _test_no_bonuses() -> void:
	items.clear()
	var scroll: ItemInstance = items.wear("scroll_of_fireball", InventoryCommand.ANY_SLOT, 13)
	items.wear("mote", InventoryCommand.ANY_SLOT, 13)
	t.check("scrolls and cantrips in the hotbar add no stats", inventory.total_bonuses().describe().is_empty(), inventory.total_bonuses().describe())
	var jelly: ItemInstance = ItemInstance.create(ItemTests.load_item("red_jelly"), tiers[13])
	t.check("they keep their tier: a mark, and no size in the name", scroll.has_tier() and scroll.title() == "Scroll of Fireball" and not jelly.has_tier() and jelly.title().begins_with("Pure"), scroll.title())
	items.clear()


# --- Saves ---

func _test_old_saves() -> void:
	var save: CharacterSave = CharacterSave.from_dict({
		"class": "wizard",
		"worn": {"special": {"id": "scroll_of_sparks", "tier": 5}, "weapon_right": {"id": "staff"}},
		"bag": [{"cell": [0, 0], "item": {"id": "wizards_tome", "tier": 3, "written": [{"id": "scroll_of_fireball", "tier": 2}, {"id": "scroll_of_frost", "tier": 7}]}}],
	})
	var found: Dictionary[StringName, int] = {}
	for item: ItemInstance in save.bag:
		found[item.data.id] = item.quality.rank
	t.check("an old tome comes back as its scrolls, with their tiers, and is left out", found.get(&"scroll_of_fireball") == 2 and found.get(&"scroll_of_frost") == 7 and not found.has(&"wizards_tome"), found)
	t.check("a scroll once worn as a special goes into the bag", not save.worn.has(Equipment.Slot.SPECIAL) and found.get(&"scroll_of_sparks") == 5 and save.worn.has(Equipment.Slot.WEAPON_RIGHT), save.worn.keys())
	player.queue_character(save)
	await t.step(2)
	t.check("played, they lie in the bag and are not cast from there", inventory.bag.items().size() == 3 and player.casting.spells.is_empty(), inventory.bag.items().size())
	var crowded: Array = []
	for y: int in 5:
		for x: int in 8:
			crowded.append({"cell": [x, y], "item": {"id": "leaf_pin"}})
	crowded.append({"item": {"id": "wizards_tome", "written": [{"id": "scroll_of_frost"}]}})
	player.queue_character(CharacterSave.from_dict({"class": "rogue", "bag": crowded}))
	await t.step(2)
	var on_ground: bool = false
	for node: Node in t.get_tree().get_nodes_in_group(WorldItem.GROUP):
		on_ground = on_ground or (node as WorldItem).item.data.id == &"scroll_of_frost"
	t.check("with a full bag the scroll lands at the feet, as old stacks do", inventory.bag.items().size() == 40 and on_ground, inventory.bag.items().size())
	items.clear()


func _test_slots_saved() -> void:
	player.queue_class(&"rogue")
	await t.place(SPOT)
	items.clear()
	var placed: Dictionary[Equipment.Slot, ItemInstance] = {}
	var ids: Array[String] = ["mote", "salve", "feather", "red_jelly"]
	for i: int in ids.size():
		placed[Hotbar.SLOTS[5 + i]] = items.wear(ids[i], Hotbar.SLOTS[5 + i], 3 + i)
	var text: String = JSON.stringify(CharacterSave.dict_of(player))
	var save: CharacterSave = CharacterSave.from_dict(JSON.parse_string(text) as Dictionary)
	var kept: bool = true
	for slot: Equipment.Slot in placed:
		var back: ItemInstance = save.worn.get(slot)
		kept = kept and back != null and back.data == placed[slot].data and back.quality == placed[slot].quality
	t.check("slots 6 to 9 are written by name and read back, with their tiers", kept and text.contains("consumable_9"), save.worn.keys())
	player.queue_character(save)
	await t.step(2)
	t.check("played, their cantrips are known", _names() == ["Mote", "Salve", "Feather"], _names())
	items.clear()


# --- On the screen ---

func _test_single_count() -> void:
	var jelly: ItemInstance = ItemInstance.create(ItemTests.load_item("red_jelly"))
	t.check("a single jelly shows no count in the hotbar", SlotBar.count_text(jelly).is_empty(), SlotBar.count_text(jelly))
	jelly.count = 2
	t.check("more than one would", SlotBar.count_text(jelly) == "2", SlotBar.count_text(jelly))


func _test_cast_panel() -> void:
	var display: CastDisplay = player.get_parent().get_node("Hud/CastDisplay") as CastDisplay
	var many: SpecialData = ItemTests.load_item("chalice").duplicate() as SpecialData
	many.moves = []
	for file: String in DirAccess.get_files_at("res://resources/spells/"):
		many.moves.append(load("res://resources/spells/" + file) as Spell)
	var equipment: Equipment = Equipment.new()
	equipment.put(Equipment.Slot.SPECIAL, ItemInstance.create(many))
	player.casting.learn(equipment)
	t.check("the casting panel fits twelve spells on the screen", player.casting.spells.size() == 12 and Rect2(Vector2.ZERO, display.size).encloses(display.panel_rect()) and display.panel_rect().size.y >= CastDisplay.LINE * 12.0, display.panel_rect())
	player.casting.learn(inventory.equipment)


# --- Helpers ---

func _names() -> Array[String]:
	var names: Array[String] = []
	for spell: Spell in player.casting.spells:
		names.append(spell.display_name)
	return names


func _spell(id: String) -> Spell:
	return (ItemTests.load_item(id) as ConsumableData).spell


static func _ends_with(sequence: Array[StringName], end: Array[StringName]) -> bool:
	return end.size() <= sequence.size() and sequence.slice(sequence.size() - end.size()) == end


func _cast(command: Array[StringName]) -> void:
	t.input.cast = true
	await t.step(2)
	for key: StringName in command:
		await t.tap(key)
	t.input.cast = false
	await t.step(2)

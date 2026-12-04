class_name CardTests
extends RefCounted
## The pixel font, stat icons, item cards, tiles, and panels in the world.

const SPOT: Vector3 = Vector3(-26.0, 0.05, 34.0)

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
	await t.place(SPOT)
	items.clear()
	_test_font()
	_test_icons()
	_test_keys()
	_test_every_card()
	await _test_weapon_cards()
	_test_special_card()
	_test_shield_card()
	_test_artifact_card()
	_test_any_level()
	await _test_tiles()
	await _test_cards_on_screen()
	await _test_item_panel()
	await _test_panel_place()
	items.clear()
	await t.step(2)


# --- Drawing ---

func _test_font() -> void:
	var font: FontFile = PixelFont.font()
	t.check("the font is made once", PixelFont.font() == font, "")
	var missing: String = ""
	for code: int in range(33, 127):
		if not font.has_char(code):
			missing += String.chr(code)
	t.check("it has every letter", missing.is_empty(), missing)
	var bad: String = ""
	for letter: String in PixelFont.GLYPHS:
		var rows: PackedStringArray = PixelFont.GLYPHS[letter].split("|")
		for row: String in rows:
			if row.length() != rows[0].length() or rows.size() < PixelFont.ASCENT or rows.size() > PixelFont.ASCENT + PixelFont.DESCENT:
				bad += letter
	t.check("every glyph is a block", bad.is_empty(), bad)
	t.check("also with a line around it", font.get_texture_count(0, Vector2i(PixelFont.SIZE, 1)) == 1 and font.get_texture_count(0, Vector2i(PixelFont.SIZE, 0)) == 1, font.get_texture_count(0, Vector2i(PixelFont.SIZE, 1)))
	t.check("widths add up", PixelFont.width_of("ab") == 10.0 and PixelFont.width_of("a b") == 13.0, [PixelFont.width_of("ab"), PixelFont.width_of("a b")])
	t.check("large text is twice as large", PixelFont.width_of("ab", 16) == 20.0, PixelFont.width_of("ab", 16))
	t.check("sizes in between are not blurred", PixelFont.width_of("ab", 11) == 10.0, PixelFont.width_of("ab", 11))
	var lines: PackedStringArray = PixelFont.wrap("one two three four five six", 60.0)
	var fits: bool = true
	for line: String in lines:
		fits = fits and PixelFont.width_of(line) <= 60.0
	t.check("text is broken into lines", lines.size() > 1 and fits and " ".join(lines) == "one two three four five six", lines)
	t.check("short text is not", PixelFont.wrap("one", 60.0) == PackedStringArray(["one"]), PixelFont.wrap("one", 60.0))
	t.check("new lines are kept", PixelFont.wrap("one\ntwo", 60.0).size() == 2, PixelFont.wrap("one\ntwo", 60.0))


func _test_icons() -> void:
	var bad: Array[StringName] = []
	for icon: StringName in StatIcon.SHAPES:
		var rows: PackedStringArray = StatIcon.SHAPES[icon].split("|")
		for row: String in rows:
			if rows.size() != StatIcon.PIXELS or row.length() != StatIcon.PIXELS:
				bad.append(icon)
	t.check("icons are seven pixels wide and high", bad.is_empty(), bad)
	var missing: Array[StringName] = []
	for field: StringName in StatBonuses.LABELS:
		if not StatIcon.SHAPES.has(field) or not StatIcon.COLORS.has(field) or not StatBonuses.NAMES.has(field):
			missing.append(field)
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		if not StatIcon.SHAPES.has(StatIcon.of_attribute(kind)):
			missing.append(StatIcon.of_attribute(kind))
	for type: DamageType.Kind in DamageType.NAMES:
		if not StatIcon.SHAPES.has(StatIcon.of_damage(type)):
			missing.append(StatIcon.of_damage(type))
	for kind: ItemData.Kind in ItemData.ALLOWED_SIZES:
		if not StatIcon.SHAPES.has(StatIcon.OF_KIND[kind]):
			missing.append(StatIcon.OF_KIND[kind])
	t.check("everything has an icon", missing.is_empty(), missing)
	var seen: Dictionary[String, StringName] = {}
	var doubles: Array[StringName] = []
	for field: StringName in StatBonuses.LABELS:
		var shape: String = StatIcon.SHAPES[field]
		if seen.has(shape):
			doubles.append(field)
		seen[shape] = field
	t.check("every stat its own", doubles.is_empty(), doubles)


func _test_keys() -> void:
	t.check("keys show what they are bound to", CommandArrows.key_name(InputActions.INTERACT) == "E" and CommandArrows.key_name(InputActions.TRADE) == "T", [CommandArrows.key_name(InputActions.INTERACT), CommandArrows.key_name(InputActions.TRADE)])
	var before: Array[InputEvent] = InputMap.action_get_events(InputActions.INTERACT)
	InputMap.action_erase_events(InputActions.INTERACT)
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = KEY_F
	InputMap.action_add_event(InputActions.INTERACT, event)
	t.check("also after rebinding", CommandArrows.key_name(InputActions.INTERACT) == "F", CommandArrows.key_name(InputActions.INTERACT))
	InputMap.action_erase_events(InputActions.INTERACT)
	for old: InputEvent in before:
		InputMap.action_add_event(InputActions.INTERACT, old)
	t.check("trade has its own gamepad button", (InputMap.action_get_events(InputActions.TRADE)[1] as InputEventJoypadButton).button_index == JOY_BUTTON_Y, "")
	t.check("the buttons keep their order", InputActions.BUTTONS.find(InputActions.INTERACT) == 9 and InputActions.BUTTONS.find(InputActions.TRADE) == 10 and InputActions.BUTTONS.find(InputActions.EQUIP) == 11 and InputActions.BUTTONS.slice(12) == InputActions.USE, InputActions.BUTTONS)
	t.check("trading is off in menus", InputActions.TRADE in LocalInputSource.BLOCKABLE and InputActions.TRADE not in InputActions.TOKENS, "")


# --- Cards ---

func _test_every_card() -> void:
	items.clear()
	for file: String in DirAccess.get_files_at(ItemTests.ITEM_FOLDER):
		if not file.ends_with(".tres"):
			continue
		var data: ItemData = load(ItemTests.ITEM_FOLDER + file) as ItemData
		for rank: int in [0, 13]:
			var item: ItemInstance = ItemInstance.create(data, tiers[rank])
			var card: ItemCard = ItemCard.of(item, t.player)
			var problems: Array[String] = _problems(card)
			if not problems.is_empty():
				t.check("%s %s fits its card" % [data.id, tiers[rank].label], false, problems)
			if rank == 13:
				t.check("%s: the card is complete" % data.id, _is_complete(card), [card.rows.size(), card.moves.size()])
				t.check("%s: and fits beside it on the ground" % data.id, ItemCardView.compact_height_of(card) + ItemPrompt.KEYS_HEIGHT < 300.0, ItemCardView.compact_height_of(card))
				t.check("%s: and fits the screen" % data.id, ItemCardView.height_of(card) < 360.0 - ItemCardView.TAB_HEIGHT - 4.0, ItemCardView.height_of(card))


## Everything the item gives is on its card.
func _is_complete(card: ItemCard) -> bool:
	var bonuses: StatBonuses = card.item.bonuses()
	var wanted: int = 0
	var written: int = 0
	if bonuses != null:
		for field: StringName in StatBonuses.LABELS:
			# Downsides (the Budget Phylactery's) are shown with a minus; effects are written out.
			if field in StatBonuses.WRITTEN:
				written += 1 if bonuses.value_of(field) > 0.0 else 0
			else:
				wanted += 1 if bonuses.value_of(field) > 0.0 else 0
		for kind: AttributeValues.Kind in AttributeValues.NAMES:
			wanted += 0 if is_zero_approx(bonuses.attribute(kind)) else 1
	var shown: int = 0
	for row: ItemCard.Row in card.rows:
		shown += 1 if row.value.begins_with("+") else 0
	var has_effect: bool = card.effect_lines.size() == written + (0 if card.item.data.effect == null else card.item.data.effect.describe(card.item.quality, null).size())
	var has_moves: bool = not (card.item.data is WeaponData or card.item.data is SpecialData) or not card.moves.is_empty()
	# Buffs of specials and consumables are lines with a plus as well.
	var gives_more: bool = card.item.data is SpecialData or card.item.data is ConsumableData
	has_effect = has_effect or card.item.data is SpecialData or (card.item.data is ConsumableData and (card.item.data as ConsumableData).spell != null)
	has_moves = has_moves or (card.item.data is SpecialData and (card.item.data as SpecialData).keeps_scrolls) or card.item.data.effect != null
	return (shown == wanted or (gives_more and shown >= wanted)) and has_effect and has_moves and not card.kind_text.is_empty()


## Texts that run into each other or out of the card.
func _problems(card: ItemCard) -> Array[String]:
	var result: Array[String] = []
	var inside: float = ItemCardView.WIDTH - ItemCardView.PADDING * 2.0
	for row: ItemCard.Row in card.rows:
		var room: float = inside - ItemCardView.CHANGE_WIDTH - 11.0
		var width: float = PixelFont.width_of(row.label) + 4.0 + PixelFont.width_of(row.value)
		if not row.note.is_empty():
			width += 5.0 + PixelFont.width_of(row.note)
		if width > room:
			result.append("%s %s is too long" % [row.label, row.value])
		if not row.change.is_empty() and PixelFont.width_of(row.change) + 10.0 > ItemCardView.CHANGE_WIDTH:
			result.append("%s: the change is too long" % row.label)
		if not StatIcon.SHAPES.has(row.icon):
			result.append("%s has no icon" % row.label)
	for move: ItemCard.Move in card.moves:
		var left: float = CommandArrows.width_of(move.buttons.size(), ItemCardView.ARROW_SIZE, ItemCardView.ARROW_GAP) + 4.0 + PixelFont.width_of(move.title)
		var value: float = PixelFont.width_of(move.value) + 11.0 if not move.value.is_empty() else 0.0
		if left + value > inside - ItemCardView.CHANGE_WIDTH:
			result.append("%s is too long" % move.title)
	return result


func _test_weapon_cards() -> void:
	items.clear()
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	t.player.queue_class(&"tank")
	await t.place(SPOT)
	items.clear()
	t.player.attributes.total = AttributeValues.new()
	t.player.attributes.total.might = 20.0
	var sword: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("short_sword")), t.player)
	t.check("damage, large", sword.row("Damage").value == "17" and sword.row("Damage").is_large and sword.row("Damage").note.is_empty() and sword.row("Damage").icon == &"physical", [sword.row("Damage").value, sword.row("Damage").note])
	var speed: float = t.player.stats.total_attack_speed() * WeaponData.PACE_RATES[WeaponData.Pace.NORMAL]
	t.check("how often it hits", sword.row("Attacks per second").value == "%.1f" % speed and sword.row("Pace").value == "Normal", sword.row("Attacks per second").value)
	var said: PackedStringArray = Round22InventoryTests.parts_of(sword)
	t.check("what it scales with, per point and added now", said == PackedStringArray(["Hardness ×0.11 (+0)", "Might ×0.45 (+9)"]) and sword.row("Per Might") == null, said)
	t.check("what the buttons do", sword.moves.size() == 2 and sword.moves[0].buttons == [InputActions.ATTACK] and sword.moves[0].title == "Swing" and sword.moves[0].gloop == 0.0, sword.moves.size())
	var special: ItemCard.Move = sword.moves[1]
	t.check("the special with its damage and cost", special.buttons == [InputActions.ATTACK_ALT] and special.title == "Spin slash" and special.value == "24" and special.gloop == 16.0, [special.title, special.value, special.gloop])
	t.check("which kind of weapon", sword.kind_text == "One-handed weapon", sword.kind_text)
	t.player.attributes.total.might = 0.0
	sword = ItemCard.of(ItemInstance.create(ItemTests.load_item("short_sword")), t.player)
	t.check("without attributes a plain number", sword.row("Damage").value == "8" and sword.row("Damage").note.is_empty(), [sword.row("Damage").value, sword.row("Damage").note])
	t.player.attributes.total.viscosity = 50.0
	var staff: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("staff")), t.player)
	t.check("magic weapons say what a shot costs", staff.moves[0].title == "Fire shot" and staff.moves[0].gloop == 9.0 and staff.row("Damage").icon == &"fire" and staff.kind_text == "Two-handed weapon", staff.moves[0].gloop)
	var titles: Array = staff.moves.map(func(move: ItemCard.Move) -> String: return move.title.strip_edges())
	var bonk: ItemCard.Move = staff.moves[titles.find("Bonk, no gloop")] if "Bonk, no gloop" in titles else null
	var zoom: ItemCard.Move = staff.moves[titles.find("Zoom")] if "Zoom" in titles else null
	t.check("and what happens without gloop", bonk != null and bonk.value == "3" and bonk.gloop == 0.0, titles)
	t.check("ranged weapons zoom", zoom != null and zoom.value.is_empty(), titles)
	t.check("and the Fire Staff says that it burns", "Burning" in titles, titles)
	var bow: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("crossbow")), t.player)
	t.check("others have no such line", bow.moves.size() == 2 and bow.moves[0].gloop == 0.0, bow.moves.size())
	t.player.refresh_stats()
	t.use_config(TestRunner.neutral_config())
	t.player.queue_class(&"assassin")
	await t.place(SPOT)
	items.clear()


func _test_special_card() -> void:
	inventory.character_class = &"caster"
	var scroll: ItemInstance = ItemInstance.create(ItemTests.load_item("scroll_of_fireball"), tiers[6])
	var card: ItemCard = ItemCard.of(scroll, t.player)
	var spell: ItemCard.Move = card.moves[0]
	t.check("spells show their command, damage and cost", spell.buttons == (ItemTests.load_item("scroll_of_fireball") as ConsumableData).spell.command and spell.title == "Fireball" and spell.gloop == 25.0 and spell.icon == &"fire" and spell.value == str(roundi(35.0 * tiers[6].multiplier)), [spell.title, spell.value, spell.gloop])
	t.check("scrolls are for everyone", card.class_text.is_empty() and card.is_usable and card.kind_text == "Scroll", card.class_text)
	card = ItemCard.of(ItemInstance.create(ItemTests.load_item("arcane_focus")), t.player)
	t.check("and who can use the others", card.class_text == "Caster" and card.is_usable, card.class_text)
	inventory.character_class = &"assassin"
	card = ItemCard.of(card.item, t.player)
	t.check("others see that they cannot", not card.is_usable and card.class_text == "Caster" and card.replaced.is_empty(), card.is_usable)
	t.check("most items are for everyone", ItemCard.of(ItemInstance.create(ItemTests.load_item("maul")), t.player).class_text.is_empty(), "")


func _test_shield_card() -> void:
	var card: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("shield")), t.player)
	t.check("a shield says what it covers and how long it is broken", card.kind_text == "Shield" and card.row("Covers").value == "180°" and card.row("Broken for").value == "4 s" and card.row("Bash").value == "15", [card.row("Covers").value, card.row("Broken for").value])
	t.check("and how to block and bash, which every class can", card.moves.size() == 2 and card.moves[0].title == "Block" and card.moves[0].buttons == [InputActions.ATTACK_ALT] and card.moves[1].title == "Shield bash", card.moves.size())


func _test_artifact_card() -> void:
	var card: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("baggy_skin"), tiers[6]), t.player)
	t.check("relics say what they do", card.kind_text == "Accessory, relic" and card.effect_lines.size() == 1 and "twice as far" in card.effect_lines[0], card.effect_lines)
	t.check("and give armor and a little reduction", card.row("Armor").value == "+20" and card.row("Damage reduction").value == "+1%", [card.row("Armor").value, card.row("Damage reduction").value])
	t.check("and their pattern", card.skin_text == "Hand-me-down, pattern 000", card.skin_text)
	t.check("set pieces say so", ItemCard.of(ItemInstance.create(ItemTests.load_item("cursed_finger")), t.player).kind_text == "Accessory, set piece", "")


func _test_any_level() -> void:
	t.player.progression.reset()
	var refused: Array[StringName] = []
	for file: String in DirAccess.get_files_at(ItemTests.ITEM_FOLDER):
		if not file.ends_with(".tres"):
			continue
		items.clear()
		var item: ItemInstance = ItemInstance.create(load(ItemTests.ITEM_FOLDER + file) as ItemData, tiers[13])
		inventory.pick_up(item)
		if not inventory.apply(InventoryCommand.to_slot(item)):
			refused.append(item.data.id)
	var for_others: Array[StringName] = []
	for file: String in DirAccess.get_files_at(ItemTests.ITEM_FOLDER):
		if file.ends_with(".tres") and not (load(ItemTests.ITEM_FOLDER + file) as ItemData).allows_class(&"assassin"):
			for_others.append((load(ItemTests.ITEM_FOLDER + file) as ItemData).id)
	t.check("at level 1 everything can be worn, unless it is for another class", refused == for_others and refused.size() == 13, refused)
	items.clear()


func _test_tiles() -> void:
	var chalice: ItemInstance = ItemInstance.create(ItemTests.load_item("chalice"), tiers[10])
	var sword: ItemInstance = ItemInstance.create(ItemTests.load_item("short_sword"), tiers[10])
	t.check("items for other classes are red", ItemTile.back_of(chalice, t.player, false) == ItemTile.BACK_UNUSABLE and ItemTile.back_of(chalice, t.player, true) == ItemTile.BACK_UNUSABLE, "")
	t.check("no others, whatever their tier", ItemTile.back_of(sword, t.player, false) == ItemTile.BACK and ItemTile.back_of(sword, t.player, true) == ItemTile.BACK_LIT, "")
	var screen: InventoryScreen = t.player.get_parent().get_node("InventoryScreen") as InventoryScreen
	var panel: InventoryPanel = screen.get_node("Panel") as InventoryPanel
	screen.set_open(true)
	await t.step(40)
	var menu: Rect2 = Rect2(panel.origin(), InventoryPanel.PANEL_SIZE)
	t.check("one panel at the right edge", is_equal_approx(menu.end.x, panel.size.x) and is_equal_approx(menu.size.x, 236.0), menu)
	t.check("the view of the character is in it", menu.encloses(panel.view_rect()), panel.view_rect())
	for slot: Equipment.Slot in Equipment.KIND_OF:
		var rect: Rect2 = panel.slot_rect(slot)
		if not Rect2(Vector2.ZERO, panel.size).encloses(rect):
			t.check("%s is on the screen" % slot, false, rect)
		if not menu.encloses(rect):
			t.check("every slot is in the panel", false, slot)
		if slot not in Hotbar.SLOTS and rect.end.y > AttributeGrid.TOP + menu.position.y:
			t.check("the equipment is above the attributes", false, slot)
		for other: Equipment.Slot in Equipment.KIND_OF:
			if other != slot and rect.intersects(panel.slot_rect(other)):
				t.check("slots do not overlap", false, [slot, other])
		if slot not in Hotbar.SLOTS and rect.intersects(panel.view_rect()):
			t.check("slots leave the character free", false, slot)
		for size: Vector2i in ItemData.ALLOWED_SIZES[Equipment.KIND_OF[slot]]:
			# A pet or a special is shown shrunk in its slot.
			if slot not in [Equipment.Slot.PET, Equipment.Slot.SPECIAL] and (rect.size.x < size.x * InventoryPanel.CELL or rect.size.y < size.y * InventoryPanel.CELL):
				t.check("every item fits its slot", false, [slot, size])
	var bag: Rect2 = Rect2(InventoryPanel.BAG_POSITION, Vector2(inventory.bag.size * InventoryPanel.CELL))
	t.check("the bag fits", Rect2(Vector2.ZERO, InventoryPanel.PANEL_SIZE).encloses(bag) and bag.end.y < InventoryPanel.HOTBAR_TOP, bag)
	screen.set_open(false)
	await t.step(30)


func _test_cards_on_screen() -> void:
	items.clear()
	var screen: InventoryScreen = t.player.get_parent().get_node("InventoryScreen") as InventoryScreen
	var panel: InventoryPanel = screen.get_node("Panel") as InventoryPanel
	var cards: ItemCards = screen.get_node("Cards") as ItemCards
	items.wear("mushroom_cap")
	var pan: ItemInstance = items.give("frying_pan")
	screen.set_open(true)
	await t.step(30)
	panel._mouse = Vector2(300.0, 5.0)
	t.check("nothing under the mouse, no card", panel.hovered_item() == null, "")
	panel._mouse = panel.origin() + InventoryPanel.BAG_POSITION + Vector2(inventory.bag.cell_of(pan)) * InventoryPanel.CELL + Vector2.ONE * 5.0
	t.check("an item under the mouse has one", panel.hovered_item() == pan, panel.hovered_item())
	await t.step(3)
	t.check("with the worn one", cards.card != null and cards.card.item == pan and cards._worn.size() == 1, cards._worn.size())
	var drawn: Array[int] = [0]
	var count: Callable = func() -> void: drawn[0] += 1
	cards.draw.connect(count)
	await t.step(20)
	t.check("which is only drawn when something changes", drawn[0] == 0, drawn[0])
	items.wear("dented_bucket")
	await t.step(3)
	t.check("like what is worn", drawn[0] > 0 and cards._worn[0].item.data.id == &"dented_bucket", drawn[0])
	items.wear("mushroom_cap")
	var artifact: ItemInstance = items.give("baggy_skin")
	panel._mouse = panel.origin() + InventoryPanel.BAG_POSITION + Vector2(inventory.bag.cell_of(artifact)) * InventoryPanel.CELL + Vector2.ONE * 5.0
	await t.step(5)
	drawn[0] = 0
	await t.step(60)
	t.check("or moves", drawn[0] >= 5 and drawn[0] <= 12, drawn[0])
	cards.draw.disconnect(count)
	var screen_rect: Rect2 = Rect2(Vector2.ZERO, cards.size)
	t.check("never off the screen", screen_rect.encloses(cards.card_rect()), cards.card_rect())
	t.check("left of the whole inventory, level with the item", cards.card_rect().end.x <= panel.free_width() and is_equal_approx(cards.card_rect().position.y, floorf(panel.hovered_rect().position.y)), [cards.card_rect(), panel.hovered_rect(), panel.free_width()])
	panel._mouse = panel.origin() + InventoryPanel.BAG_POSITION + Vector2(inventory.bag.cell_of(pan)) * InventoryPanel.CELL + Vector2.ONE * 5.0
	await t.step(2)
	t.check("what it replaces only while Shift is held", cards.can_compare() and cards.worn_rect() == Rect2() and not cards.is_comparing(), [cards.can_compare(), cards.worn_rect()])
	Input.action_press(InputActions.CAST)
	await t.step(2)
	var worn: Rect2 = cards.worn_rect()
	t.check("then beside it on the left, with the same top, on the screen", worn.size.x > 0.0 and worn.end.x <= cards.card_rect().position.x and is_equal_approx(worn.position.y, cards.card_rect().position.y) and screen_rect.encloses(worn), [worn, cards.card_rect()])
	t.check("never over the bag", not worn.intersects(Rect2(panel.origin(), InventoryPanel.PANEL_SIZE)), worn)
	Input.action_release(InputActions.CAST)
	await t.step(2)
	t.check("and gone when let go", cards.worn_rect() == Rect2(), cards.worn_rect())
	panel._start_drag()
	await t.step(2)
	t.check("no card while dragging", panel.is_dragging() and cards.card == null, cards.card)
	panel.cancel_drag()
	await t.step(2)
	t.check("back after it", cards.card != null and cards.card.item == pan, cards.card)
	panel._mouse = panel.origin() + InventoryPanel.BAG_POSITION + Vector2(inventory.bag.cell_of(artifact)) * InventoryPanel.CELL + Vector2.ONE * 5.0
	await t.step(2)
	var before: Rect2 = cards.card_rect()
	panel._mouse += Vector2(10.0, 8.0)
	await t.step(2)
	t.check("and they stay put while the mouse moves over the same item", panel.hovered_item() == artifact and cards.card_rect() == before, [cards.card_rect(), before])
	panel._mouse = panel.slot_rect(Equipment.Slot.HAT).get_center()
	t.check("so has a worn one", panel.hovered_item() == inventory.equipment.get_item(Equipment.Slot.HAT), panel.hovered_item())
	var covered: Array[Equipment.Slot] = []
	for slot: Equipment.Slot in InventoryPanel.RING_RECTS:
		panel._mouse = panel.slot_rect(slot).get_center()
		await t.step(1)
		if cards.card_rect().has_point(panel._mouse) or cards.worn_rect().has_point(panel._mouse):
			covered.append(slot)
	t.check("a card never covers what the mouse points at", covered.is_empty(), covered)
	panel._mouse = panel.slot_rect(Equipment.Slot.HAT).get_center()
	await t.step(1)
	t.check("a worn item's card stands in the free screen too", cards.card_rect().end.x <= panel.free_width() and not cards.can_compare(), cards.card_rect())
	screen.set_open(false)
	await t.step(30)
	items.clear()
	_test_upgrades(panel)


## Bag items get an arrow for what wearing them does to the gear score.
func _test_upgrades(panel: InventoryPanel) -> void:
	items.wear("mushroom_cap", InventoryCommand.ANY_SLOT, 6)
	var worse: ItemInstance = items.give("dented_bucket")
	var better: ItemInstance = items.give("dented_bucket", 12)
	var jelly: ItemInstance = items.give("red_jelly", 12)
	t.check("a hat that raises the gear score points up", ItemCard.upgrade_direction(better, t.player) == 1 and panel.upgrade_mark(better) == 1, "")
	t.check("one that lowers it points down", ItemCard.upgrade_direction(worse, t.player) == -1 and panel.upgrade_mark(worse) == -1, "")
	t.check("consumables have none", ItemCard.upgrade_direction(jelly, t.player) == 0, "")
	var worn: ItemInstance = inventory.equipment.get_item(Equipment.Slot.HAT)
	t.check("nor has what is worn", ItemCard.upgrade_direction(worn, t.player) == 0, "")
	items.clear()
	var leaf: ItemInstance = items.give("leaf_pin")
	t.check("anything beats an empty slot", ItemCard.upgrade_direction(leaf, t.player) == 1 and panel.upgrade_mark(leaf) == 1, "")
	var dagger: ItemInstance = items.give("dagger", 12)
	items.wear("dagger", Equipment.Slot.WEAPON_RIGHT)
	items.wear("dagger", Equipment.Slot.WEAPON_LEFT)
	t.check("weapons too, and the same one again has none", ItemCard.upgrade_direction(dagger, t.player) == 1 and ItemCard.upgrade_direction(items.give("dagger"), t.player) == 0, "")
	items.clear()


# --- In the world ---

func _prompts() -> WorldPrompts:
	return t.player.get_parent().get_node("WorldPrompts") as WorldPrompts


func _test_item_panel() -> void:
	await t.place(SPOT)
	var panel: WorldPanel = _prompts().item_panel
	var prompt: ItemPrompt = panel.content as ItemPrompt
	t.check("nothing near, no panel", not panel.active, "")
	var sword: WorldItem = WorldItem.spawn(t.player.get_parent(), ItemInstance.create(ItemTests.load_item("short_sword"), tiers[7]), SPOT + Vector3(1.0, 0.0, 0.0))
	await t.step(4)
	t.check("an item in reach has one", panel.active and panel.visible and prompt.item == sword.item, panel.active)
	t.check("that says everything it gives", prompt.card().row("Damage").value == ItemCard.of(sword.item, t.player).row("Damage").value and prompt.card().moves.size() == 2 and prompt.entries() == {InputActions.INTERACT: "Take", InputActions.EQUIP: "Equip"}, prompt.entries())
	t.check("in the colour of its tier", prompt.plate_edge() == tiers[7].color and prompt.plate_color() == prompt.back_color, "")
	t.check("it stands at the item", panel.anchor.distance_to(sword.global_position + Vector3.UP * _prompts().item_height) < 0.01, panel.anchor)
	var layer: CanvasLayer = prompt.get_parent() as CanvasLayer
	t.check("drawn on the screen, over the dithered picture, so nothing in the world hides it", panel.on_screen and layer != null and layer.layer > (t.player.get_parent().get_node("Ps1Style") as CanvasLayer).layer and prompt.visible, "")
	sword.queue_free()
	sword.remove_from_group(WorldItem.GROUP)
	var scroll: WorldItem = WorldItem.spawn(t.player.get_parent(), ItemInstance.create(ItemTests.load_item("chalice"), tiers[7]), SPOT + Vector3(1.0, 0.0, 0.0))
	await t.step(4)
	t.check("red for items of other classes", prompt.item == scroll.item and prompt.plate_color() == prompt.unusable_color and not prompt.card().is_usable and not prompt.entries().has(InputActions.EQUIP), prompt.entries())
	t.player.queue_class(&"tank")
	await t.step(3)
	t.check("not any more after changing the class", prompt.plate_color() == prompt.back_color and prompt.card().is_usable, "")
	t.player.queue_class(&"assassin")
	await t.step(3)
	t.check("which can be taken anyway", prompt.plate_edge() == tiers[7].color, "")
	t.player.trading.session = TradeSession.new(t.player, t.player)
	await t.step(2)
	t.check("no panel while trading", not panel.active, "")
	t.player.trading.session = null
	var source: LocalInputSource = LocalInputSource.new()
	var scripted: InputSource = t.player.input_source
	source.actions_enabled = false
	t.player.add_child(source)
	t.player.input_source = source
	await t.step(2)
	t.check("nor while a menu is open", not panel.active, "")
	t.player.input_source = scripted
	source.queue_free()
	scroll.remove_from_group(WorldItem.GROUP)
	scroll.queue_free()
	await t.step(3)
	t.check("it goes when the item goes", not panel.active and not panel.visible, "")


func _test_panel_place() -> void:
	await t.place(SPOT)
	var camera: Camera3D = t.get_viewport().get_camera_3d()
	var screen: Vector2 = t.get_viewport().get_visible_rect().size
	var panel: WorldPanel = _prompts().item_panel
	var item: WorldItem = WorldItem.spawn(t.player.get_parent(), ItemInstance.create(ItemTests.load_item("short_sword")), SPOT + Vector3(0.9, 0.0, 0.0))
	await t.step(20)
	panel.sway = 0.0
	await t.step(2)
	var picture: Vector2 = panel.content.picture_size()
	var corner: Vector2 = panel.content.position
	var end: Vector2 = panel.content.position + panel.content.size
	t.check("as large as its picture has pixels", (end - corner).distance_to(picture) < 0.2, [end - corner, picture])
	t.check("on whole pixels", corner.distance_to(corner.round()) < 0.1, corner)
	t.check("even sizes, or its middle would be between pixels", int(picture.x) % 2 == 0 and int(picture.y) % 2 == 0, picture)
	var at: Vector2 = camera.unproject_position(panel.anchor)
	t.check("the stem ends at the item", absf(corner.x - at.x) < 1.0 and absf(end.y - at.y) < 1.0, [corner, end, at])
	t.check("to the right of things on the right", not panel.content.is_flipped, "")
	item.global_position = SPOT + Vector3(-0.9, 0.0, 0.0)
	await t.step(3)
	t.check("to the left of things on the left", panel.content.is_flipped, "")
	end = panel.content.position + panel.content.size
	at = camera.unproject_position(panel.anchor)
	t.check("with the stem on that side", absf(end.x - at.x) < 1.0, [end, at])
	t.check("without room on the right it goes left", panel._stands_left(screen.x - 30.0, 100.0, screen.x), "")
	panel.prefers_left = true
	t.check("without room on the left it goes right", not panel._stands_left(50.0, 100.0, screen.x), "")
	panel.prefers_left = false
	t.check("otherwise right", not panel._stands_left(200.0, 100.0, screen.x), "")
	panel.anchor = camera.global_position + camera.global_basis.z * 5.0
	t.check("nothing behind the camera", not panel._is_near(camera), "")
	panel.anchor = camera.global_position - camera.global_basis.z * 60.0
	t.check("nothing far away", not panel._is_near(camera), "")
	panel.anchor = camera.global_position - camera.global_basis.z * 20.0
	t.check("but closer", panel._is_near(camera), "")
	panel.anchor = camera.project_position(Vector2(2.0, screen.y - 3.0), 5.0)
	panel._place(camera)
	corner = panel.content.position
	end = panel.content.position + panel.content.size
	t.check("at the edge it stays on the screen", corner.x > 3.0 and corner.y > 3.0 and end.x < screen.x - 3.0 and end.y < screen.y - 3.0, [corner, end])
	panel.sway = 1.5
	item.remove_from_group(WorldItem.GROUP)
	item.queue_free()
	await t.step(2)

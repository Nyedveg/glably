class_name Round22InventoryTests
extends RefCounted
## Round 22, the inventory: one compact panel at the right edge with the equipment around the view and
## everything on the bag's columns, lit slots for the hovered or dragged item, Q drops the hovered
## item, and the weapon card's large damage with what each attribute adds.

const SPOT: Vector3 = Vector3(-30.0, 0.05, 46.0)

var t: TestRunner
var items: ItemTests
var player: Player
var screen: InventoryScreen
var panel: InventoryPanel


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player
	screen = player.get_parent().get_node("InventoryScreen") as InventoryScreen
	panel = screen.get_node("Panel") as InventoryPanel


func run() -> void:
	items.clear()
	player.queue_class(&"assassin")
	await t.place(SPOT)
	screen.set_open(true)
	await t.step(30)
	_test_layout()
	await _test_lit_slots()
	await _test_drop_key()
	screen.set_open(false)
	await t.step(30)
	_test_damage_block()
	await _test_view_frames_the_largest()
	items.clear()
	player.queue_class(&"assassin")
	t.use_config(TestRunner.neutral_config())
	await t.place(SPOT)


## "Name ×per point (+added)" for each part of a card's damage.
static func parts_of(card: ItemCard) -> PackedStringArray:
	var said: PackedStringArray = []
	var damage: ItemCard.Row = card.row("Damage")
	if damage != null:
		for part: ItemCard.Row in damage.parts:
			said.append("%s %s %s" % [part.label, part.value, part.note])
	return said


func _rect(slot: Equipment.Slot) -> Rect2:
	return panel.slot_rect(slot)


func _test_layout() -> void:
	var menu: Rect2 = Rect2(panel.origin(), InventoryPanel.PANEL_SIZE)
	t.check("everything is in one panel of 236 at the right edge", menu.size == Vector2(236.0, 360.0) and is_equal_approx(menu.end.x, panel.size.x) and panel.free_width() == menu.position.x, menu)
	var view: Rect2 = panel.view_rect()
	var hat: Rect2 = _rect(Equipment.Slot.HAT)
	var right: Rect2 = _rect(Equipment.Slot.WEAPON_RIGHT)
	var left: Rect2 = _rect(Equipment.Slot.WEAPON_LEFT)
	t.check("the view in the middle, the hat above it", view.size == Vector2(72, 72) and Vector2i(panel.view.size) == Vector2i(72, 72) and hat.end.y <= view.position.y and absf(hat.get_center().x - view.get_center().x) <= 1.0 and absf(view.get_center().x - menu.get_center().x) <= 1.0, [view, hat])
	var under: bool = true
	for slot: Equipment.Slot in [Equipment.Slot.ACCESSORY_1, Equipment.Slot.ACCESSORY_2, Equipment.Slot.ACCESSORY_3]:
		under = under and is_equal_approx(_rect(slot).position.y, view.end.y) and view.grow(0.5).encloses(Rect2(_rect(slot).position.x, view.position.y, _rect(slot).size.x, 1.0))
	t.check("the three accessories under it", under, "")
	t.check("the right hand's weapon on its left, the left hand's on its right, level", right.end.x <= view.position.x and left.position.x >= view.end.x and is_equal_approx(right.position.y, left.position.y) and right.size == Vector2(48, 72), [right, left])
	var hands: Rect2 = _rect(Equipment.Slot.HANDS)
	var special: Rect2 = _rect(Equipment.Slot.SPECIAL)
	var pet: Rect2 = _rect(Equipment.Slot.PET)
	t.check("under the right weapon hands and special, then the pet; under the left one the armor", is_equal_approx(hands.position.y, right.end.y) and is_equal_approx(special.position.y, hands.position.y) and is_equal_approx(pet.position.y, hands.end.y) and is_equal_approx(_rect(Equipment.Slot.ARMOR).position.y, left.end.y), [hands, special, pet])
	var on_grid: bool = true
	for slot: Equipment.Slot in InventoryPanel.RING_RECTS:
		var column: float = (InventoryPanel.RING_RECTS[slot].position.x - InventoryPanel.BAG_POSITION.x) / InventoryPanel.CELL
		on_grid = on_grid and (slot == Equipment.Slot.HAT or is_equal_approx(column, roundf(column)))
	t.check("every slot but the hat stands on the bag's columns", on_grid, "")
	var first: Rect2 = AttributeGrid.rect_of(AttributeValues.Kind.HARDNESS)
	var fourth: Rect2 = AttributeGrid.rect_of(AttributeValues.Kind.MIGHT)
	var lowest_slot: float = 0.0
	for slot: Equipment.Slot in InventoryPanel.RING_RECTS:
		lowest_slot = maxf(lowest_slot, _rect(slot).end.y - menu.position.y)
	t.check("attributes in two rows of three small numbers, under the equipment", is_equal_approx(AttributeGrid.rect_of(AttributeValues.Kind.DEXTERITY).position.y, first.position.y) and fourth.position.y > first.end.y - 1.0 and is_equal_approx(fourth.position.x, first.position.x) and first.position.y >= lowest_slot and AttributeGrid.CELL.y <= 10.0, [first, fourth, lowest_slot])
	var bag: Rect2 = Rect2(InventoryPanel.BAG_POSITION, Vector2(player.inventory.bag.size * InventoryPanel.CELL))
	t.check("the bag of 9 x 5 under them", player.inventory.bag.size == Vector2i(9, 5) and bag.position.y >= AttributeGrid.bottom() and menu.encloses(Rect2(bag.position + menu.position, bag.size)), bag)
	var columns: bool = true
	for i: int in Hotbar.SLOTS.size():
		columns = columns and is_equal_approx(_rect(Hotbar.SLOTS[i]).position.x - menu.position.x, bag.position.x + i * InventoryPanel.CELL)
	var hotbar: Rect2 = _rect(Hotbar.SLOTS[0] as Equipment.Slot).merge(_rect(Hotbar.SLOTS[-1] as Equipment.Slot))
	t.check("the hotbar of nine under it in its columns, its keys between them", columns and Hotbar.SLOTS.size() == player.inventory.bag.size.x and is_equal_approx(hotbar.size.y, InventoryPanel.CELL) and InventoryPanel.HOTBAR_TOP - 9.0 >= bag.end.y + 1.0, hotbar)
	t.check("the hints last, all inside 360", hotbar.end.y - menu.position.y <= InventoryPanel.HINTS_TOP and InventoryPanel.HINTS_TOP + CommandArrows.KEY_HEIGHT <= InventoryPanel.PANEL_SIZE.y, InventoryPanel.HINTS_TOP)
	t.check("the bottom bar keeps to the free screen", is_equal_approx(screen.slot_bar.covered, 236.0), screen.slot_bar.covered)


## Hovering or dragging an item lights the slots it could go into.
func _test_lit_slots() -> void:
	var sword: ItemInstance = items.give("short_sword")
	var maul: ItemInstance = items.give("maul")
	var jelly: ItemInstance = items.give("red_jelly")
	var chalice: ItemInstance = items.give("chalice")
	await t.step(2)
	panel._mouse = panel.origin() + InventoryPanel.BAG_POSITION + Vector2(player.inventory.bag.cell_of(sword)) * InventoryPanel.CELL + Vector2.ONE * 5.0
	t.check("hovering a sword in the bag lights both hands", panel.fitting_item() == sword and _lit(sword) == [Equipment.Slot.WEAPON_RIGHT, Equipment.Slot.WEAPON_LEFT], _lit(sword))
	t.check("a two-handed weapon only the right hand", _lit(maul) == [Equipment.Slot.WEAPON_RIGHT], _lit(maul))
	t.check("a jelly the whole hotbar", _lit(jelly) == Hotbar.SLOTS, _lit(jelly))
	t.check("an item for another class nothing", _lit(chalice).is_empty(), _lit(chalice))
	panel._dragged = jelly
	t.check("while dragging, the dragged item's slots", panel.fitting_item() == jelly, panel.fitting_item())
	panel._dragged = null
	player.queue_command(InventoryCommand.to_slot(sword, Equipment.Slot.WEAPON_RIGHT))
	await t.step(2)
	t.check("a worn item lights the other slots it fits, not its own", _lit(sword) == [Equipment.Slot.WEAPON_LEFT], _lit(sword))
	items.clear()


func _lit(item: ItemInstance) -> Array[Equipment.Slot]:
	var lit: Array[Equipment.Slot] = []
	for slot: Equipment.Slot in Equipment.KIND_OF:
		if panel.is_lit_for(slot, item):
			lit.append(slot)
	lit.sort()
	return lit


func _test_drop_key() -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = InputActions.EQUIP
	press.pressed = true
	var pin: ItemInstance = items.give("leaf_pin")
	var hat: ItemInstance = items.wear("mushroom_cap")
	await t.step(2)
	panel._mouse = panel.origin() + InventoryPanel.BAG_POSITION + Vector2(player.inventory.bag.cell_of(pin)) * InventoryPanel.CELL + Vector2.ONE * 5.0
	panel._dragged = hat
	t.check("Q drops nothing while dragging", not panel.drop_hovered(), "")
	panel._dragged = null
	player.trading.session = TradeSession.new(player, player)
	t.check("nor while trading", not panel.drop_hovered(), "")
	player.trading.session = null
	var dropped: Array[ItemInstance] = []
	var count: Callable = func(item: ItemInstance) -> void: dropped.append(item)
	player.inventory.dropped.connect(count)
	screen._unhandled_input(press)
	await t.step(2)
	t.check("Q over a bag item drops it, like dragging it out", dropped.size() == 1 and dropped[0] == pin and player.inventory.find(pin.uid) == null, dropped)
	panel._mouse = _rect(Equipment.Slot.HAT).get_center()
	screen._unhandled_input(press)
	await t.step(2)
	t.check("and over a worn one too", dropped.size() == 2 and dropped[1] == hat and player.inventory.find(hat.uid) == null, dropped)
	panel._mouse = panel.view_rect().get_center()
	t.check("over nothing it does nothing", not panel.drop_hovered(), "")
	player.inventory.dropped.disconnect(count)
	t.check("its key is drawn as a cap", CommandArrows.is_key(InputActions.EQUIP), "")
	items.clear()


func _test_damage_block() -> void:
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	var kept: AttributeValues = player.attributes.total
	player.attributes.total = AttributeValues.new()
	player.attributes.total.luck = 10.0
	player.attributes.total.might = 20.0
	var tier: ItemQuality = ItemQuality.all()[6]
	# The attack's own scaling and its share count, not only the weapon's.
	var sword: WeaponData = (ItemTests.load_item("short_sword") as WeaponData).duplicate() as WeaponData
	sword.primary = sword.primary.duplicate() as AttackData
	sword.primary.scaling = AttributeValues.new()
	sword.primary.scaling.luck = 1.0
	sword.primary.scaling_share = 2.0
	var item: ItemInstance = ItemInstance.create(sword, tier)
	var card: ItemCard = ItemCard.of(item, player)
	var extra: float = player.combat.scaling_damage(sword.primary, item)
	var per_point: String = AttributeValues.number(2.0 * tier.multiplier, 2)
	t.check("the big number is the hit, at this tier with these attributes", card.row("Damage").is_large and card.row("Damage").value == str(roundi(player.combat.total_damage(sword.primary, item))), card.row("Damage").value)
	t.check("beside it what each attribute adds, with the attack's own scaling and share", parts_of(card) == PackedStringArray(["Luck ×%s (+%d)" % [per_point, roundi(extra)]]), [parts_of(card), extra])
	var plain: ItemInstance = ItemInstance.create(ItemTests.load_item("short_sword"), tier)
	var added: int = 0
	for part: ItemCard.Row in ItemCard.of(plain, player).row("Damage").parts:
		added += part.note.trim_prefix("(+").trim_suffix(")").to_int()
	t.check("and the parts add up to what combat adds", absi(added - roundi(player.combat.scaling_damage((plain.data as WeaponData).primary, plain))) <= 1, added)
	var drawn: float = ItemCardView.height_of(card)
	card.row("Damage").parts.append(card.row("Damage").parts[0])
	card.row("Damage").parts.append(card.row("Damage").parts[0])
	t.check("three parts make the block taller than the number", ItemCardView.height_of(card) > drawn, [drawn, ItemCardView.height_of(card)])
	player.attributes.total = kept
	t.use_config(TestRunner.neutral_config())


## The largest Brute, at its class maximum, still fits in the view: body, a tall hat and the hands
## project inside it.
func _test_view_frames_the_largest() -> void:
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	player.queue_class(&"tank")
	await t.place(SPOT)
	player.progression.queue_level(20)
	await t.step(2)
	player.attributes.fill_oozes()
	player.refresh_stats()
	items.wear("candle_stub")
	screen.set_open(true)
	await t.step(120)
	var lens: Camera3D = panel.view.camera()
	var meshes: Array[Node] = [player.get_node("BlobVisual").find_child("Body", true, false)]
	var hat: Node3D = (player.get_node("EquipmentVisual") as EquipmentVisual)._worn.get(Equipment.Slot.HAT)
	meshes.append_array(hat.find_children("*", "MeshInstance3D", true, false))
	var points: Array[Vector3] = []
	for mesh: MeshInstance3D in meshes:
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		for i: int in 8:
			points.append(box.get_endpoint(i))
	for hand: StringName in [&"HandRight", &"HandLeft"]:
		points.append((player.get_node(NodePath(hand)) as Node3D).global_position)
	var outside: Array[Vector2] = []
	var frame: Rect2 = Rect2(Vector2.ZERO, Vector2(panel.view.size))
	for point: Vector3 in points:
		var seen: Vector2 = lens.unproject_position(point)
		if not frame.has_point(seen):
			outside.append(seen)
	t.check("the largest Brute fits in the view, hat and hands too", outside.is_empty() and player.stats.total_size() > 1.3 and meshes.size() > 1, [outside, player.stats.total_size()])
	screen.set_open(false)
	await t.step(30)
	player.attributes.clear_oozes()
	player.progression.reset()
	t.use_config(TestRunner.neutral_config())

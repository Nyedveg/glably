class_name Round22InventoryTests
extends RefCounted
## Round 22, the inventory: one compact panel at the right edge, the worn card beside the hovered one,
## Q drops the hovered item, and the weapon card's large damage with what each attribute adds.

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
	await t.place(SPOT)
	screen.set_open(true)
	await t.step(30)
	_test_layout()
	await _test_drop_key()
	screen.set_open(false)
	await t.step(30)
	_test_damage_block()
	await _test_view_frames_the_largest()
	items.clear()
	player.queue_class(&"rogue")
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
	var top: Array[Equipment.Slot] = [Equipment.Slot.WEAPON_RIGHT, Equipment.Slot.WEAPON_LEFT, Equipment.Slot.ARMOR, Equipment.Slot.HAT]
	var in_a_row: bool = true
	for i: int in top.size():
		in_a_row = in_a_row and is_equal_approx(_rect(top[i]).position.y, _rect(top[0]).position.y)
		if i > 0:
			in_a_row = in_a_row and _rect(top[i]).position.x >= _rect(top[i - 1]).end.x
	t.check("weapons, armor and hat in the top row, right weapon first", in_a_row and _rect(Equipment.Slot.WEAPON_RIGHT).size == Vector2(48, 72) and _rect(Equipment.Slot.HAT).size == Vector2(48, 48), [_rect(Equipment.Slot.WEAPON_RIGHT), _rect(Equipment.Slot.HAT)])
	var view: Rect2 = panel.view_rect()
	var hands: Rect2 = _rect(Equipment.Slot.HANDS)
	var special: Rect2 = _rect(Equipment.Slot.SPECIAL)
	t.check("under them the view, with hands and special beside it", view.size == Vector2(64, 72) and Vector2i(panel.view.size) == Vector2i(64, 72) and view.position.y >= _rect(Equipment.Slot.ARMOR).end.y and hands.position.x >= view.end.x and special.position.x >= hands.end.x and is_equal_approx(hands.position.y, view.position.y), [view, hands, special])
	var pet: Rect2 = _rect(Equipment.Slot.PET)
	var below: bool = pet.position.x >= view.end.x and pet.position.y >= hands.end.y
	for slot: Equipment.Slot in [Equipment.Slot.ACCESSORY_1, Equipment.Slot.ACCESSORY_2, Equipment.Slot.ACCESSORY_3]:
		below = below and _rect(slot).position.x >= pet.end.x and is_equal_approx(_rect(slot).position.y, pet.position.y)
	t.check("and under those the pet and three accessories", below, pet)
	var first: Rect2 = AttributeGrid.rect_of(AttributeValues.Kind.HARDNESS)
	var fourth: Rect2 = AttributeGrid.rect_of(AttributeValues.Kind.MIGHT)
	var lowest_slot: float = 0.0
	for slot: Equipment.Slot in InventoryPanel.RING_RECTS:
		lowest_slot = maxf(lowest_slot, _rect(slot).end.y - menu.position.y)
	t.check("attributes in two rows of three small numbers, under the equipment", is_equal_approx(AttributeGrid.rect_of(AttributeValues.Kind.DEXTERITY).position.y, first.position.y) and fourth.position.y > first.end.y - 1.0 and is_equal_approx(fourth.position.x, first.position.x) and first.position.y >= lowest_slot and AttributeGrid.CELL.y <= 10.0, [first, fourth, lowest_slot])
	var room: float = 9.0 * InventoryPanel.CELL + 8.0 * InventoryPanel.HOTBAR_GAP
	var hotbar: Rect2 = _rect(Hotbar.SLOTS[0]).merge(_rect(Hotbar.SLOTS[-1]))
	t.check("the hotbar has room for nine, centred, under the attributes with its keys", room <= InventoryPanel.PANEL_SIZE.x - 2.0 and absf(hotbar.get_center().x - menu.get_center().x) <= 1.0 and is_equal_approx(hotbar.size.y, InventoryPanel.CELL) and InventoryPanel.HOTBAR_TOP - 9.0 >= AttributeGrid.bottom(), [room, hotbar])
	var bag: Rect2 = Rect2(InventoryPanel.BAG_POSITION, Vector2(player.inventory.bag.size * InventoryPanel.CELL))
	t.check("the bag of 8 x 5 under it, the hints last, all inside 360", player.inventory.bag.size == Vector2i(8, 5) and bag.position.y >= InventoryPanel.HOTBAR_TOP + InventoryPanel.CELL and bag.end.y <= InventoryPanel.HINTS_TOP and InventoryPanel.HINTS_TOP + CommandArrows.KEY_HEIGHT <= InventoryPanel.PANEL_SIZE.y, [bag, InventoryPanel.HINTS_TOP])
	t.check("the bottom bar keeps to the free screen", is_equal_approx(screen.slot_bar.covered, 236.0), screen.slot_bar.covered)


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
	player.queue_class(&"brute")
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

class_name InterfaceTests
extends RefCounted
## Shift-click, menu pages, stats screen, vitals, map and blob shadow.

const SPOT: Vector3 = Vector3(5.0, 0.05, 30.0)

var t: TestRunner
var items: ItemTests
var inventory: Inventory
var screen: InventoryScreen
var panel: InventoryPanel


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	inventory = t.player.inventory
	screen = t.player.get_parent().get_node("InventoryScreen") as InventoryScreen
	panel = screen.get_node("Panel") as InventoryPanel


func run() -> void:
	t.player.queue_class(&"caster")
	await t.place(SPOT)
	items.clear()
	_test_best_slot()
	await _test_shift_click()
	await _test_sheet()
	_test_vitals()
	await _test_map()
	_test_map_view()
	await _test_map_keys()
	await _test_shadow()
	items.clear()
	await t.step(2)


# --- Equipping ---

func _test_best_slot() -> void:
	items.clear()
	var low: ItemInstance = items.wear("glow_bead", Equipment.Slot.ACCESSORY_2, 3)
	items.wear("leaf_pin", Equipment.Slot.ACCESSORY_1, 5)
	items.wear("brass_bell", Equipment.Slot.ACCESSORY_3, 4)
	var fresh: ItemInstance = items.give("glow_bead")
	inventory.apply(InventoryCommand.to_slot(fresh))
	t.check("the accessory with the lowest tier is replaced", inventory.equipment.slot_of(fresh) == Equipment.Slot.ACCESSORY_2 and inventory.bag.find(low.uid) != null, inventory.equipment.slot_of(fresh))
	items.clear()
	items.wear("brass_bell", Equipment.Slot.ACCESSORY_1)
	items.wear("glow_bead", Equipment.Slot.ACCESSORY_2)
	items.wear("leaf_pin", Equipment.Slot.ACCESSORY_3)
	fresh = items.give("rubber_band")
	inventory.apply(InventoryCommand.to_slot(fresh))
	t.check("on a tie the first slot is replaced", inventory.equipment.slot_of(fresh) == Equipment.Slot.ACCESSORY_1, inventory.equipment.slot_of(fresh))
	items.clear()
	var shield: ItemInstance = items.wear("shield")
	t.check("shields go to the left hand", inventory.equipment.slot_of(shield) == Equipment.Slot.WEAPON_LEFT, inventory.equipment.slot_of(shield))
	items.wear("short_sword")
	var other_shield: ItemInstance = items.wear("shield")
	t.check("a shield replaces the shield", inventory.equipment.slot_of(other_shield) == Equipment.Slot.WEAPON_LEFT, inventory.equipment.slot_of(other_shield))
	var dagger: ItemInstance = items.wear("dagger")
	t.check("a weapon replaces the weapon", inventory.equipment.slot_of(dagger) == Equipment.Slot.WEAPON_RIGHT and inventory.equipment.slot_of(other_shield) == Equipment.Slot.WEAPON_LEFT, inventory.equipment.slot_of(dagger))
	items.clear()
	# The other way round: what counts is what is held, not the hand.
	items.wear("shield", Equipment.Slot.WEAPON_RIGHT)
	items.wear("short_sword", Equipment.Slot.WEAPON_LEFT)
	dagger = items.wear("dagger")
	t.check("a weapon in the left hand is replaced there", inventory.equipment.slot_of(dagger) == Equipment.Slot.WEAPON_LEFT, inventory.equipment.slot_of(dagger))
	shield = items.wear("shield")
	t.check("a shield in the right hand is replaced there", inventory.equipment.slot_of(shield) == Equipment.Slot.WEAPON_RIGHT, inventory.equipment.slot_of(shield))
	items.clear()
	items.wear("shield", Equipment.Slot.WEAPON_RIGHT)
	items.wear("short_sword", Equipment.Slot.WEAPON_LEFT)
	var maul: ItemInstance = items.wear("maul")
	t.check("two-handed weapons go to the right hand, whatever they replace", inventory.equipment.slot_of(maul) == Equipment.Slot.WEAPON_RIGHT and inventory.equipment.get_item(Equipment.Slot.WEAPON_LEFT) == null and not inventory.equipment.accepts(Equipment.Slot.WEAPON_LEFT, maul.data, &"tank"), inventory.equipment.slot_of(maul))
	items.clear()
	items.wear("shield")
	var staff: ItemInstance = items.wear("staff")
	t.check("two-handed replaces a lone shield", inventory.equipment.slot_of(staff) == Equipment.Slot.WEAPON_RIGHT and inventory.equipment.get_item(Equipment.Slot.WEAPON_LEFT) == null, inventory.equipment.slot_of(staff))
	var back: ItemInstance = items.wear("shield")
	t.check("and a shield replaces it again, on the left", inventory.equipment.slot_of(back) == Equipment.Slot.WEAPON_LEFT and inventory.equipment.slot_of(staff) < 0, inventory.equipment.slot_of(back))
	var hat: ItemInstance = items.wear("mushroom_cap")
	var new_hat: ItemInstance = items.wear("mushroom_cap")
	t.check("other items swap", inventory.equipment.slot_of(new_hat) == Equipment.Slot.HAT and inventory.bag.find(hat.uid) != null, "")
	t.check("items have no level", "level" not in new_hat.data and ItemCard.of(new_hat, t.player).row("Level") == null, "")
	items.clear()


func _test_shift_click() -> void:
	var sword: ItemInstance = items.give("short_sword")
	screen.set_open(true)
	await t.step(20)
	_right_click(_bag_point(sword))
	await t.step(2)
	t.check("right click equips", inventory.equipment.slot_of(sword) == Equipment.Slot.WEAPON_RIGHT, inventory.equipment.slot_of(sword))
	var crossbow: ItemInstance = items.give("crossbow")
	_right_click(_bag_point(crossbow))
	await t.step(2)
	t.check("right click swaps", inventory.equipment.slot_of(crossbow) == Equipment.Slot.WEAPON_RIGHT and inventory.bag.find(sword.uid) != null, "")
	_right_click(panel.slot_rect(Equipment.Slot.WEAPON_RIGHT).get_center())
	await t.step(2)
	t.check("right click on a worn item takes it off", inventory.bag.find(crossbow.uid) != null, "")
	_click(_bag_point(sword), true)
	_click(_bag_point(sword), true, false)
	await t.step(2)
	t.check("shift-click no longer equips", inventory.equipment.slot_of(sword) < 0 and inventory.bag.find(sword.uid) != null, "")
	_click(_bag_point(sword), false)
	_click(_bag_point(sword), false, false)
	await t.step(2)
	t.check("a plain click does not equip", inventory.equipment.slot_of(sword) < 0, "")
	var jelly: ItemInstance = items.give("red_jelly")
	jelly.count = 3
	t.player.stats.health = 10.0
	t.player.hotbar.reset()
	_click(_bag_point(jelly), true)
	_click(_bag_point(jelly), true, false)
	await t.step(3)
	t.check("shift-click uses a consumable in the bag", jelly.count == 2 and t.player.stats.health > 10.0, [jelly.count, t.player.stats.health])
	_click(Vector2(4.0, 4.0), true)
	_click(Vector2(4.0, 4.0), true, false)
	await t.step(2)
	t.check("shift-click on nothing does nothing", inventory.bag.items().size() == 3, inventory.bag.items().size())
	t.player.stats.reset()
	t.player.hotbar.reset()
	# The bars at the bottom are checked next, as they stand without the menu.
	screen.set_open(false)
	await t.step(20)


func _test_sheet() -> void:
	await t.place(SPOT)
	t.check("without gear nothing is highlighted", _sheet().values().all(func(row: CharacterSheet.Row) -> bool: return row.gear.is_empty()), "")
	items.wear("mushroom_cap")
	items.wear("bark_vest")
	items.wear("leaf_pin")
	items.wear("glow_bead")
	items.wear("staff")
	var sheet: Dictionary[String, CharacterSheet.Row] = _sheet()
	t.check("health", sheet["Health"].value.ends_with("/ 120") and sheet["Health"].gear == "+20", [sheet["Health"].value, sheet["Health"].gear])
	t.check("regeneration stands beside it", sheet["Health"].extra == "+1.0/s" and sheet["Gloop"].extra == "+4.0/s", [sheet["Health"].extra, sheet["Gloop"].extra])
	t.check("armor", sheet["Armor"].value.ends_with("/ 23") and sheet["Armor"].gear == "+23" and sheet["Armor"].extra == "x1.00", [sheet["Armor"].value, sheet["Armor"].gear, sheet["Armor"].extra])
	t.check("move speed", sheet["Move speed"].value == "7.0 m/s", sheet["Move speed"].value)
	t.check("weapons", sheet["Right hand"].value == str(roundi(CombatTests.hit_of("staff"))) and sheet["Right hand"].icon == &"fire" and sheet["Left hand"].value == "-", [sheet["Right hand"].value, sheet["Left hand"].value])
	items.clear()
	items.wear("shield")
	t.check("shields", _sheet()["Left hand"].value == "blocks", _sheet()["Left hand"].value)
	items.clear()


func _test_vitals() -> void:
	var vitals: VitalsBar = t.player.get_parent().get_node("Hud/Vitals") as VitalsBar
	var bar: SlotBar = t.player.get_parent().get_node("Hud/SlotBar") as SlotBar
	var blob: Rect2 = _bounds(vitals.shape.part(-1.0, 1.0, 0.0, [1.0]))
	var gloop_blob: Rect2 = _bounds(vitals.gloop_shape.part(-1.0, 1.0, 0.0, [1.0]))
	t.check("health is a round blob left of the hotbar", absf(blob.size.x - blob.size.y) < 2.0 and blob.end.x < bar.item_rect(0).position.x and blob.end.y > bar.item_rect(0).position.y, blob)
	t.check("gloop is a smaller one on the right", gloop_blob.get_area() < blob.get_area() * 0.8 and gloop_blob.position.x > bar.item_rect(4).end.x, gloop_blob)
	var whole: Rect2 = Rect2(Vector2.ZERO, vitals.size)
	t.check("both are on the screen", whole.encloses(blob.grow(2.0)) and whole.encloses(gloop_blob.grow(2.0)), [blob, gloop_blob])
	items.clear()
	t.player.stats.reset()
	t.player.stats.take_damage(40.0)
	t.player.stats.spend_gloop(25.0)
	t.check("both follow the stats", is_equal_approx(vitals.health.ratio(), 0.6) and is_equal_approx(vitals.gloop.ratio(), 0.75), [vitals.health.ratio(), vitals.gloop.ratio()])
	t.check("without armor the slab is all health", not vitals.has_armor() and vitals.health_portion() == 1.0, vitals.health_portion())
	items.wear("bark_vest", InventoryCommand.ANY_SLOT, 13)
	var most_health: float = t.player.stats.total_max_health()
	var full: float = most_health + t.player.stats.total_max_armor()
	t.check("armor is part of the same bar", vitals.has_armor() and is_equal_approx(vitals.health_portion(), most_health / full), vitals.health_portion())
	t.player.stats.reset()
	vitals.health.fill = 1.0
	vitals.armor.fill = 1.0
	t.check("full, both fill it", is_equal_approx(vitals.health_share(), most_health / full) and is_equal_approx(vitals.armor_share(), 1.0), [vitals.health_share(), vitals.armor_share()])
	vitals.health.fill = 0.5
	t.check("armor lies on top of the health that is left", is_equal_approx(vitals.health_share(), most_health * 0.5 / full) and is_equal_approx(vitals.armor_share(), (full - most_health * 0.5) / full), [vitals.health_share(), vitals.armor_share()])
	t.player.stats.take_damage(t.player.stats.total_max_armor() + 12.0)
	t.check("broken armor flashes", vitals.armor.flash > 0.5, vitals.armor.flash)
	t.player.stats.take_damage(30.0)
	t.check("hits make it wobble", vitals._bend_speed > 0.0, vitals._bend_speed)
	t.check("shown numbers never exceed their maximum", BarValue.whole(139.2, 139.2) == 139 and BarValue.whole(0.2, 100.0) == 1 and BarValue.whole(0.0, 100.0) == 0 and BarValue.whole(55.1, 100.0) == 56, [BarValue.whole(139.2, 139.2), BarValue.whole(0.2, 100.0)])
	var calm: float = 0.0
	for level: float in [0.0, 1.0]:
		vitals._tilt = 0.06
		for height: float in vitals.surface(level, -1.0, 1.0):
			calm = maxf(calm, absf(height - level))
	var waves: PackedFloat32Array = vitals.surface(0.5, -1.0, 1.0)
	vitals._tilt = 0.0
	t.check("a full or empty bar does not spill", is_zero_approx(calm), calm)
	t.check("a half full one sloshes", waves[-1] - waves[0] > 0.08, waves)
	items.clear()
	t.player.stats.reset()


func _bounds(points: PackedVector2Array) -> Rect2:
	var box: Rect2 = Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		box = box.expand(point)
	return box


# --- Map ---

func _test_map() -> void:
	var display: MapDisplay = _display()
	var map: ExploredMap = ExploredMap.new(display.bounds)
	var world: World3D = t.player.get_world_3d()
	t.check("nothing is known at first", not map.is_known(Vector2.ZERO) and map.color_at(Vector2.ZERO).a == 0.0, "")
	map.explore(Vector2(-29.0, -15.0), 8.0)
	map.process(world, t.get_tree(), 10000)
	t.check("near is explored, far is not", map.is_known(Vector2(-29.0, -15.0)) and not map.is_known(Vector2(0.0, 30.0)), "")
	t.check("sight is round", not map.is_known(Vector2(-22.0, -8.0)) and map.is_known(Vector2(-22.5, -15.0)), "")
	t.check("unexplored stays empty", map.color_at(Vector2(0.0, 30.0)).a == 0.0, "")
	var ramp: Color = map.color_at(Vector2(-29.1, -15.1))
	var ground: Color = map.color_at(Vector2(-29.1, -9.0))
	t.check("ramps have their own colour", ramp.a == 1.0 and ramp.r > ramp.g and ground.g > ground.r, [ramp, ground])
	var small: ExploredMap = ExploredMap.new(display.bounds)
	small.explore(Vector2(8.0, 0.0), 8.0)
	small.process(world, t.get_tree(), 3)
	t.check("drawing is spread over frames", not small.is_up_to_date(), "")
	small.process(world, t.get_tree(), 10000)
	t.check("until everything is drawn", small.is_up_to_date(), "")
	var ball: Node3D = t.map.get_node("PhysicsObjects/Ball1") as Node3D
	var floor_color: Color = small.color_at(Vector2(ball.global_position.x, ball.global_position.z))
	t.check("loose objects are not part of the level", floor_color.g >= floor_color.r, floor_color)
	var spawn_color: Color = small.color_at(Vector2(6.0, 3.0))
	var grass_color: Color = small.color_at(Vector2(12.6, 3.0))
	t.check("floor patches have their colour", spawn_color.r > grass_color.r + 0.05, [spawn_color, grass_color])
	map.explore(Vector2(500.0, 500.0), 10.0)
	t.check("outside the bounds nothing happens", not map.is_known(Vector2(500.0, 500.0)), "")
	await t.place(SPOT)
	await t.step(10)
	t.check("walking explores", display.map.is_known(Vector2(SPOT.x, SPOT.z)) and not display.map.is_known(Vector2(-55.0, -55.0)), "")


func _test_map_view() -> void:
	var view: MapView = _display().get_node("Small") as MapView
	var here: Vector2 = Vector2(t.player.position.x, t.player.position.z)
	var middle: Vector2 = view.size * 0.5
	view.yaw = 0.0
	t.check("up is ahead", view.to_screen(here + TestRunner.NORTH * 5.0).y < middle.y - 2.0 and absf(view.to_screen(here + TestRunner.NORTH * 5.0).x - middle.x) < 0.1, view.to_screen(here + TestRunner.NORTH * 5.0))
	t.check("right is right", view.to_screen(here + TestRunner.EAST * 5.0).x > middle.x + 2.0, "")
	view.yaw = 90.0
	t.check("the map turns with the camera", view.to_screen(here + TestRunner.WEST * 5.0).y < middle.y - 2.0 and view.to_screen(here + TestRunner.NORTH * 5.0).x > middle.x + 2.0, "")
	t.check("things far away are outside", not view.is_inside(view.to_screen(here + TestRunner.NORTH * 60.0)) and view.is_inside(view.to_screen(here)), "")
	t.check("it is at the top right", view.global_position.x > view.get_viewport_rect().size.x * 0.75 and view.global_position.y < 40.0, view.global_position)
	t.check("dummies and the turret are targets", t.get_tree().get_nodes_in_group(MapView.TARGET_GROUP).size() >= 4, "")


func _test_map_keys() -> void:
	var display: MapDisplay = _display()
	var small: MapView = display.view()
	t.check("the minimap is square, the large map hidden", not small.is_round and is_equal_approx(small.size.x, small.size.y) and not display.large_view().visible, small.size)
	t.check("M opens the large map", InputMap.has_action(&"map"), "")
	var reach: float = small.reach
	_press(display, &"map_zoom_in")
	t.check("+ zooms in", small.reach < reach, small.reach)
	for i: int in 30:
		_press(display, &"map_zoom_in")
	t.check("up to a limit", is_equal_approx(small.reach, display.nearest), small.reach)
	for i: int in 30:
		_press(display, &"map_zoom_out")
	t.check("- zooms out, up to a limit", is_equal_approx(small.reach, display.furthest), small.reach)
	t.check("with the keys, not the wheel", InputMap.action_get_events(&"map_zoom_in").all(func(event: InputEvent) -> bool: return event is InputEventKey), "")
	small.reach = reach
	await t.step(1)


# --- Shadow ---

func _test_shadow() -> void:
	var shadow: BlobShadow = t.player.get_node("BlobShadow") as BlobShadow
	t.check("darkest on the ground", shadow.opacity_at(0.0) == shadow.ground_opacity, "")
	t.check("lighter with height", shadow.opacity_at(1.0) > shadow.opacity_at(2.0) and shadow.opacity_at(2.0) > shadow.opacity_at(4.0), "")
	t.check("never invisible", shadow.opacity_at(100.0) >= 0.05, shadow.opacity_at(100.0))
	await t.place(SPOT)
	await t.step(30)
	var standing: float = shadow._opacity
	t.input.jump = true
	await t.step(20)
	t.check("fades during a jump", shadow._opacity < standing - 0.15, [standing, shadow._opacity])
	t.input.release_all()
	# Off the 3.5 m platform: the ground below jumps.
	await t.place(Vector3(28.4, 3.55, 12.0))
	await t.step(30)
	t.input.move = TestRunner.EAST
	var lowest: float = 1.0
	for i: int in 30:
		await t.step(1)
		lowest = minf(lowest, shadow._opacity)
	t.check("fades in anew where the ground jumps", lowest < 0.2, lowest)
	t.input.release_all()
	await _test_shadow_reach(shadow)
	await t.place(SPOT)


## The shadow lies on the level. It must reach everything near the feet and nothing else.
func _test_shadow_reach(shadow: BlobShadow) -> void:
	# Near the edge of the 3.5 m platform.
	await t.place(Vector3(28.9, 3.55, 12.0))
	await t.step(5)
	t.check("the floor below a ledge stays clear", shadow.reach().y > 2.0 and shadow.reach().y < 3.0, shadow.reach())
	t.check("level ground hardly paints what stands on it", shadow.reach().x - t.player.position.y < 0.3, shadow.reach().x - t.player.position.y)
	# The 45 degree ramp.
	await t.place(Vector3(-15.0, 2.1, -14.0))
	await t.step(5)
	var radius: float = shadow.size.x * 0.5
	t.check("a slope is painted up to the edge of the disc", shadow.reach().x - t.player.position.y > radius * 0.95 and t.player.position.y - shadow.reach().y > radius * 0.95, [shadow.reach(), radius])
	await t.place(SPOT)
	await t.step(5)
	var painted: Array[String] = []
	for node: Node in t.player.find_children("*", "GeometryInstance3D", true, false):
		if not node is GPUParticles3D and not node is CPUParticles3D and (node as GeometryInstance3D).layers & shadow.cull_mask != 0:
			painted.append(String(node.name))
	t.check("characters are never painted", painted.is_empty(), painted)
	var world_item: WorldItem = WorldItem.spawn(t.player.get_parent(), ItemInstance.create(ItemTests.load_item("dagger")), SPOT + Vector3(6.0, 0.0, 0.0))
	for node: Node in world_item.find_children("*", "GeometryInstance3D", true, false):
		if (node as GeometryInstance3D).layers & shadow.cull_mask != 0:
			painted.append(String(node.name))
	t.check("nor items on the ground", painted.is_empty(), painted)
	var decals: Array[Node] = world_item.find_children("*", "Decal", true, false)
	t.check("which have a shadow too", decals.size() == 2 and not decals[0] is LootGlow and (decals[0] as ShadowDecal).reach().x < 0.4, decals.size())
	world_item.remove_from_group(WorldItem.GROUP)
	world_item.queue_free()


# --- Helpers ---

func _display() -> MapDisplay:
	return t.player.get_parent().get_node("MapDisplay") as MapDisplay


func _sheet() -> Dictionary[String, CharacterSheet.Row]:
	var result: Dictionary[String, CharacterSheet.Row] = {}
	for row: CharacterSheet.Row in CharacterSheet.rows(t.player):
		result[row.label] = row
	return result


## Middle of an item in the bag, relative to the panel.
## Where an item in the bag is on the screen.
func _bag_point(item: ItemInstance) -> Vector2:
	return panel.origin() + InventoryPanel.BAG_POSITION + Vector2(inventory.bag.cell_of(item)) * InventoryPanel.CELL + Vector2.ONE * 8.0


func _click(at: Vector2, with_shift: bool, down: bool = true) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.shift_pressed = with_shift
	panel._gui_input(event)


func _right_click(at: Vector2) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.position = at
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = true
	panel._gui_input(event)


func _press(display: MapDisplay, action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	display._unhandled_input(event)

class_name Round11Tests
extends RefCounted
## Map floors and speed, the flintlock pistol, two-handed holds and the tooltips of the stats page.

const SPOT: Vector3 = Vector3(-22.0, 0.05, 40.0)
const HOUSE: Vector3 = Vector3(28.0, 0.05, -40.0)

var t: TestRunner
var items: ItemTests
var player: Player
var real: AttributeConfig


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player
	real = load("res://resources/attribute_config.tres") as AttributeConfig


func run() -> void:
	t.use_config(TestRunner.neutral_config())
	await _test_floors()
	_test_floor_rules()
	_test_map_work()
	await _test_flintlock()
	await _test_two_hands()
	await _test_tooltips()
	await _test_attribute_tooltips()
	await _test_hover()
	t.use_config(TestRunner.neutral_config())
	items.clear()
	player.queue_class(&"assassin")
	await t.place(SPOT)


# --- Map ---

func _test_floors() -> void:
	var display: MapDisplay = player.get_parent().get_node("MapDisplay") as MapDisplay
	var view: MapView = display.get_node("Small") as MapView
	var room: Color = _color_of("chimney")
	var roof: Color = _color_of("platform")
	await t.place(HOUSE + Vector3(0.0, 3.4, 0.0))
	await t.step_until(func() -> bool: return display.map.is_up_to_date(), 120)
	await t.step(5)
	t.check("on the roof there is no floor", display.current_floor == null and view.floor_map == null, display.current_floor)
	t.check("and the map shows the roof", _same(display.map.color_at(Vector2(28.0, -40.0)), roof), display.map.color_at(Vector2(28.0, -40.0)))
	await t.place(HOUSE)
	await t.step(5)
	var inside: ExploredMap = display.map_of(display.current_floor)
	await t.step_until(func() -> bool: return inside.is_up_to_date(), 120)
	await t.step(5)
	t.check("inside, the house is a floor", display.current_floor != null and view.floor_map == inside, display.current_floor)
	t.check("whose map shows the room", _same(inside.color_at(Vector2(28.0, -40.0)), room), inside.color_at(Vector2(28.0, -40.0)))
	t.check("and only its box", inside.bounds.size.x < 10.0 and not inside.is_known(Vector2(40.0, -40.0)), inside.bounds)
	t.check("the map of the level still shows the roof", _same(display.map.color_at(Vector2(28.0, -40.0)), roof), "")
	var thing: WorldItem = WorldItem.spawn(player.get_parent(), ItemInstance.create(ItemTests.load_item("dagger")), HOUSE + Vector3(1.5, -0.05, -1.5), 300.0)
	view.map = ExploredMap.new(display.bounds)
	t.check("items inside are marked by what the floor knows", thing in view.items_to_draw(view.projection()), "")
	view.map = display.map
	thing.remove_from_group(WorldItem.GROUP)
	thing.queue_free()
	await t.place(SPOT)
	await t.step(3)
	t.check("outside again, no floor", display.current_floor == null and view.floor_map == null, "")


func _test_floor_rules() -> void:
	var outer: MapFloor = MapFloor.new()
	outer.size = Vector3(10.0, 3.0, 10.0)
	var inner: MapFloor = MapFloor.new()
	inner.size = Vector3(4.0, 3.0, 4.0)
	t.add_child(outer)
	t.add_child(inner)
	outer.global_position = Vector3(100.0, 0.0, 100.0)
	inner.global_position = Vector3(101.0, 0.0, 100.0)
	t.check("a floor contains what is in its box", outer.contains(Vector3(104.0, 0.05, 104.0)) and not outer.contains(Vector3(106.0, 0.05, 100.0)) and not outer.contains(Vector3(100.0, 3.5, 100.0)), "")
	t.check("of two, the smaller one counts", MapFloor.find_at(t.get_tree(), Vector3(101.0, 0.05, 100.0)) == inner and MapFloor.find_at(t.get_tree(), Vector3(96.0, 0.05, 100.0)) == outer, "")
	t.check("its rays stay inside it", is_equal_approx(outer.top(), 3.0) and outer.bottom() < 0.0, "")
	outer.free()
	inner.free()


func _test_map_work() -> void:
	var map: ExploredMap = ExploredMap.new(Rect2(-60.0, -60.0, 120.0, 120.0))
	# Open ground without floor patches.
	map.explore(Vector2(0.1, 30.1), 6.0)
	var known: int = map._known.count(1)
	map.explore(Vector2(1.9, 31.9), 6.0)
	t.check("no exploring without entering another cell", map._known.count(1) == known, [known, map._known.count(1)])
	map.explore(Vector2(2.1, 31.9), 6.0)
	t.check("but in the next one", map._known.count(1) > known, "")
	for i: int in ExploredMap.UPLOAD_EVERY - 1:
		map.process(player.get_world_3d(), t.get_tree(), 1)
	t.check("the picture is not uploaded every tick", map.uploads == 0, map.uploads)
	map.process(player.get_world_3d(), t.get_tree(), 1)
	t.check("but now and then", map.uploads == 1, map.uploads)
	map.process(player.get_world_3d(), t.get_tree(), 10000)
	t.check("and once everything is drawn", map.uploads == 2 and map.is_up_to_date(), map.uploads)
	t.check("colours are looked up once per thing", not map._colors.is_empty() and map._colors.size() < 10, map._colors.size())


# --- Flintlock and hands ---

func _test_flintlock() -> void:
	var pistol: WeaponData = ItemTests.load_item("flintlock") as WeaponData
	t.check("the flintlock is a one-handed pistol", not pistol.is_two_handed() and pistol.grid_size == Vector2i(1, 2), pistol.grid_size)
	player.queue_class(&"ranger")
	await t.place(SPOT)
	items.clear()
	items.wear("flintlock", Equipment.Slot.WEAPON_RIGHT)
	items.wear("flintlock", Equipment.Slot.WEAPON_LEFT)
	t.check("two can be held", player.combat.weapon_in(CombatController.Hand.RIGHT) == pistol and player.combat.weapon_in(CombatController.Hand.LEFT) == pistol, "")
	var hands: Array[int] = []
	var listen: Callable = func(hand: CombatController.Hand, _attack: AttackData) -> void: hands.append(hand)
	player.combat.attack_started.connect(listen)
	for i: int in 2:
		t.input.attack = true
		await t.step(2)
		t.input.attack = false
		await t.step(90)
	player.combat.attack_started.disconnect(listen)
	t.check("and they take turns", hands == [0, 1], hands)
	items.clear()


func _test_two_hands() -> void:
	player.queue_class(&"tank")
	await t.place(SPOT)
	items.clear()
	items.wear("maul")
	var right: FloatingHand = player.get_node("HandRight") as FloatingHand
	var left: FloatingHand = player.get_node("HandLeft") as FloatingHand
	var maul: WeaponData = ItemTests.load_item("maul") as WeaponData
	await t.step(40)
	t.check("the other hand holds the maul too", left.global_position.distance_to(right.global_transform * maul.off_hand_point) < 0.01, left.global_position.distance_to(right.global_transform * maul.off_hand_point))
	var front: Vector3 = (right.global_position - player.global_position) * Vector3(1.0, 0.0, 1.0)
	t.check("in front of the body", front.dot(Vector3(t.input.aim.x, 0.0, t.input.aim.y)) > 0.25 and absf(front.dot(Vector3(-t.input.aim.y, 0.0, t.input.aim.x))) < 0.35, front)
	var before: Vector3 = player.global_position
	t.input.attack = true
	await t.step(14)
	t.check("also in the middle of a swing", player.combat.current != null and left.global_position.distance_to(right.global_transform * maul.off_hand_point) < 0.01, "")
	t.input.attack = false
	await t.step(60)
	t.check("the hands never move the body", player.global_position.distance_to(before) < 0.01, player.global_position - before)
	for name: String in ["twig_bow", "crossbow", "staff"]:
		items.clear()
		items.wear(name)
		await t.step(20)
		var point: Vector3 = (ItemTests.load_item(name) as WeaponData).off_hand_point
		t.check("both hands hold the %s" % name, point != Vector3.ZERO and left.global_position.distance_to(right.global_transform * point) < 0.01, "")
	items.clear()
	items.wear("short_sword")
	await t.step(40)
	t.check("with one-handed weapons the other hand is free", left.global_position.distance_to(right.global_position) > 0.5, left.global_position.distance_to(right.global_position))
	items.clear()
	var odd: WeaponData = ItemTests.load_item("short_sword").duplicate() as WeaponData
	odd.off_hand_point = Vector3(0.0, 0.0, -0.3)
	var odd_item: ItemInstance = ItemInstance.create(odd)
	player.inventory.pick_up(odd_item)
	player.inventory.apply(InventoryCommand.to_slot(odd_item, Equipment.Slot.WEAPON_RIGHT))
	await t.step(30)
	t.check("even if it names a point", left.global_position.distance_to(right.global_transform * odd.off_hand_point) > 0.3, "")
	items.clear()


# --- Tooltips ---

func _test_tooltips() -> void:
	t.use_config(real)
	player.queue_class(&"caster")
	await t.place(SPOT)
	player.progression.queue_level(10)
	await t.step(3)
	items.clear()
	items.wear("brass_bell")
	items.wear("staff")
	for row: CharacterSheet.Row in CharacterSheet.rows(player):
		var tip: CharacterSheet.Tip = CharacterSheet.tip(player, row)
		if tip.title.is_empty() or (tip.parts.is_empty() and tip.text.is_empty()):
			t.check("the row %s has a tooltip" % row.label, false, tip.title)
	t.check("every row has a tooltip", true, "")
	var gloop: CharacterSheet.Tip = CharacterSheet.tip(player, _row("Gloop"))
	t.check("gloop: base, attributes and gear", gloop.part("Base").amount == 50.0 and gloop.part("From Viscosity") != null and is_equal_approx(gloop.part("From gear").amount, 22.0), [gloop.part("Base").amount, gloop.part("From gear")])
	t.check("which add up to the maximum", is_equal_approx(_sum_before(gloop, "Total"), player.stats.total_max_gloop()), _sum_before(gloop, "Total"))
	t.check("and the regeneration is explained too", gloop.part("Per second") != null, "")
	var health: CharacterSheet.Tip = CharacterSheet.tip(player, _row("Health"))
	t.check("health adds up", is_equal_approx(_sum_before(health, "Total"), player.stats.total_max_health()), _sum_before(health, "Total"))
	var bonus: StatBonuses = StatBonuses.new()
	bonus.dodge_chance = 0.9
	var fizzy: StatusData = StatusData.new()
	fizzy.id = &"dodgy"
	fizzy.bonuses = bonus
	player.statuses.apply(fizzy)
	var dodge: CharacterSheet.Tip = CharacterSheet.tip(player, _row("Dodge chance"))
	var raw: CharacterSheet.Part = dodge.part("Before the curve")
	t.check("dodge shows buffs and the share before its curve", is_equal_approx(dodge.part("From buffs").amount, 0.9) and raw != null and raw.amount >= 0.9 and dodge.text.contains("50%"), dodge.parts.size())
	player.statuses.clear()
	var weapon: CharacterSheet.Tip = CharacterSheet.tip(player, _row("Right hand"))
	t.check("a weapon: its base and its attributes", is_equal_approx(weapon.part("Base").amount, CombatTests.hit_of("staff")) and is_equal_approx(weapon.part("Total").amount, player.combat.total_damage((ItemTests.load_item("staff") as WeaponData).primary, player.combat.item_in(CombatController.Hand.RIGHT))), weapon.parts.size())
	var level: CharacterSheet.Tip = CharacterSheet.tip(player, CharacterSheet.record_rows(player)[0])
	t.check("the level: what the next one adds", is_equal_approx(level.part("Viscosity").amount, 50.0 * 0.75 / 19.0), level.part("Viscosity"))


func _test_attribute_tooltips() -> void:
	player.queue_class(&"assassin")
	await t.place(SPOT)
	player.progression.queue_level(20)
	await t.step(3)
	items.clear()
	items.wear("dagger")
	var elasticity: CharacterSheet.Tip = CharacterSheet.tip(player, _row("Elasticity"))
	t.check("elasticity names the class action", is_equal_approx(elasticity.part("Dash").amount, 30.0 * 0.012) and elasticity.text.contains("200 points"), elasticity.parts.size())
	var dexterity: CharacterSheet.Tip = CharacterSheet.tip(player, _row("Dexterity"))
	var per_point: float = (ItemTests.load_item("dagger") as WeaponData).scaling.dexterity
	t.check("dexterity: speed, dodge and the dagger", is_equal_approx(dexterity.part("Dodge chance").amount, 46.0 * 0.005) and dexterity.part("Dagger") != null and absf(dexterity.part("Dagger").amount - 46.0 * per_point) < 0.6, [dexterity.part("Dodge chance").amount, dexterity.part("Dagger").amount if dexterity.part("Dagger") != null else -1.0])
	t.check("and where the points come from", dexterity.part("From class and level").amount == 46.0 and dexterity.part("At level 20") == null, "")
	player.queue_class(&"ranger")
	await t.place(SPOT)
	player.progression.queue_level(20)
	await t.step(3)
	var stride: ClassAction = player.action.action
	var from_action: StatBonuses = player.bonus_sources()[stride.display_name]
	t.check("the class action is a source, as strong as Elasticity makes it", is_equal_approx(from_action.move_speed, stride.bonuses.move_speed * player.stats.total_action_strength()) and player.stats.total_action_strength() > 1.3, from_action.move_speed)
	player.queue_class(&"assassin")
	await t.place(SPOT)
	player.progression.queue_level(20)
	await t.step(3)
	var might: CharacterSheet.Tip = CharacterSheet.tip(player, _row("Might"))
	t.check("might: size without its base", is_equal_approx(might.part("Size and reach").amount, player.attributes.config.size_of(12.0)), might.part("Size and reach").amount)
	items.clear()


func _test_hover() -> void:
	# Since round 25 the stats are on the inventory's Character page.
	var screen: InventoryScreen = player.get_parent().get_node("InventoryScreen") as InventoryScreen
	var panel: InventoryPanel = screen.get_node("Panel") as InventoryPanel
	panel.tab = InventoryPanel.Tab.CHARACTER
	panel.stats_group = 4
	screen.set_open(true)
	await t.step(40)
	var offset: Vector2 = CharacterPage.stats_offset(player)
	var rows: Array[CharacterSheet.Row] = StatsPage.laid_out(player, 4)
	var inside: bool = true
	for row: CharacterSheet.Row in rows:
		var found: CharacterSheet.Row = CharacterPage.row_at(player, offset + Vector2(40.0, row.top + 5.0), 4)
		inside = inside and found != null and found.label == row.label
		var tip: CharacterSheet.Tip = CharacterSheet.tip(player, row)
		var box: Rect2 = Rect2(panel.tooltip_corner(row, tip), Vector2(StatTooltip.WIDTH, StatTooltip.height_of(tip)))
		inside = inside and Rect2(Vector2.ZERO, panel.size).encloses(box) and box.end.x <= panel.origin().x
	t.check("every stat is found under the mouse, and its tooltip stands left of the inventory", inside, "")
	t.check("nothing between the rows", CharacterPage.row_at(player, offset + Vector2(40.0, 2.0), 4) == null, "")
	screen.set_open(false)
	panel.tab = InventoryPanel.Tab.GEAR
	await t.step(2)


# --- Helpers ---

func _row(label: String) -> CharacterSheet.Row:
	for row: CharacterSheet.Row in CharacterSheet.rows(player):
		if row.label == label:
			return row
	return null


## Sum of the amounts before the first part with a label.
func _sum_before(tip: CharacterSheet.Tip, label: String) -> float:
	var sum: float = 0.0
	for part: CharacterSheet.Part in tip.parts:
		if part.label == label:
			break
		if not is_nan(part.amount):
			sum += part.amount
	return sum


func _color_of(material: String) -> Color:
	var shader_material: ShaderMaterial = load("res://resources/materials/%s.tres" % material) as ShaderMaterial
	return shader_material.get_shader_parameter(&"base_color")


## Map colours are shaded by height and edges, so only the hue is compared.
func _same(a: Color, b: Color) -> bool:
	return a.a > 0.5 and absf(a.h - b.h) < 0.04

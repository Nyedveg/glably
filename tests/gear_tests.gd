class_name GearTests
extends RefCounted
## Sets and how they look, artifacts, their skins, and hats.

const ARENA: Vector3 = Vector3(-18.0, 0.05, 38.0)
const RAIN: Array[String] = ["rain_hood", "rain_coat", "rain_glove", "rain_drop"]
const TROPHY: Array[String] = ["trophy_cup", "trophy_plaque", "trophy_handle", "trophy_ribbon"]
const HATS: Array[String] = [
	"dented_bucket", "flower_pot", "borrowed_shell", "birds_nest", "frying_pan", "candle_stub", "weather_vane", "paper_boat", "bed_spring", "stump_and_axe",
]

var t: TestRunner
var items: ItemTests
var inventory: Inventory
var stats: Stats
var motor: MovementMotor


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	inventory = t.player.inventory
	stats = t.player.stats
	motor = t.motor


func run() -> void:
	t.use_config(TestRunner.neutral_config())
	t.player.queue_class(&"rogue")
	await t.place(ARENA)
	items.clear()
	_test_set_definitions()
	_test_set_bonuses()
	_test_set_tier()
	_test_set_tooltip()
	await _test_free_wall_jumps()
	await _test_rain_looks()
	_test_rainman_runs()
	await _test_rainman_strikes()
	await _test_rainman_targets()
	await _test_rainman_follows()
	await _test_golden_looks()
	_test_effects_run()
	await _test_kick()
	await _test_kick_in_the_air()
	await _test_momentum()
	await _test_loose()
	_test_skin_rolls()
	_test_skin_looks()
	await _test_skin_is_kept()
	await _test_bodies()
	await _test_accessories()
	_test_icons()
	await _test_hats()
	items.clear()
	t.player.queue_class(&"rogue")
	await t.place(ARENA)
	items.clear()


# --- Sets ---

func _test_set_definitions() -> void:
	for item_set: ItemSet in ItemSetRegistry.all():
		for id: StringName in item_set.pieces:
			var data: ItemData = ItemTests.load_item(id)
			t.check("%s belongs to %s" % [id, item_set.display_name], data != null and data.category == ItemData.Category.SET and ItemSetRegistry.find_for(id) == item_set, "")
		var counts: Array[int] = []
		for bonus: SetBonus in item_set.bonuses:
			counts.append(bonus.pieces)
		t.check("%s gives something for 2, 3 and 4 pieces" % item_set.display_name, item_set.pieces.size() == 4 and (counts == [2, 3, 4] or (counts == [2, 3] and item_set.buff != null)), counts)
		if item_set.buff != null:
			t.check("%s: the buff has a name and says what it does" % item_set.display_name, not item_set.buff.display_name.is_empty() and not item_set.buff.description.is_empty(), "")
		t.check("%s changes the looks" % item_set.display_name, item_set.appearance != null, "")
	t.check("other items are in no set", ItemSetRegistry.find_for(&"dagger") == null, "")


func _test_set_bonuses() -> void:
	items.clear()
	var gloop: Array[float] = []
	var regen: Array[float] = []
	for id: String in RAIN:
		items.wear(id)
		gloop.append(stats.total_max_gloop())
		regen.append(stats.gloop_regen_rate())
	t.check("two pieces add gloop", gloop == [100.0, 115.0, 115.0, 137.0], gloop)
	t.check("three add regeneration", regen == [4.0, 4.0, 6.0, 6.0], regen)
	t.check("wall jumps cost what they always did", motor.wall_jump_price == 1.0, motor.wall_jump_price)
	t.check("now it is complete", inventory.complete_set() != null and inventory.complete_set().id == &"rain", "")
	inventory.apply(InventoryCommand.to_bag(inventory.equipment.get_item(Equipment.Slot.HAT)))
	t.check("without one piece it is less", stats.gloop_regen_rate() == 6.0 and inventory.complete_set() == null, stats.gloop_regen_rate())
	items.clear()
	t.check("and without all nothing", stats.total_max_gloop() == 100.0 and stats.gloop_regen_rate() == 4.0, stats.total_max_gloop())
	items.wear("rain_drop", Equipment.Slot.ACCESSORY_1)
	items.wear("rain_drop", Equipment.Slot.ACCESSORY_2)
	t.check("copies of a piece count once", stats.total_max_gloop() == 144.0 and inventory.worn_pieces(ItemSetRegistry.find_for(&"rain_drop")).size() == 1, stats.total_max_gloop())
	items.clear()
	items.wear("rain_hood")
	items.wear("trophy_plaque")
	t.check("pieces of different sets do not mix", stats.total_max_gloop() == 100.0 and stats.total_max_health() == 125.0, [stats.total_max_gloop(), stats.total_max_health()])
	items.give("rain_coat")
	t.check("pieces in the bag do not count", stats.total_max_gloop() == 100.0, stats.total_max_gloop())
	items.clear()


func _test_set_tier() -> void:
	items.clear()
	var rain: ItemSet = ItemSetRegistry.find_for(&"rain_hood")
	items.wear("rain_hood", InventoryCommand.ANY_SLOT, 13)
	items.wear("rain_coat", InventoryCommand.ANY_SLOT, 6)
	t.check("the lowest piece counts", inventory.set_quality(rain).rank == 6 and is_equal_approx(stats.total_max_gloop(), 100.0 + 15.0 * ItemQuality.all()[6].multiplier + 40.0 * ItemQuality.all()[6].tertiary), stats.total_max_gloop())
	items.wear("rain_glove", InventoryCommand.ANY_SLOT, 0)
	t.check("also if it comes later", inventory.set_quality(rain).rank == 0 and is_equal_approx(stats.total_max_gloop(), 115.0 + 40.0 * ItemQuality.all()[6].tertiary), stats.total_max_gloop())
	for ranks: Array in [[2, 7], [7, 2]]:
		items.clear()
		items.wear("rain_hood", InventoryCommand.ANY_SLOT, 8)
		items.wear("rain_drop", Equipment.Slot.ACCESSORY_1, ranks[0])
		items.wear("rain_drop", Equipment.Slot.ACCESSORY_2, ranks[1])
		t.check("of copies the best counts, in any order", inventory.set_quality(rain).rank == 7, inventory.set_quality(rain).rank)
	items.clear()
	t.check("without pieces it is the lowest", inventory.set_quality(rain) == ItemQuality.lowest(), "")


func _test_set_tooltip() -> void:
	items.clear()
	items.wear("rain_hood")
	var coat: ItemInstance = items.wear("rain_coat")
	var card: ItemCard = ItemCard.of(coat, t.player)
	t.check("the card counts pieces", card.item_set.id == &"rain" and card.set_worn == 2, card.set_worn)
	var texts: Dictionary[String, bool] = {}
	var pieces: Dictionary[String, int] = {}
	for line: ItemCard.SetLine in card.set_lines:
		texts[line.text] = line.is_active
		pieces[line.text] = line.pieces
	t.check("and tells reached bonuses from others", texts.get("+15 max gloop", false) and not texts.get("+2.0 gloop per second", true) and pieces["+15 max gloop"] == 2, texts)
	t.check("and the buff, with what it does", pieces.get("Rainman", 0) == 4 and not texts["Rainman"] and not texts.get("3 lightning damage each, every 1.5 s", true), texts)
	t.check("and that the looks change", pieces.get("Changes your looks", 0) == 4, texts)
	var first: ItemCard = ItemCard.of(items.give("rain_drop", 13), t.player)
	t.check("bonuses are those of the lowest worn piece", first.set_lines[0].text == "+15 max gloop", first.set_lines[0].text)
	var cup: ItemCard = ItemCard.of(items.give("trophy_cup", 13), t.player)
	t.check("without any, those of the item itself", cup.set_lines[0].text == "+80 max health", cup.set_lines[0].text)
	t.check("other items have no such lines", ItemCard.of(items.give("dagger"), t.player).item_set == null, "")
	items.wear("rain_glove")
	items.wear("rain_drop")
	var all_active: bool = true
	for line: ItemCard.SetLine in ItemCard.of(coat, t.player).set_lines:
		all_active = all_active and line.is_active
	t.check("with every piece all lines are lit", all_active, "")
	items.clear()


func _test_free_wall_jumps() -> void:
	items.clear()
	var hood: ItemData = ItemTests.load_item("rain_hood").duplicate() as ItemData
	hood.bonuses = StatBonuses.new()
	hood.bonuses.wall_jump_discount = 1.0
	var item: ItemInstance = ItemInstance.create(hood)
	inventory.pick_up(item)
	inventory.apply(InventoryCommand.to_slot(item))
	t.check("gear can make wall jumps free", motor.wall_jump_price == 0.0, motor.wall_jump_price)
	await t.place(Vector3(28.95, 4.0, -23.0), false)
	await t.step_until(func() -> bool: return t.state() == MovementState.WALL_SLIDE, 30)
	stats.spend_gloop(stats.gloop)
	stats.gloop_regen_paused = true
	t.input.jump = true
	await t.step(2)
	t.check("then they need no gloop", t.player.velocity.x > 4.0, t.player.velocity)
	t.input.release_all()
	items.clear()
	stats.reset()


func _test_rain_looks() -> void:
	items.clear()
	await t.place(ARENA)
	var worn: EquipmentVisual = t.player.get_node("EquipmentVisual") as EquipmentVisual
	var visual: BlobVisual = t.player.get_node("BlobVisual") as BlobVisual
	for i: int in 3:
		items.wear(RAIN[i])
	t.check("an incomplete set changes nothing", worn._trail == null, "")
	items.wear(RAIN[3])
	t.check("a complete rain set leaves drops", worn._trail != null, "")
	t.check("but the body stays slime", visual.body_mesh.material_override == null, "")
	await t.step(5)
	t.check("not standing still", not worn._trail.is_leaving_drops(), "")
	t.input.move = TestRunner.EAST
	await t.step(20)
	t.check("but walking", worn._trail.is_leaving_drops() and worn._trail._drops.emitting, "")
	t.input.release_all()
	inventory.apply(InventoryCommand.to_bag(inventory.equipment.get_item(Equipment.Slot.HANDS)))
	t.check("taking a piece off ends it", worn._trail == null, "")
	items.clear()
	await t.step(2)


func _test_rainman_runs() -> void:
	items.clear()
	var effects: EffectRunner = t.player.effects
	for i: int in 3:
		items.wear(RAIN[i], InventoryCommand.ANY_SLOT, 6)
	t.check("three pieces give no buff", effects.all().is_empty() and effects.buffs().is_empty(), effects.all().size())
	var drop: ItemInstance = items.wear(RAIN[3], InventoryCommand.ANY_SLOT, 8)
	t.check("four give Rainman", effects.buffs().size() == 1 and effects.buffs()[0].display_name == "Rainman", effects.buffs().size())
	var rainman: MinionEffect = effects.buffs()[0] as MinionEffect
	t.check("with three clouds", rainman.positions.size() == 3, rainman.positions.size())
	t.check("of the lowest piece's tier", rainman.quality.rank == 6 and rainman.item == null, rainman.quality.rank)
	t.check("as an own copy", rainman != ItemSetRegistry.find_for(&"rain_hood").buff, "")
	items.wear("rain_hood", InventoryCommand.ANY_SLOT, 2)
	t.check("a swapped piece changes the tier, not the clouds", effects.buffs()[0] == rainman and rainman.quality.rank == 2, rainman.quality.rank)
	items.wear("leaf_pin")
	items.wear("downhill_stone")
	t.check("artifacts run beside it and are no buffs", effects.all().size() == 2 and effects.buffs().size() == 1, effects.all().size())
	var shown: EquipmentVisual = t.player.get_node("EquipmentVisual") as EquipmentVisual
	t.check("the clouds are seen", shown.visual_of(rainman) is RainClouds and shown._effects.size() == 1, shown._effects.size())
	var shown_buffs: BuffList = t.player.get_parent().get_node("Hud/Buffs") as BuffList
	t.check("the HUD names it", shown_buffs.names() == PackedStringArray(["Rainman"]), shown_buffs.names())
	inventory.apply(InventoryCommand.to_bag(drop))
	t.check("until it is gone", shown_buffs.names().is_empty(), shown_buffs.names())
	t.check("taking a piece off ends it", effects.buffs().is_empty() and shown._effects.is_empty(), effects.buffs().size())
	t.check("damage follows tier and viscosity", is_equal_approx(rainman.damage_for(ItemQuality.all()[0], null), 3.0) and is_equal_approx(rainman.damage_for(ItemQuality.all()[13], _viscosity(50.0)), (3.0 + 50.0 * 0.04) * 4.0), rainman.damage_for(ItemQuality.all()[13], _viscosity(50.0)))
	t.check("and is written down", "3 lightning damage each, every 1.5 s" in rainman.describe(ItemQuality.lowest(), null), rainman.describe(ItemQuality.lowest(), null))
	items.clear()


func _test_rainman_strikes() -> void:
	await t.place(ARENA)
	items.clear()
	var near: Stats = _target(ARENA + Vector3(4.0, 0.0, 0.0))
	var hits: Array[Array] = []
	near.damaged.connect(func(amount: float, type: DamageType.Kind, _critical: bool) -> void: hits.append([amount, type, t.player.tick]))
	for id: String in RAIN:
		items.wear(id)
	var rainman: MinionEffect = t.player.effects.buffs()[0] as MinionEffect
	var struck: Array[int] = []
	rainman.struck.connect(func(index: int, _target_point: Vector3) -> void: struck.append(index))
	await t.step(6 * 60)
	t.check("each cloud strikes every 1.5 s", hits.size() >= 11 and hits.size() <= 12 and struck.count(0) == struck.count(1) and absi(struck.count(0) - struck.count(2)) <= 1, [hits.size(), struck])
	t.check("for little lightning damage", not hits.is_empty() and is_equal_approx(float(hits[0][0]), 3.0) and hits[0][1] == DamageType.Kind.LIGHTNING, hits)
	var together: bool = false
	for i: int in range(1, hits.size()):
		together = together or int(hits[i][2]) - int(hits[i - 1][2]) < 20
	t.check("one after the other", not together, hits)
	t.check("the wearer is the attacker, and in combat", near.get_last_attacker() == t.player and stats.is_in_combat(), near.get_last_attacker())
	t.check("lightning is magic", DamageType.is_magic(DamageType.Kind.LIGHTNING) and DamageType.is_hit(DamageType.Kind.LIGHTNING), "")
	var clouds: RainClouds = (t.player.get_node("EquipmentVisual") as EquipmentVisual).visual_of(rainman) as RainClouds
	rainman.struck.emit(1, ARENA)
	t.check("a bolt is seen", clouds.is_striking(1) and not clouds.is_striking(0), "")
	var bolt: MeshInstance3D = clouds._bolts[1]
	var box: AABB = (bolt.global_transform * bolt.get_aabb()).grow(0.05)
	t.check("from the cloud to what it hit", box.has_point(ARENA) and box.has_point(clouds._clouds[1].global_position), box)
	await t.step(20)
	t.check("for a moment", not clouds.is_striking(1), "")
	near.get_parent().queue_free()
	items.clear()
	stats.reset()
	await t.step(2)


func _test_rainman_targets() -> void:
	await t.place(ARENA)
	items.clear()
	for id: String in RAIN:
		items.wear(id)
	var rainman: MinionEffect = t.player.effects.buffs()[0] as MinionEffect
	var far: Stats = _target(ARENA + Vector3(0.0, 0.0, 9.5))
	var ally: Stats = _target(ARENA + Vector3(2.0, 0.0, 0.0))
	ally.team = &"players"
	var dead: Stats = _target(ARENA + Vector3(-2.0, 0.0, 0.0))
	dead.take_damage(1000.0)
	await t.step(200)
	t.check("not what is too far, an ally or down", far.health == 100.0 and ally.health == 100.0, [far.health, ally.health])
	t.check("so there is no combat", not stats.is_in_combat(), stats.combat_left)
	var middle: Stats = _target(ARENA + Vector3(0.0, 0.0, 6.5))
	var closest: Stats = _target(ARENA + Vector3(0.0, 0.0, -3.0))
	await t.step(3)
	t.check("waiting clouds strike at once, the nearest first", closest.health < 92.0 and middle.health == 100.0, [closest.health, middle.health])
	closest.get_parent().queue_free()
	await t.step(120)
	t.check("then the next one", middle.health < 100.0, middle.health)
	middle.get_parent().queue_free()
	await t.step(2)
	# Behind the single wall, which is 1 m thick.
	var wall_side: Vector3 = Vector3(29.6, 0.05, -23.0)
	await t.place(wall_side)
	var hidden: Stats = _target(Vector3(25.9, 0.05, -23.0))
	await t.step(200)
	var position_in_wall: Vector3 = rainman.positions[0]
	t.check("not what the wearer cannot see, even if a cloud is close", hidden.health == 100.0 and position_in_wall.distance_to(hidden.get_parent().global_position) < rainman.reach, [hidden.health, position_in_wall])
	for victim: Stats in [far, ally, dead, hidden]:
		victim.get_parent().queue_free()
	items.clear()
	stats.reset()
	await t.step(2)


func _test_rainman_follows() -> void:
	items.clear()
	var tracks: Array[PackedVector3Array] = []
	for run_index: int in 2:
		await t.place(ARENA)
		items.clear()
		for id: String in RAIN:
			items.wear(id)
		var rainman: MinionEffect = t.player.effects.buffs()[0] as MinionEffect
		t.player.effects.reset()
		var track: PackedVector3Array = []
		t.input.move = TestRunner.EAST
		for i: int in 60:
			await t.step(1)
			track.append(rainman.positions[1])
		t.input.release_all()
		tracks.append(track)
		if run_index == 0:
			var lag: float = t.player.global_position.x - (rainman.positions[0].x + rainman.positions[1].x + rainman.positions[2].x) / 3.0
			t.check("clouds follow with a delay", lag > 0.3 and lag < 3.0, lag)
			await t.step(90)
			var settled: bool = true
			for place: Vector3 in rainman.positions:
				var from: Vector3 = place - t.player.global_position
				settled = settled and absf(Vector2(from.x, from.z).length() - 1.15) < 0.15 and absf(from.y - 1.9) < 0.05
			t.check("and circle around a standing wearer", settled, rainman.positions)
	t.check("the same input gives the same clouds", tracks[0] == tracks[1], "")
	var clouds: MinionEffect = t.player.effects.buffs()[0] as MinionEffect
	t.player.global_position += Vector3(0.0, 0.0, -30.0)
	await t.step(2)
	t.check("they jump after someone far away", clouds.positions[0].distance_to(t.player.global_position) < 4.0, clouds.positions[0])
	await t.place(ARENA)
	t.check("and are there after a respawn", clouds.positions[0].distance_to(t.player.global_position) < 3.0 and clouds._waits[0] > 0.2, clouds.positions[0])
	items.clear()
	await t.step(2)


## Something to hit, with 100 health.
func _target(where: Vector3) -> Stats:
	var dummy: Node3D = CombatTests.DUMMY_SCENE.instantiate() as Node3D
	dummy.position = where
	t.player.get_parent().add_child(dummy)
	dummy.reset_physics_interpolation()
	var target: Stats = Stats.find_in(dummy)
	target.health_regen = 0.0
	(dummy as TrainingDummy).recover_time = 1000.0
	return target


func _viscosity(points: float) -> AttributeValues:
	var values: AttributeValues = AttributeValues.new()
	values.viscosity = points
	return values


func _test_golden_looks() -> void:
	var gold: ShaderMaterial = load("res://resources/materials/gold.tres") as ShaderMaterial
	var visual: BlobVisual = t.player.get_node("BlobVisual") as BlobVisual
	for id: StringName in [&"rogue", &"wizard", &"knight", &"brute"]:
		t.player.queue_class(id)
		await t.place(ARENA)
		items.clear()
		t.check("a %s is slime" % id, visual.body_mesh.material_override == null, "")
		for piece: String in TROPHY:
			items.wear(piece)
		var material: ShaderMaterial = visual.body_mesh.material_override as ShaderMaterial
		t.check("a complete trophy set makes a golden %s" % id, material != null and material.shader == gold.shader, material)
		t.check("with the edges of its body", material.get_shader_parameter(&"faceted") == (id in [&"wizard", &"knight"]), material.get_shader_parameter(&"faceted"))
	inventory.apply(InventoryCommand.to_bag(inventory.equipment.get_item(Equipment.Slot.HANDS)))
	t.check("taking a piece off brings the slime back", visual.body_mesh.material_override == null, "")
	for piece: String in TROPHY:
		items.wear(piece)
	t.player.queue_class(&"rogue")
	await t.place(ARENA)
	t.check("so does another class, which has no items", visual.body_mesh.material_override == null, "")
	t.check("trophies give no buff", ItemSetRegistry.find_for(&"trophy_cup").buff == null, "")
	var hand: FloatingHand = t.player.get_node("HandRight") as FloatingHand
	items.clear()
	visual.set_body_material(gold)
	await t.step(2)
	t.check("default hands follow the body", (hand._model as MeshInstance3D).material_override == visual.body_mesh.material_override and visual.body_mesh.material_override != null, "")
	visual.set_body_material(null)
	await t.step(2)
	t.check("and back", (hand._model as MeshInstance3D).material_override == null, "")


# --- Artifacts ---

func _test_effects_run() -> void:
	items.clear()
	var effects: EffectRunner = t.player.effects
	t.check("no effects without artifacts", effects.all().is_empty() and effects.push_factor() == 1.0, effects.all().size())
	var stone: ItemInstance = items.give("downhill_stone")
	t.check("not while in the bag", effects.all().is_empty(), "")
	inventory.apply(InventoryCommand.to_slot(stone))
	var running: ItemEffect = effects.all()[0]
	t.check("worn artifacts have an effect", running is MomentumEffect and running.player == t.player and running.item == stone, running)
	t.check("as an own copy", running != stone.data.effect, "")
	items.wear("leaf_pin")
	t.check("which stays while other things change", effects.all()[0] == running, "")
	var second: ItemInstance = items.wear("downhill_stone", InventoryCommand.ANY_SLOT, 5)
	t.check("the same artifact twice counts once", effects.all().size() == 1 and inventory.equipment.slot_of(second) >= 0, effects.all().size())
	items.wear("baggy_skin")
	t.check("different ones together", effects.all().size() == 2, effects.all().size())
	inventory.apply(InventoryCommand.to_bag(stone))
	t.check("the other copy goes on", effects.all().size() == 2, effects.all().size())
	inventory.apply(InventoryCommand.to_bag(second))
	t.check("taking it off ends it", effects.all().size() == 1 and effects.all()[0] is LooseEffect, effects.all().size())
	items.clear()
	t.check("all of them", effects.all().is_empty(), "")


func _test_kick() -> void:
	await t.place(ARENA)
	items.clear()
	items.wear("kicking_crossbow")
	t.input.look = Vector3(0.0, 0.0, -1.0)
	await _shoot()
	t.check("a shot throws the other way", absf(t.player.velocity.z - 11.0) < 1.2, t.player.velocity)
	await t.place(ARENA)
	t.input.look = Vector3.DOWN
	await _shoot()
	t.check("down throws up", t.player.velocity.y > 9.0 and t.state() == MovementState.AIRBORNE, t.player.velocity)
	items.clear()
	await t.place(ARENA)
	items.wear("kicking_crossbow")
	inventory.apply(InventoryCommand.to_bag(inventory.equipment.get_item(Equipment.Slot.WEAPON_RIGHT)))
	items.wear("crossbow")
	t.input.look = Vector3(0.0, 0.0, -1.0)
	await _shoot()
	t.check("other crossbows do not", t.player.velocity.length() < 0.5, t.player.velocity)
	items.clear()
	await t.place(ARENA)
	items.wear("kicking_crossbow")
	t.input.look = Vector3(0.0, 0.0, -1.0)
	for source: ItemInstance in [null, ItemInstance.create(ItemTests.load_item("scroll_of_fireball"))]:
		t.player.combat.prime((load("res://resources/spells/fireball.tres") as PrimeAttackSpell).attack, source)
		await _shoot()
		t.check("spells do not kick, even with it in hand", t.player.velocity.length() < 0.5 and t.player.combat.primed == null, t.player.velocity)
		await t.step(60)
	items.clear()


func _test_kick_in_the_air() -> void:
	await t.place(ARENA + Vector3.UP * 300.0, false)
	items.clear()
	var crossbow: ItemInstance = items.wear("kicking_crossbow")
	t.input.look = Vector3(0.0, 0.0, -1.0)
	var kicks: Array[float] = []
	for i: int in 3:
		var before: float = t.player.velocity.z
		await _shoot()
		kicks.append(t.player.velocity.z - before)
		# A slow weapon: one shot a second.
		await t.step(70)
	t.check("the first kick in the air is already weaker if put on there", kicks[0] < 7.0 and kicks[0] > 4.0, kicks)
	t.check("each further one kicks half as hard", absf(kicks[1] / kicks[0] - 0.5) < 0.12 and absf(kicks[2] / kicks[1] - 0.5) < 0.15, kicks)
	await t.place(ARENA + Vector3.UP * 300.0, false)
	t.check("a respawn renews it", (t.player.effects.all()[0] as KickEffect)._strength == 1.0, (t.player.effects.all()[0] as KickEffect)._strength)
	await t.place(ARENA)
	t.input.look = Vector3.DOWN
	await _shoot()
	t.check("a kick from the ground weakens the next", (t.player.effects.all()[0] as KickEffect)._strength == 0.5, "")
	await t.step_until(func() -> bool: return motor.on_floor, 200)
	await t.step(2)
	t.check("the ground renews it", (t.player.effects.all()[0] as KickEffect)._strength == 1.0, (t.player.effects.all()[0] as KickEffect)._strength)
	await t.place(ARENA + Vector3.UP * 30.0, false)
	inventory.apply(InventoryCommand.to_bag(crossbow))
	inventory.apply(InventoryCommand.to_slot(crossbow))
	t.check("taking it off and on does not", (t.player.effects.all()[0] as KickEffect)._strength == 0.5, (t.player.effects.all()[0] as KickEffect)._strength)
	# The fastest shooter, always down: must not stay up.
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	items.clear()
	t.player.progression.queue_level(20)
	await t.place(ARENA)
	items.wear("baggy_skin")
	items.wear("kicking_crossbow")
	t.input.look = Vector3.DOWN
	t.input.attack = true
	var ticks: int = 0
	await t.step(20)
	while not motor.on_floor and ticks < 900:
		ticks += 1
		await t.step(1)
	t.input.release_all()
	t.check("nobody flies forever, not even with a baggy skin", ticks < 400, ticks)
	items.clear()
	t.use_config(TestRunner.neutral_config())
	await t.place(ARENA)


func _test_momentum() -> void:
	await t.place(ARENA)
	items.clear()
	items.wear("downhill_stone")
	items.wear("short_sword")
	var sword: AttackData = (ItemTests.load_item("short_sword") as WeaponData).primary
	var shot: AttackData = (ItemTests.load_item("crossbow") as WeaponData).primary
	var effects: EffectRunner = t.player.effects
	t.check("weak standing still", is_equal_approx(effects.damage_factor(sword), 0.6), effects.damage_factor(sword))
	t.player.velocity = Vector3(6.0, 0.0, 8.0)
	t.check("stronger with speed", absf(effects.damage_factor(sword) - 1.3) < 0.01, effects.damage_factor(sword))
	t.check("shots stay the same", effects.damage_factor(shot) == 1.0, effects.damage_factor(shot))
	t.player.velocity = Vector3(0.0, 0.0, 80.0)
	t.check("up to a limit", is_equal_approx(effects.damage_factor(sword), 2.2), effects.damage_factor(sword))
	var dummy: Node3D = CombatTests.DUMMY_SCENE.instantiate() as Node3D
	await t.place(ARENA)
	dummy.position = ARENA + Vector3(0.0, 0.0, -1.2)
	t.player.get_parent().add_child(dummy)
	await t.step(2)
	await _shoot()
	await t.step(30)
	# The stone adds 2 Dexterity, which the sword does not use.
	t.check("hits follow it", absf(100.0 - Stats.find_in(dummy).health - CombatTests.hit_of("short_sword") * 0.6) < 0.05, 100.0 - Stats.find_in(dummy).health)
	dummy.queue_free()
	items.clear()
	await t.step(2)


func _test_loose() -> void:
	items.clear()
	var speeds: Array[float] = []
	for is_worn: bool in [false, true]:
		await t.place(ARENA)
		if is_worn:
			items.wear("baggy_skin")
		Knockback.explode(t.player.get_world_3d(), t.player.position + Vector3(0.9, 0.2, 0.3), 3.0, 10.0)
		await t.step(2)
		speeds.append(t.player.velocity.length())
	t.check("a baggy skin doubles pushes", absf(speeds[1] / speeds[0] - 2.0) < 0.15 and speeds[0] > 4.0, speeds)
	t.check("and protects, with a little reduction only from S", is_equal_approx(stats.total_damage_reduction(), 0.0) and stats.total_max_armor() == 30.0, [stats.total_damage_reduction(), stats.total_max_armor()])
	(t.player.effects.all()[0] as LooseEffect).factor = 0.1
	t.check("no effect can weaken a push", t.player.effects.push_factor() == 1.0, t.player.effects.push_factor())
	items.clear()
	t.check("without it pushes are normal", t.player.effects.push_factor() == 1.0, t.player.effects.push_factor())
	await t.place(ARENA)


# --- Skins ---

func _test_skin_rolls() -> void:
	var data: ItemData = ItemTests.load_item("kicking_crossbow")
	var first: Array[int] = _roll_patterns(data, 5, 40)
	t.check("same seed, same patterns", _roll_patterns(data, 5, 40) == first, "")
	t.check("another seed, others", _roll_patterns(data, 6, 40) != first, "")
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 3
	var counts: Array[int] = [0, 0, 0]
	var lowest: int = 100000
	var highest: int = -1
	for i: int in 6000:
		var item: ItemInstance = ItemInstance.create(data)
		item.roll_skin(random)
		counts[item.version] += 1
		lowest = mini(lowest, item.pattern)
		highest = maxi(highest, item.pattern)
	t.check("patterns go from 0 to 999", lowest >= 0 and lowest < 10 and highest > 990 and highest <= 999, [lowest, highest])
	t.check("rare versions are rare", counts[0] > 5200 and absi(counts[1] - 420) < 120 and absi(counts[2] - 60) < 35, counts)
	var state: int = random.state
	ItemInstance.create(ItemTests.load_item("dagger")).roll_skin(random)
	t.check("items without a skin roll nothing", random.state == state, "")
	var table: LootTable = LootTable.new()
	var entry: LootEntry = LootEntry.new()
	entry.item = data
	table.entries = [entry]
	table.amount = 30.0
	var patterns: Dictionary[int, bool] = {}
	for item: ItemInstance in table.roll(random, 0.0, 0.0):
		patterns[item.pattern] = true
	t.check("loot comes with a pattern", patterns.size() > 20, patterns.size())


func _test_skin_looks() -> void:
	for id: String in ["kicking_crossbow", "downhill_stone", "baggy_skin"]:
		var data: ItemData = ItemTests.load_item(id)
		var skin: ArtifactSkin = data.skin
		var plain: Node3D = data.model.instantiate() as Node3D
		var model: Node3D = _with_pattern(id, 417, 0).create_model()
		var dressed: int = 0
		var wrong: int = 0
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			var part: MeshInstance3D = node as MeshInstance3D
			var takes_skin: bool = part.mesh.surface_get_material(0) == ArtifactSkin.PLACEHOLDER
			if takes_skin and part.material_override is ShaderMaterial:
				dressed += 1
			elif takes_skin or part.material_override != null:
				wrong += 1
		t.check("%s shows its skin, and only on the parts for it" % id, dressed > 0 and wrong == 0, [dressed, wrong])
		t.check("%s: the definition stays as it is" % id, (plain.get_child(0) as MeshInstance3D).material_override == null, "")
		var same: ShaderMaterial = skin.create_material(417, 0)
		t.check("%s: the same pattern looks the same" % id, same.get_shader_parameter(&"cut") == skin.create_material(417, 0).get_shader_parameter(&"cut"), "")
		t.check("%s: another pattern is another piece" % id, same.get_shader_parameter(&"cut") != skin.create_material(418, 0).get_shader_parameter(&"cut"), "")
		t.check("%s: a rare version has other colours" % id, same.get_shader_parameter(&"color_a") != skin.create_material(417, 2).get_shader_parameter(&"color_a"), "")
		plain.free()
		model.free()
	t.check("the tooltip has the number", _with_pattern("baggy_skin", 7, 0).skin_title() == "Pattern 007", _with_pattern("baggy_skin", 7, 0).skin_title())
	t.check("and the name of a rare version", _with_pattern("baggy_skin", 417, 1).skin_title() == "Pattern 417, Koi", _with_pattern("baggy_skin", 417, 1).skin_title())
	t.check("others have none", ItemInstance.create(ItemTests.load_item("dagger")).skin_title().is_empty(), "")
	t.check("unknown versions count as normal", _with_pattern("baggy_skin", 1, 99).skin_title() == "Pattern 001" and _with_pattern("baggy_skin", 1, -4).data.skin.get_version(-4).title == "Hand-me-down", "")
	var first: ItemCard = ItemCard.of(_with_pattern("baggy_skin", 417, 2), t.player)
	t.check("rare versions stand out", first.is_rare_skin and first.skin_text.ends_with("Northern Lights"), first.skin_text)
	t.check("normal ones do not", not ItemCard.of(_with_pattern("baggy_skin", 417, 0), t.player).is_rare_skin, "")


func _test_skin_is_kept() -> void:
	await t.place(ARENA)
	items.clear()
	var stone: ItemInstance = _with_pattern("downhill_stone", 321, 2)
	inventory.pick_up(stone)
	t.player.queue_command(InventoryCommand.drop(stone))
	await t.step(3)
	var found: WorldItem = t.player.interactor.candidate
	t.check("a dropped skin stays the same", found != null and found.item.pattern == 321 and found.item.version == 2, "")
	items.clear()
	await t.step(2)
	var again: Array[int] = []
	for i: int in 2:
		var pickup: WorldItem = WorldItem.new()
		pickup.data = ItemTests.load_item("downhill_stone")
		pickup.position = Vector3(3.0, 0.0, 40.0)
		t.player.get_parent().add_child(pickup)
		again.append(pickup.item.pattern)
		pickup.remove_from_group(WorldItem.GROUP)
		pickup.queue_free()
	t.check("a place in a map always has the same skin", again[0] == again[1], again)
	await t.step(2)


func _test_bodies() -> void:
	items.clear()
	var visual: BlobVisual = t.player.get_node("BlobVisual") as BlobVisual
	for definition: CharacterClass in ClassRegistry.all():
		var body: Node3D = definition.body.instantiate() as Node3D
		t.check("%s: nothing but slime" % definition.id, body.get_child_count() == 1 and body.get_child(0).name == "Body", body.get_child_count())
		body.free()
	var armor: ItemInstance = _with_pattern("baggy_skin", 55, 1)
	inventory.pick_up(armor)
	inventory.apply(InventoryCommand.to_slot(armor))
	t.check("armor is not seen on the body", visual.body_mesh.material_override == null and visual._body.get_child_count() == 1, "")
	items.clear()
	await t.step(1)


func _test_accessories() -> void:
	var worn: EquipmentVisual = t.player.get_node("EquipmentVisual") as EquipmentVisual
	var visual: BlobVisual = t.player.get_node("BlobVisual") as BlobVisual
	var slots: Array[Equipment.Slot] = [Equipment.Slot.ACCESSORY_1, Equipment.Slot.ACCESSORY_2, Equipment.Slot.ACCESSORY_3]
	for id: StringName in [&"rogue", &"wizard", &"knight", &"brute", &"marksman"]:
		t.player.queue_class(id)
		await t.place(ARENA)
		items.clear()
		for slot: Equipment.Slot in slots:
			items.wear("glow_bead", slot)
		await t.step(60)
		var definition: CharacterClass = t.player.character_class
		for slot: Equipment.Slot in slots:
			var point: Vector3 = definition.accessory_points[slot - Equipment.Slot.ACCESSORY_1]
			# The bead has a radius of about 0.1; it and its drift must stay inside.
			var depth: float = _depth_in(id, point)
			t.check("%s: %s is inside the body" % [id, Equipment.Slot.keys()[slot]], depth > definition.accessory_room + 0.1 * definition.accessory_scale, depth)
		var apart: float = INF
		for i: int in 3:
			for j: int in i:
				apart = minf(apart, definition.accessory_points[i].distance_to(definition.accessory_points[j]))
		t.check("%s: they do not touch" % id, apart > 0.24 + definition.accessory_room, apart)
		var at: Transform3D = visual.body_transform(definition.accessory_points[0])
		var model: Node3D = worn._worn[Equipment.Slot.ACCESSORY_1]
		t.check("%s: shown at their points" % id, model.global_position.distance_to(at.origin) < definition.accessory_room * visual.current_size() + 0.02, model.global_position - at.origin)
		t.check("%s: in their size" % id, absf(model.global_basis.get_scale().x - visual.current_size() * definition.accessory_scale) < 0.02, model.global_basis.get_scale())
	t.player.queue_class(&"rogue")
	await t.place(ARENA)
	items.clear()
	items.wear("glow_bead", Equipment.Slot.ACCESSORY_1)
	await t.step(60)
	var still: float = worn.drift_of(Equipment.Slot.ACCESSORY_1).length()
	t.check("they hang calmly while standing", still > 0.0 and still < 0.06, still)
	t.input.move = TestRunner.EAST
	var furthest: float = 0.0
	var behind: float = 0.0
	for i: int in 30:
		await t.step(1)
		var drift: Vector3 = worn.drift_of(Equipment.Slot.ACCESSORY_1)
		furthest = maxf(furthest, drift.length())
		behind = minf(behind, drift.x)
	t.input.release_all()
	var room: float = t.player.character_class.accessory_room
	t.check("they lag behind when starting to walk", behind < -0.05, behind)
	t.check("but never leave the body", furthest <= room + 0.001, furthest)
	var collider: CapsuleShape3D = t.player.movement.collider.shape as CapsuleShape3D
	t.check("and change nothing else", is_equal_approx(collider.radius, t.config.collider_radius), collider.radius)
	inventory.apply(InventoryCommand.to_bag(inventory.equipment.get_item(Equipment.Slot.ACCESSORY_1)))
	t.check("taken off, they are gone", not worn._worn.has(Equipment.Slot.ACCESSORY_1) and worn.drift_of(Equipment.Slot.ACCESSORY_1) == Vector3.ZERO, "")
	items.clear()
	await t.step(2)


## How deep a point is inside the body of a class. Negative outside.
func _depth_in(id: StringName, point: Vector3) -> float:
	match id:
		&"rogue":
			return 0.55 - point.distance_to(Vector3(0.0, 0.55, 0.0))
		&"knight":
			var from: Vector3 = (point - Vector3(0.0, 0.48, 0.0)).abs()
			return 0.47 - maxf(from.x, maxf(from.y, from.z))
		&"wizard":
			var away: Vector3 = (point - Vector3(0.0, 0.65, 0.0)).abs()
			# Distance to the faces of an octahedron.
			return (1.0 - away.x / 0.68 - away.y / 0.65 - away.z / 0.68) / Vector3(1.0 / 0.68, 1.0 / 0.65, 1.0 / 0.68).length()
		&"marksman":
			var radius: float = lerpf(0.62, 0.04, (point.y - 0.015) / 1.25)
			# Distance to the slanted side or to the bottom.
			return minf((radius - Vector2(point.x, point.z).length()) * 1.25 / Vector2(1.25, 0.58).length(), point.y - 0.015)
	var ring: Vector2 = Vector2(point.x, point.y - 0.64)
	return 0.22 - Vector2(ring.length() - 0.42, point.z).length()


func _test_icons() -> void:
	var icons: ItemIcons = ItemIcons.new()
	t.add_child(icons)
	var one: Texture2D = icons.get_icon(_with_pattern("downhill_stone", 1, 0))
	t.check("every pattern has its own icon", icons.get_icon(_with_pattern("downhill_stone", 2, 0)) != one and icons.get_icon(_with_pattern("downhill_stone", 1, 1)) != one, "")
	t.check("which is made once", icons.get_icon(_with_pattern("downhill_stone", 1, 0)) == one, "")
	t.check("items without a skin share theirs", icons.get_icon(ItemInstance.create(ItemTests.load_item("dagger"))) == icons.get_icon(ItemInstance.create(ItemTests.load_item("dagger"))), "")
	for i: int in ItemIcons.MAX_SKINS + 10:
		icons.get_icon(_with_pattern("downhill_stone", 100 + i, 0))
	t.check("old icons of skins are thrown away", icons._viewports.size() <= ItemIcons.MAX_SKINS + 1 and icons._viewports.has("dagger"), icons._viewports.size())
	icons.queue_free()


# --- Hats ---

func _test_hats() -> void:
	items.clear()
	await t.place(ARENA)
	var worn: EquipmentVisual = t.player.get_node("EquipmentVisual") as EquipmentVisual
	var table: LootTable = load("res://resources/loot/dummy_loot.tres") as LootTable
	var in_loot: Array[StringName] = []
	for entry: LootEntry in table.entries:
		in_loot.append(entry.item.id)
	var bonuses_seen: Dictionary[String, String] = {}
	for id: String in HATS:
		var data: ItemData = ItemTests.load_item(id)
		t.check("%s is a hat" % id, data.kind == ItemData.Kind.HAT and data.category == ItemData.Category.REGULAR and not data.description.is_empty(), "")
		t.check("%s can drop" % id, StringName(id) in in_loot, "")
		var first: PackedStringArray = data.bonuses.describe()
		t.check("%s has some armor and one thing of its own, then an attribute, then one more" % id, data.bonuses.max_armor > 0.0 and first.size() <= 2 and data.bonuses.attributes == null and data.secondary.attributes.sum() == 5.0 and data.tertiary.describe().size() == 1, first)
		# Its own thing beside the armor. The Dented Bucket's is armor alone.
		var text: String = first[0]
		for line: String in first:
			if not line.ends_with(" armor"):
				text = line
		t.check("%s does something of its own" % id, not bonuses_seen.has(text), [id, bonuses_seen.get(text)])
		bonuses_seen[text] = id
		items.clear()
		var hat: ItemInstance = items.wear(id)
		t.check("%s can be worn" % id, inventory.equipment.slot_of(hat) == Equipment.Slot.HAT and worn._worn.has(Equipment.Slot.HAT), "")
		var model: Node3D = hat.create_model()
		var bounds: AABB = ItemIcons._bounds_of(model)
		model.free()
		t.check("%s sits on the head" % id, bounds.position.y > -0.25 and bounds.end.y > 0.15 and bounds.end.y < 0.95 and maxf(bounds.size.x, bounds.size.z) < 1.6, bounds)
	items.clear()
	t.check("and is gone when taken off", not worn._worn.has(Equipment.Slot.HAT), "")


# --- Helpers ---

func _with_pattern(id: String, pattern: int, version: int) -> ItemInstance:
	var item: ItemInstance = ItemInstance.create(ItemTests.load_item(id))
	item.pattern = pattern
	item.version = version
	return item


func _roll_patterns(data: ItemData, seed_value: int, count: int) -> Array[int]:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = seed_value
	var result: Array[int] = []
	for i: int in count:
		var item: ItemInstance = ItemInstance.create(data)
		item.roll_skin(random)
		result.append(item.pattern * 10 + item.version)
	return result


## Presses attack until the attack has happened.
func _shoot() -> void:
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step_until(func() -> bool: return t.player.combat._has_fired, 30)
	await t.step(1)

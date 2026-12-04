class_name ArmorTests
extends RefCounted
## Armor, combat time, reserved stats and the gloop cost of special attacks.

const SPOT: Vector3 = Vector3(-8.0, 0.05, 34.0)
const DUMMY_SCENE: PackedScene = preload("res://scenes/maps/training_dummy.tscn")

var t: TestRunner
var items: ItemTests
var stats: Stats


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	stats = t.player.stats


func run() -> void:
	t.use_config(TestRunner.neutral_config())
	stats.critical_chance = 0.0
	t.player.queue_class(&"assassin")
	await t.place(SPOT)
	items.clear()
	_test_absorbing()
	_test_order()
	_test_bounds()
	await _test_regeneration()
	await _test_combat_by_attacking()
	_test_combat_by_hits()
	await _test_respawn()
	await _test_hardness()
	_test_reserved()
	await _test_special_costs()
	items.clear()
	await t.step(2)


func _test_absorbing() -> void:
	var lone: Stats = _armored(50.0)
	var taken: Array[float] = []
	lone.damaged.connect(func(amount: float, _type: DamageType.Kind, _critical: bool) -> void: taken.append(amount))
	var breaks: Array[int] = [0]
	lone.armor_broken.connect(func() -> void: breaks[0] += 1)
	lone.take_damage(20.0)
	t.check("without hardness armor is worth as much as health", lone.armor == 30.0 and lone.health == 100.0, [lone.armor, lone.health])
	lone.take_damage(40.0)
	t.check("the rest goes on to health", lone.armor == 0.0 and lone.health == 90.0, [lone.armor, lone.health])
	lone.take_damage(10.0)
	t.check("then health takes it all", lone.health == 80.0, lone.health)
	t.check("damage is what both took together", taken == [20.0, 40.0, 10.0], taken)
	t.check("armor breaks once", breaks[0] == 1, breaks[0])
	lone.take_damage(500.0)
	t.check("a killing hit tells its whole damage, not only what was left", taken[3] == 500.0 and lone.is_dead(), taken[3])
	var strong: Stats = _armored(50.0, 1.0)
	strong.take_damage(60.0)
	t.check("at double strength a point takes two damage", strong.armor == 20.0 and strong.health == 100.0, [strong.armor, strong.health])
	strong.take_damage(50.0)
	t.check("also when it breaks", strong.armor == 0.0 and strong.health == 90.0, [strong.armor, strong.health])
	lone.queue_free()
	strong.queue_free()


func _test_order() -> void:
	var lone: Stats = _armored(50.0)
	lone._bonuses.magic_resistance = 0.2
	lone._bonuses.flat_reduction = 4.0
	lone.take_damage(20.0, Stats.NO_SOURCE, DamageType.Kind.FIRE)
	# Magic resistance along its curve: 20% before it.
	var left: float = 50.0 - (20.0 * (1.0 - Stats.soft(0.2, lone.magic_resistance_half)) - 4.0)
	t.check("resistances come before armor", is_equal_approx(lone.armor, left) and lone.health == 100.0, lone.armor)
	lone.take_damage(8.0, Stats.NO_SOURCE, DamageType.Kind.ENVIRONMENT)
	left -= 8.0
	t.check("armor takes damage from the ground too", is_equal_approx(lone.armor, left) and lone.health == 100.0, lone.armor)
	lone._bonuses.dodge_chance = 1.0
	lone.dodge_half = 0.0
	lone.take_damage(20.0)
	t.check("a dodged hit costs no armor", is_equal_approx(lone.armor, left), lone.armor)
	lone.team = &"players"
	lone._bonuses.dodge_chance = 0.0
	lone.combat_left = 0.0
	var friendly: Hit = Hit.make(20.0, DamageType.Kind.PHYSICAL, Stats.NO_SOURCE)
	friendly.team = &"players"
	lone.take_hit(friendly)
	t.check("nor does a hit of an ally, and it is no combat", is_equal_approx(lone.armor, left) and not lone.is_in_combat(), lone.armor)
	lone.queue_free()


func _test_bounds() -> void:
	var lone: Stats = _armored(50.0)
	var less: StatBonuses = StatBonuses.new()
	less.max_armor = 20.0
	lone.set_bonuses(less)
	t.check("less armor leaves no more than its maximum", lone.armor == 20.0, lone.armor)
	less = StatBonuses.new()
	less.max_armor = 80.0
	lone.set_bonuses(less)
	t.check("more armor has to grow first", lone.armor == 20.0 and lone.total_max_armor() == 80.0, lone.armor)
	less = StatBonuses.new()
	less.max_armor = -30.0
	less.armor_strength = -5.0
	lone.set_bonuses(less)
	t.check("never below nothing", lone.total_max_armor() == 0.0 and lone.armor == 0.0 and lone.total_armor_strength() > 0.0, [lone.total_max_armor(), lone.total_armor_strength()])
	lone.take_damage(10.0)
	t.check("nothing to break without armor", lone.health == 90.0, lone.health)
	lone.queue_free()


func _test_regeneration() -> void:
	var lone: Stats = _armored(60.0)
	lone.health_regen = 6.0
	lone.take_damage(90.0)
	t.check("a hit starts combat", lone.is_in_combat() and lone.combat_left == 5.0, lone.combat_left)
	await t.step(290)
	t.check("no armor for five seconds", lone.armor == 0.0 and lone.is_in_combat(), [lone.armor, lone.combat_left])
	t.check("but health all the time", absf(lone.health - 99.0) < 0.3, lone.health)
	await t.step(12)
	t.check("then combat is over", not lone.is_in_combat(), lone.combat_left)
	var before: float = lone.armor
	await t.step(60)
	t.check("and armor grows by 15% per second", absf(lone.armor - before - 9.0) < 0.2, lone.armor - before)
	lone.take_damage(1.0)
	before = lone.armor
	await t.step(120)
	t.check("until the next hit", lone.armor == before, lone.armor - before)
	lone.take_damage(1.0, Stats.NO_SOURCE, DamageType.Kind.ENVIRONMENT)
	t.check("the ground counts as well", lone.combat_left == 5.0, lone.combat_left)
	await t.step(310 + 420)
	t.check("up to the maximum", lone.armor == 60.0, lone.armor)
	lone.take_damage(1000.0)
	await t.step(310 + 60)
	t.check("the dead grow nothing", lone.armor == 0.0, lone.armor)
	lone.queue_free()


func _test_combat_by_attacking() -> void:
	await t.place(SPOT)
	var dummy: Node3D = DUMMY_SCENE.instantiate() as Node3D
	t.player.get_parent().add_child(dummy)
	dummy.global_position = SPOT + Vector3(0.0, 0.0, -1.3)
	await t.step(2)
	t.check("nobody is in combat at first", not stats.is_in_combat(), stats.combat_left)
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(20)
	t.check("dealing a hit is combat for both", stats.combat_left > 4.0 and Stats.find_in(dummy).combat_left > 4.0, [stats.combat_left, Stats.find_in(dummy).combat_left])
	await t.step(310)
	t.check("which ends for both", not stats.is_in_combat() and not Stats.find_in(dummy).is_in_combat(), stats.combat_left)
	dummy.global_position += Vector3.UP * 30.0
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(20)
	t.check("hitting nothing is none", not stats.is_in_combat(), stats.combat_left)
	dummy.queue_free()
	var gone: Node3D = Node3D.new()
	var hit: Hit = Hit.make(1.0, DamageType.Kind.PHYSICAL, Stats.NO_SOURCE, gone)
	gone.free()
	var lone: Stats = _armored(10.0)
	lone.take_hit(hit)
	t.check("an attacker may be gone by then", lone.is_in_combat() and lone.armor == 9.0, lone.armor)
	lone.queue_free()


func _test_combat_by_hits() -> void:
	var lone: Stats = _armored(10.0)
	lone._bonuses.dodge_chance = 1.0
	lone.dodge_half = 0.0
	lone.take_damage(5.0)
	t.check("a dodged hit is combat", lone.is_in_combat() and lone.armor == 10.0, lone.combat_left)
	lone.queue_free()
	var victim: Node3D = Node3D.new()
	var victim_stats: Stats = Stats.new()
	victim.add_child(victim_stats)
	t.add_child(victim)
	stats.reset()
	var blocker: BlockController = t.player.block
	blocker.is_blocking = true
	items.wear("shield")
	blocker.is_blocking = true
	stats.take_hit(Hit.make(5.0, DamageType.Kind.PHYSICAL, t.player.position + Vector3(0.0, 0.5, -2.0), victim))
	t.check("so is a blocked one, for both", stats.health == 100.0 and stats.gloop < 100.0 and stats.is_in_combat() and victim_stats.is_in_combat(), [stats.gloop, stats.combat_left])
	blocker.reset()
	items.clear()
	stats.reset()
	t.check("a reset ends combat", not stats.is_in_combat(), stats.combat_left)
	victim.queue_free()


func _test_respawn() -> void:
	items.wear("bark_vest")
	stats.reset()
	stats.take_damage(10.0)
	t.player.queue_respawn()
	await t.step(2)
	t.check("a respawn fills the armor", stats.armor == stats.total_max_armor() and stats.armor == 15.0 and not stats.is_in_combat(), stats.armor)
	stats.take_damage(20.0)
	var before: float = stats.armor
	for i: int in 4:
		t.player.inventory.apply(InventoryCommand.to_bag(t.player.inventory.equipment.get_item(Equipment.Slot.ARMOR)))
		t.player.inventory.apply(InventoryCommand.to_slot(t.player.inventory.bag.items()[0]))
	t.check("changing gear does not", stats.armor < before + 0.01, [before, stats.armor])
	items.clear()


func _test_hardness() -> void:
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	t.player.queue_class(&"tank")
	await t.place(SPOT)
	items.clear()
	t.check("a fresh tank's armor is a little stronger", is_equal_approx(stats.total_armor_strength(), 1.22), stats.total_armor_strength())
	t.check("but there is none without gear", stats.total_max_armor() == 0.0, stats.total_max_armor())
	t.player.progression.queue_level(20)
	await t.step(2)
	items.wear("bark_vest", InventoryCommand.ANY_SLOT, 13)
	stats.reset()
	t.check("and more than twice as strong at level 20, gear included", is_equal_approx(stats.total_armor_strength(), 1.0 + 0.02 * (44.0 + 8.0 * 2.2)), stats.total_armor_strength())
	stats.take_damage(106.0, Stats.NO_SOURCE, DamageType.Kind.ENVIRONMENT)
	t.check("so a hit costs less armor", is_equal_approx(stats.armor, stats.total_max_armor() - 106.0 / stats.total_armor_strength()) and stats.health == stats.total_max_health(), stats.armor)
	items.clear()
	t.player.progression.reset()
	t.player.queue_class(&"assassin")
	t.use_config(TestRunner.neutral_config())
	await t.place(SPOT)
	items.clear()


func _test_reserved() -> void:
	var users: Array[StringName] = []
	for file: String in DirAccess.get_files_at(ItemTests.ITEM_FOLDER):
		if not file.ends_with(".tres"):
			continue
		var data: ItemData = load(ItemTests.ITEM_FOLDER + file) as ItemData
		for field: StringName in StatBonuses.RESERVED:
			var value: float = 0.0
			for line: StatBonuses in [data.bonuses, data.secondary, data.tertiary]:
				value += line.value_of(field) if line != null else 0.0
			if value != 0.0:
				users.append(data.id)
				t.check("%s may have reserved stats" % data.id, data.category == ItemData.Category.RELIC, field)
				t.check("%s has little of them" % data.id, value <= 0.05, value)
	t.check("reserved stats are rare", users.size() == 1, users)
	var flat: Array[StringName] = []
	for file: String in DirAccess.get_files_at(ItemTests.ITEM_FOLDER):
		var data: ItemData = load(ItemTests.ITEM_FOLDER + file) as ItemData if file.ends_with(".tres") else null
		if data != null and [data.bonuses, data.secondary, data.tertiary].any(func(line: StatBonuses) -> bool: return line != null and line.flat_reduction != 0.0):
			flat.append(data.id)
			t.check("%s may have flat reduction: body armor from A" % data.id, data.kind == ItemData.Kind.ARMOR and data.bottom_rank() >= 5, data.bottom_rank())
	t.check("which few have", flat == ([&"plate_armor"] as Array[StringName]), flat)
	for item_set: ItemSet in ItemSetRegistry.all():
		for bonus: SetBonus in item_set.bonuses:
			for field: StringName in StatBonuses.RESERVED:
				var value: float = bonus.bonuses.value_of(field)
				t.check("%s %d: %s only with all pieces and low" % [item_set.id, bonus.pieces, field], value == 0.0 or (bonus.pieces == item_set.pieces.size() and value <= 0.1), value)


func _test_special_costs() -> void:
	await t.place(SPOT)
	stats.gloop_regen = 0.0
	var starved: Array[int] = [0]
	var listen: Callable = func() -> void: starved[0] += 1
	t.player.combat.starved.connect(listen)
	for expected: Array in [["dagger", 10.0], ["short_sword", 16.0], ["maul", 24.0]]:
		items.clear()
		items.wear(expected[0])
		stats.gloop_regen = 0.0
		stats.reset()
		await _special()
		t.check("the special of the %s costs %d" % expected, stats.gloop == 100.0 - float(expected[1]), stats.gloop)
		var weapon: WeaponData = ItemTests.load_item(expected[0]) as WeaponData
		t.check("its normal attack nothing", weapon.primary.gloop_cost == 0.0, weapon.primary.gloop_cost)
		await t.step(90)
		stats.reset()
		stats.spend_gloop(100.0 - float(expected[1]) + 0.5)
		var before: float = stats.gloop
		starved[0] = 0
		await _special()
		t.check("without enough it does not start", t.player.combat.current == null and stats.gloop == before and starved[0] == 1, [stats.gloop, starved[0]])
		await t.step(30)
		t.check("not later either", t.player.combat.current == null and starved[0] == 1, starved[0])
	t.player.combat.starved.disconnect(listen)
	t.player.refresh_stats()
	stats.reset()
	items.clear()


# --- Helpers ---

func _armored(amount: float, strength: float = 0.0) -> Stats:
	var lone: Stats = Stats.new()
	lone.health_regen = 0.0
	t.add_child(lone)
	var bonus: StatBonuses = StatBonuses.new()
	bonus.max_armor = amount
	bonus.armor_strength = strength
	lone.set_bonuses(bonus)
	lone.reset()
	return lone


func _special() -> void:
	t.input.attack_alt = true
	await t.step(2)
	t.input.attack_alt = false
	await t.step(2)

class_name AttributeTests
extends RefCounted
## Attributes, levels, hits, teams and weapon scaling. Uses the real attribute config.

const ARENA: Vector3 = Vector3(-18.0, 0.05, 38.0)
const FAVOURITES: Dictionary[StringName, Array] = {
	&"caster": [AttributeValues.Kind.VISCOSITY, AttributeValues.Kind.DEXTERITY],
	&"assassin": [AttributeValues.Kind.DEXTERITY, AttributeValues.Kind.LUCK],
	&"tank": [AttributeValues.Kind.MIGHT, AttributeValues.Kind.HARDNESS],
	&"ranger": [AttributeValues.Kind.DEXTERITY, AttributeValues.Kind.ELASTICITY],
}

var t: TestRunner
var items: ItemTests
var stats: Stats
var config: AttributeConfig
var dummy: Node3D


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	stats = t.player.stats
	config = load("res://resources/attribute_config.tres") as AttributeConfig


func run() -> void:
	_test_values()
	_test_classes()
	_test_growth()
	_test_formulas()
	t.use_config(config)
	await t.place(ARENA)
	dummy = CombatTests.DUMMY_SCENE.instantiate() as Node3D
	dummy.position = ARENA + Vector3(0.0, 0.0, -1.2)
	t.player.get_parent().add_child(dummy)
	await _test_player_stats()
	await _test_gear_attributes()
	await _test_levels()
	await _test_level_is_kept()
	await _test_xp_reward()
	await _test_turret_reward()
	await _test_reductions()
	await _test_dodge()
	await _test_dodged_hits_push()
	await _test_knockback_ignores_attributes()
	await _test_teams()
	await _test_weapon_scaling()
	await _test_spell_and_fist_scaling()
	await _test_quality_damage()
	await _test_tooltips()
	await _test_attack_speed()
	await _test_reach()
	await _test_movement()
	await _test_jump_height()
	dummy.queue_free()
	t.use_config(TestRunner.neutral_config())
	t.player.queue_class(&"assassin")
	await t.place(ARENA)
	items.clear()


# --- Rules ---

func _test_values() -> void:
	var a: AttributeValues = AttributeValues.new()
	a.might = 10.0
	a.luck = 4.0
	var b: AttributeValues = AttributeValues.new()
	b.might = 0.5
	b.elasticity = 3.0
	t.check("sum", a.sum() == 14.0, a.sum())
	t.check("plus", a.plus(b).might == 10.5 and a.plus(b).elasticity == 3.0 and a.might == 10.0, a.plus(b).might)
	t.check("plus nothing", a.plus(null).might == 10.0 and a.plus(null) != a, "")
	t.check("scaled", a.scaled(0.5).luck == 2.0 and a.luck == 4.0, "")
	t.check("dot", a.dot(b) == 5.0, a.dot(b))
	t.check("six attributes", AttributeValues.NAMES.size() == 6 and AttributeValues.Kind.size() == 6, AttributeValues.NAMES.size())
	var each: AttributeValues = AttributeValues.new()
	each.hardness = 1.0
	each.viscosity = 2.0
	each.dexterity = 3.0
	each.might = 4.0
	each.luck = 5.0
	each.elasticity = 6.0
	var in_order: Array[float] = []
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		in_order.append(each.get_value(kind))
	t.check("each is found by its kind", in_order == [1.0, 2.0, 3.0, 4.0, 5.0, 6.0] and each.sum() == 21.0 and each.dot(each) == 91.0, in_order)
	var doubled: AttributeValues = each.plus(each)
	t.check("adding and scaling cover every attribute", doubled.dot(doubled) == 364.0 and each.scaled(3.0).sum() == 63.0, doubled.dot(doubled))


func _test_classes() -> void:
	for definition: CharacterClass in ClassRegistry.all():
		var values: AttributeValues = definition.max_attributes
		t.check("%s has 160 points" % definition.id, values.sum() == 160.0, values.sum())
		t.check("%s has an action" % definition.id, definition.action != null and not definition.action.display_name.is_empty() and not definition.action.description.is_empty() and (definition.action.command.is_empty() == (definition.action is StrideAction)), "")
		var first: float = values.get_value(FAVOURITES[definition.id][0])
		var second: float = values.get_value(FAVOURITES[definition.id][1])
		var rest: float = 0.0
		for kind: AttributeValues.Kind in AttributeValues.NAMES:
			if kind not in FAVOURITES[definition.id]:
				rest = maxf(rest, values.get_value(kind))
		t.check("%s has its two main attributes in order" % definition.id, first > second and second > rest, [first, second, rest])
	var actions: Array[String] = []
	for definition: CharacterClass in ClassRegistry.all():
		actions.append(definition.action.display_name)
	t.check("every class has its own action", actions == ["Double jump", "Dash", "High jump", "Long stride"], actions)


func _test_growth() -> void:
	t.check("starts at a quarter", is_equal_approx(config.growth(1), 0.25), config.growth(1))
	t.check("grows evenly", is_equal_approx(config.growth(2) - config.growth(1), 0.75 / 19.0) and is_equal_approx(config.growth(20) - config.growth(19), 0.75 / 19.0), config.growth(2))
	t.check("ends at the maximum", is_equal_approx(config.growth(20), 1.0) and is_equal_approx(config.growth(99), 1.0), config.growth(20))
	t.check("the highest level is 20", config.max_level == 20, config.max_level)
	for level: int in range(1, 19):
		if config.xp_for_level(level + 1) <= config.xp_for_level(level):
			t.check("each level needs more than the last", false, level)
	t.check("the first level needs the base, six times what it was", config.xp_for_level(1) == 300.0, config.xp_for_level(1))
	t.check("later ones grow along a curve", config.xp_for_level(2) == 792.0 and config.xp_for_level(10) == 7536.0, [config.xp_for_level(2), config.xp_for_level(10)])
	t.check("the last one needs nothing", config.xp_for_level(20) == 0.0, config.xp_for_level(20))


func _test_formulas() -> void:
	var nothing: StatBonuses = config.bonuses_for(AttributeValues.new())
	t.check("no attributes, no bonuses", nothing.max_health == 0.0 and nothing.attack_speed == 0.0 and is_equal_approx(nothing.size, -0.1), nothing.size)
	var expected: Dictionary[StringName, Dictionary] = {
		&"hardness": {&"max_health": 150.0, &"health_regen": 2.0, &"armor_strength": 1.0, &"physical_resistance": 0.25},
		&"viscosity": {&"max_gloop": 100.0, &"gloop_regen": 6.0},
		# Dodge and both resistances before their curve; size along its own.
		&"dexterity": {&"move_speed": 0.3, &"attack_speed": 0.5, &"dodge_chance": 0.25},
		&"might": {&"size": config.base_size - 1.0 + config.size_of(50.0), &"flat_reduction": 2.5},
		&"luck": {&"critical_chance": 0.2, &"drop_amount": 0.25, &"drop_quality": 0.25},
		&"elasticity": {&"jump_height": 0.4, &"action_strength": 0.6, &"effect_range": 0.25, &"magic_resistance": 0.25},
	}
	for attribute: StringName in expected:
		var values: AttributeValues = AttributeValues.new()
		values.set(attribute, 50.0)
		var bonuses: StatBonuses = config.bonuses_for(values)
		for field: StringName in StatBonuses.LABELS:
			# Might 0 already makes the body smaller than normal.
			var wanted: float = -0.1 if field == &"size" else 0.0
			if expected[attribute].has(field):
				wanted = expected[attribute][field]
			if not is_equal_approx(bonuses.value_of(field), wanted):
				t.check("%s 50 gives %s %s" % [attribute, field, wanted], false, bonuses.value_of(field))
		t.check("%s gives what it should and nothing else" % attribute, true, "")


# --- On the player ---

func _test_player_stats() -> void:
	await _as(&"tank", 1)
	t.check("tank, level 1", is_equal_approx(stats.total_max_health(), 93.0) and stats.health == stats.total_max_health(), stats.total_max_health())
	t.check("gloop follows viscosity", is_equal_approx(stats.total_max_gloop(), 59.0), stats.total_max_gloop())
	t.check("regeneration too", is_equal_approx(stats.health_regen_rate(), 0.84) and is_equal_approx(stats.gloop_regen_rate(), 2.54), [stats.health_regen_rate(), stats.gloop_regen_rate()])
	await _as(&"tank", 20)
	t.check("tank, level 20", is_equal_approx(stats.total_max_health(), 192.0) and is_equal_approx(stats.total_max_gloop(), 86.0), stats.total_max_health())
	var knight_size: float = config.base_size + config.size_of(46.0)
	t.check("size follows might", is_equal_approx(stats.total_size(), knight_size) and knight_size > 1.2, stats.total_size())
	var strict: AttributeConfig = config.duplicate() as AttributeConfig
	strict.armor_regen_share = 0.21
	strict.combat_time = 2.5
	strict.damage_reduction_half = 0.07
	strict.dodge_half = 0.11
	strict.magic_resistance_half = 0.12
	strict.min_hit_share = 0.13
	var limited: Stats = _lone()
	strict.apply_base(limited)
	t.check("the config sets the curves", is_equal_approx(limited.dodge_half, 0.11) and is_equal_approx(limited.magic_resistance_half, 0.12) and is_equal_approx(limited.min_hit_share, 0.13), [limited.dodge_half, limited.magic_resistance_half, limited.min_hit_share])
	t.check("and the rules of armor", is_equal_approx(limited.armor_regen_share, 0.21) and limited.combat_time == 2.5 and is_equal_approx(limited.damage_reduction_half, 0.07), [limited.armor_regen_share, limited.combat_time, limited.damage_reduction_half])
	limited.queue_free()
	var capsule: CapsuleShape3D = t.player.movement.collider.shape as CapsuleShape3D
	t.check("the collider does not", is_equal_approx(capsule.radius, t.config.collider_radius) and is_equal_approx(capsule.height, t.config.stand_height), capsule.radius)
	await t.step(90)
	var visual: BlobVisual = t.player.get_node("BlobVisual") as BlobVisual
	t.check("the body grows", absf(visual.current_size() - knight_size) < 0.01 and absf(visual._squash.scale.x - knight_size * visual.current_width()) < 0.02, visual.current_size())
	var hand: FloatingHand = t.player.get_node("HandRight") as FloatingHand
	t.check("so do the hands", absf(hand.global_basis.get_scale().x - knight_size) < 0.02, hand.global_basis.get_scale().x)
	await _as(&"caster", 10)
	var share: float = 0.25 + 0.75 * 9.0 / 19.0
	t.check("halfway it is in between", is_equal_approx(t.player.attributes.total.viscosity, 50.0 * share), t.player.attributes.total.viscosity)
	t.check("all classes can be the highest", is_equal_approx(t.player.attributes.own.sum(), 160.0 * share), t.player.attributes.own.sum())


func _test_gear_attributes() -> void:
	await _as(&"assassin", 20)
	var before: float = stats.total_critical_chance()
	var speed_before: float = t.player.movement.motor.walk_speed()
	var pin: ItemData = ItemTests.load_item("leaf_pin").duplicate() as ItemData
	pin.bonuses = StatBonuses.new()
	pin.bonuses.attributes = AttributeValues.new()
	pin.bonuses.attributes.luck = 10.0
	pin.bonuses.attributes.dexterity = 5.0
	var card: ItemCard = ItemCard.of(ItemInstance.create(pin), t.player)
	t.check("shown on the card", card.row("Luck").value == "+10" and card.row("Dexterity").value == "+5", card.rows.size())
	var item: ItemInstance = ItemInstance.create(pin)
	t.player.inventory.pick_up(item)
	t.check("not while in the bag", t.player.attributes.total.luck == 38.0, t.player.attributes.total.luck)
	t.player.inventory.apply(InventoryCommand.to_slot(item))
	t.check("worn attributes come on top, even above the class maximum", t.player.attributes.total.luck == 48.0 and t.player.attributes.own.luck == 38.0 and t.player.attributes.gear.luck == 10.0, t.player.attributes.total.luck)
	t.check("and have their effects", is_equal_approx(stats.total_critical_chance(), before + 0.04), stats.total_critical_chance())
	t.check("also on movement", t.player.movement.motor.walk_speed() > speed_before + 0.1, t.player.movement.motor.walk_speed())
	t.player.inventory.apply(InventoryCommand.to_bag(item))
	t.check("and go away again", is_equal_approx(stats.total_critical_chance(), before) and t.player.attributes.gear.luck == 0.0, stats.total_critical_chance())
	var sum: StatBonuses = StatBonuses.new()
	sum.add(pin.bonuses)
	sum.add(pin.bonuses)
	t.check("attributes of several items add up", sum.attributes.luck == 20.0 and pin.bonuses.attributes.luck == 10.0, sum.attributes.luck)
	items.clear()


func _test_levels() -> void:
	await _as(&"tank", 1)
	var progression: Progression = t.player.progression
	var levels: Array[int] = []
	var listen: Callable = func(level: int) -> void: levels.append(level)
	progression.level_changed.connect(listen)
	progression.add_xp(config.xp_for_level(1) - 1.0)
	t.check("experience collects", progression.level == 1 and progression.xp == config.xp_for_level(1) - 1.0 and levels.is_empty(), progression.xp)
	stats.take_damage(20.0)
	var missing: float = stats.total_max_health() - stats.health
	var max_before: float = stats.total_max_health()
	progression.add_xp(1.0)
	t.check("the exact amount is enough", progression.level == 2 and progression.xp == 0.0 and levels == [2], [progression.level, progression.xp])
	t.check("a level raises the maximum", stats.total_max_health() > max_before, stats.total_max_health())
	t.check("and the current health by as much", is_equal_approx(stats.total_max_health() - stats.health, missing), stats.health)
	progression.add_xp(config.xp_for_level(2) + config.xp_for_level(3) + 7.0)
	t.check("several levels at once, the rest is kept", progression.level == 4 and is_equal_approx(progression.xp, 7.0), [progression.level, progression.xp])
	progression.add_xp(-500.0)
	t.check("never less", progression.level == 4 and is_equal_approx(progression.xp, 7.0), progression.xp)
	var to_top: float = 0.0
	for level: int in range(4, 20):
		to_top += config.xp_for_level(level)
	var renowns: Array[int] = []
	var on_renown: Callable = func(value: int) -> void: renowns.append(value)
	progression.renown_changed.connect(on_renown)
	progression.add_xp(to_top - 7.0 + 100.0)
	t.check("ends at 20, and what is left counts towards renown", progression.level == 20 and is_equal_approx(progression.xp, 100.0) and progression.renown == 0, [progression.level, progression.xp, progression.renown])
	t.check("one point of renown takes as much as the last level", is_equal_approx(progression.needed(), config.xp_for_level(19)) and is_equal_approx(config.renown_cost(), 18509.0), progression.needed())
	progression.add_xp(config.renown_cost() * 2.0 + 50.0)
	t.check("it never stops", progression.level == 20 and progression.renown == 2 and is_equal_approx(progression.xp, 150.0) and renowns == [2], [progression.renown, progression.xp, renowns])
	progression.reset()
	t.check("a new character has none", progression.renown == 0 and progression.level == 1 and renowns == [2, 0], renowns)
	progression.renown_changed.disconnect(on_renown)
	progression.add_xp(config.xp_for_level(1) + config.xp_for_level(2) + config.xp_for_level(3) + 7.0)
	progression.queue_level(99)
	await t.step(2)
	t.check("no level above 20", progression.level == 20, progression.level)
	progression.queue_level(-3)
	await t.step(2)
	t.check("and none below 1", progression.level == 1, progression.level)
	progression.level_changed.disconnect(listen)


func _test_level_is_kept() -> void:
	await _as(&"tank", 7)
	t.player.progression.add_xp(30.0)
	stats.take_damage(10000.0)
	await t.step(5)
	t.check("going down keeps level and experience", t.player.progression.level == 7 and t.player.progression.xp == 30.0 and t.player.is_downed(), [t.player.progression.level, t.player.progression.xp])
	t.player.down_left = 0.05
	await t.step(5)
	t.player.queue_respawn()
	await t.step(3)
	t.check("the next character starts at level 1", t.player.progression.level == 1 and t.player.progression.xp == 0.0, t.player.progression.level)
	t.check("with the full maximum", is_equal_approx(stats.health, stats.total_max_health()), stats.health)
	t.player.queue_class(&"ranger")
	await t.step(2)
	t.check("a new class starts at level 1", t.player.progression.level == 1 and t.player.progression.xp == 0.0, t.player.progression.level)
	t.check("with its own full health", is_equal_approx(stats.health, 72.0), stats.health)


func _test_xp_reward() -> void:
	await _as(&"assassin", 1)
	var dummy_stats: Stats = _dummy_stats()
	# A dummy that can go down, unlike the map's.
	dummy_stats.undying = false
	dummy_stats.reset()
	dummy_stats.take_damage(1000.0)
	t.check("nobody gets experience for nothing", t.player.progression.xp == 0.0, t.player.progression.xp)
	dummy_stats.reset()
	dummy_stats.take_damage(dummy_stats.health - 1.0)
	await _click()
	t.check("who lands the last hit gets it", t.player.progression.xp == 25.0, t.player.progression.xp)
	dummy_stats.reset()
	dummy_stats.take_hit(Hit.make(10.0, DamageType.Kind.PHYSICAL, Vector3.ZERO, t.player))
	dummy_stats.take_damage(1000.0)
	t.check("also if something else finishes it", t.player.progression.xp == 50.0 or t.player.progression.level == 2, t.player.progression.xp)
	dummy_stats.reset()
	t.check("a reset forgets the attacker", dummy_stats.get_last_attacker() == null, "")
	await _as(&"assassin", 1)
	dummy_stats.take_damage(dummy_stats.health - 1.0)
	items.wear("crossbow")
	_aim_at_dummy()
	await _click()
	t.check("shots count for the shooter", t.player.progression.xp == 25.0, t.player.progression.xp)
	dummy_stats.reset()
	var gone: Node3D = Node3D.new()
	var hit: Hit = Hit.make(5.0, DamageType.Kind.PHYSICAL, Vector3.ZERO, gone)
	gone.free()
	dummy_stats.take_hit(hit)
	t.check("a shooter who is gone does not matter", is_equal_approx(dummy_stats.health, 95.0) and dummy_stats.get_last_attacker() == null, dummy_stats.health)
	dummy_stats.take_hit(hit.with(5.0, Vector3.ZERO))
	t.check("nor in an explosion", is_equal_approx(dummy_stats.health, 90.0), dummy_stats.health)
	dummy_stats.reset()
	dummy_stats.take_hit(Hit.make(5.0, DamageType.Kind.FIRE, Vector3.ZERO, t.player).with(3.0, Vector3.ONE))
	t.check("explosions count for who caused them", dummy_stats.get_last_attacker() == t.player, dummy_stats.get_last_attacker())
	dummy_stats.undying = true
	items.clear()


func _test_turret_reward() -> void:
	await _as(&"assassin", 1)
	var turret: PracticeTurret = t.map.get_node("PracticeTurret") as PracticeTurret
	var turret_stats: Stats = Stats.find_in(turret)
	turret_stats.take_hit(Hit.make(1000.0, DamageType.Kind.PHYSICAL, Vector3.ZERO, t.player))
	t.check("the turret gives experience", t.player.progression.level == 1 and is_equal_approx(t.player.progression.xp, 60.0), [t.player.progression.level, t.player.progression.xp])
	await t.place(turret.position + Vector3(0.0, 0.05, 6.0))
	await t.step(200)
	t.check("and stays down for a while", turret_stats.is_dead() and is_equal_approx(stats.health, stats.total_max_health()), stats.health)
	await t.step(420)
	t.check("then shoots again", not turret_stats.is_dead() and turret_stats.health == 120.0 and stats.health < stats.total_max_health(), stats.health)
	await t.place(ARENA)


# --- Hits ---

func _test_reductions() -> void:
	var lone: Stats = _lone()
	var bonus: StatBonuses = StatBonuses.new()
	bonus.flat_reduction = 6.0
	lone.set_bonuses(bonus)
	t.check("flat reduction", is_equal_approx(_lost(lone, 20.0), 14.0), "")
	t.check("leaves a fifth of small hits", is_equal_approx(_lost(lone, 5.0), 1.0), _lost(lone, 5.0))
	t.check("not from the environment", is_equal_approx(_lost(lone, 20.0, DamageType.Kind.ENVIRONMENT), 20.0), "")
	t.check("but from fire", is_equal_approx(_lost(lone, 20.0, DamageType.Kind.FIRE), 14.0), "")
	bonus.damage_reduction = 0.1
	lone.set_bonuses(bonus)
	# Damage reduction bends along its curve: 10% before it is a little less.
	var kept: float = 1.0 - Stats.soft(0.1, lone.damage_reduction_half)
	t.check("after the share from gear", is_equal_approx(_lost(lone, 40.0), 40.0 * kept - 6.0) and kept > 0.9, _lost(lone, 40.0))
	t.check("and never below a fifth of that", is_equal_approx(_lost(lone, 7.0), 7.0 * kept * 0.2), _lost(lone, 7.0))
	t.check("gear helps against everything", is_equal_approx(_lost(lone, 20.0, DamageType.Kind.ENVIRONMENT), 20.0 * kept), _lost(lone, 20.0, DamageType.Kind.ENVIRONMENT))
	bonus.damage_reduction = 0.9
	lone.set_bonuses(bonus)
	t.check("more helps less and less, never all", is_equal_approx(_lost(lone, 20.0, DamageType.Kind.ENVIRONMENT), 20.0 * (1.0 - 0.9 / 1.9)), _lost(lone, 20.0, DamageType.Kind.ENVIRONMENT))
	bonus = StatBonuses.new()
	bonus.magic_resistance = 0.25
	lone.set_bonuses(bonus)
	t.check("magic resistance weakens fire", is_equal_approx(_lost(lone, 20.0, DamageType.Kind.FIRE), 20.0 * (1.0 - 0.25 / 1.25)), _lost(lone, 20.0, DamageType.Kind.FIRE))
	t.check("nothing else", is_equal_approx(_lost(lone, 20.0), 20.0) and is_equal_approx(_lost(lone, 20.0, DamageType.Kind.ENVIRONMENT), 20.0), "")
	bonus.magic_resistance = 3.0
	lone.set_bonuses(bonus)
	t.check("ever more, never all", is_equal_approx(_lost(lone, 20.0, DamageType.Kind.FIRE), 20.0 * (1.0 - 3.0 / 4.0)), _lost(lone, 20.0, DamageType.Kind.FIRE))
	lone.queue_free()
	await _as(&"tank", 20)
	stats.take_hit(Hit.make(20.0, DamageType.Kind.PHYSICAL, Stats.NO_SOURCE, null))
	# A tank dodges now and then; what matters is the size of the loss. Its Hardness resists the hit too.
	var lost: float = stats.total_max_health() - stats.health
	var expected: float = 20.0 * (1.0 - stats.total_physical_resistance()) - stats.total_flat_reduction()
	t.check("might protects the player", stats.total_physical_resistance() > 0.1 and (lost == 0.0 or absf(lost - expected) < 0.01), [lost, expected])


func _test_dodge() -> void:
	var lone: Stats = _lone()
	var bonus: StatBonuses = StatBonuses.new()
	bonus.dodge_chance = 0.3
	lone.set_bonuses(bonus)
	var dodges: Array[int] = [0]
	lone.dodged.connect(func() -> void: dodges[0] += 1)
	var first: Array[bool] = _dodge_series(lone, 200)
	t.check("dodges about as often as it should", absi(first.count(true) - 60) < 25 and dodges[0] == first.count(true), first.count(true))
	var twin: Stats = _lone()
	twin.set_bonuses(bonus)
	t.check("same seed, same dodges", _dodge_series(twin, 200) == first, "")
	twin.queue_free()
	bonus.dodge_chance = 5.0
	lone.set_bonuses(bonus)
	t.check("the chance keeps growing, ever slower", is_equal_approx(lone.total_dodge_chance(), 5.0 / 6.0), lone.total_dodge_chance())
	lone.dodge_half = 0.0
	t.check("a sure dodge avoids everything", _dodge_series(lone, 50).count(true) == 50, "")
	t.check("but not the environment", is_equal_approx(_lost(lone, 20.0, DamageType.Kind.ENVIRONMENT), 20.0), "")
	lone.queue_free()
	_dummy_stats().reset()
	_dummy_stats().set_bonuses(bonus)
	_dummy_stats().dodge_half = 0.0
	_dummy_stats().take_hit(Hit.make(10.0, DamageType.Kind.PHYSICAL, Vector3.ZERO, t.player))
	var words: Array[String] = []
	for node: Node in dummy.get_parent().get_children():
		if node is DamageNumber:
			words.append((node as DamageNumber).text)
	t.check("a dodge is shown", "Dodge" in words, words)
	t.check("and nobody is credited for it", _dummy_stats().get_last_attacker() == null and _dummy_stats().health == 100.0, _dummy_stats().health)
	_dummy_stats().set_bonuses(StatBonuses.new())
	await _as(&"assassin", 20)
	t.check("a rogue dodges", is_equal_approx(stats.total_dodge_chance(), Stats.soft(46.0 * 0.005, 1.0)), stats.total_dodge_chance())


func _test_dodged_hits_push() -> void:
	var agile: AttributeConfig = config.duplicate() as AttributeConfig
	agile.dodge_per_point = 1.0
	agile.dodge_half = 0.0
	t.use_config(agile)
	await t.place(ARENA)
	var before: float = stats.health
	var data: ProjectileData = load("res://resources/projectiles/fireball.tres") as ProjectileData
	var from: Vector3 = ARENA + Vector3(1.4, 1.5, 0.0)
	Projectile.launch(t.player.get_parent(), data, from, from + Vector3.DOWN * 0.2, Vector3.DOWN, dummy as CollisionObject3D)
	var fastest: float = 0.0
	for i: int in 12:
		await t.step(1)
		fastest = maxf(fastest, t.player.velocity.length())
	t.check("a dodged explosion still throws", fastest > 6.0 and stats.health == before, [fastest, stats.health])
	t.use_config(config)
	await t.place(ARENA)


func _test_knockback_ignores_attributes() -> void:
	var results: Array[Vector3] = []
	for id: StringName in [&"caster", &"assassin", &"tank"]:
		for level: int in [1, 20]:
			await _as(id, level)
			Knockback.explode(t.player.get_world_3d(), t.player.position + Vector3(0.9, 0.2, 0.3), 3.0, 16.0)
			await t.step(2)
			results.append(t.player.velocity)
	var all_equal: bool = results.all(func(velocity: Vector3) -> bool: return velocity.distance_to(results[0]) < 0.01)
	t.check("knockback is the same for every class and level", all_equal and results[0].length() > 5.0, results)


func _test_teams() -> void:
	await _as(&"caster", 1)
	var ally: Player = _add_ally(ARENA + Vector3(0.0, 0.0, -4.0))
	dummy.position = ARENA + Vector3(0.8, 0.0, -5.0)
	_dummy_stats().reset()
	await t.step(20)
	t.check("players are one team, dummies another", stats.is_ally(ally.stats.team) and not stats.is_ally(_dummy_stats().team) and not stats.is_ally(&""), "")
	t.input.look = (ally.global_position + Vector3.UP * 0.5 - CombatController.muzzle_position(t.player.position, t.input.aim)).normalized()
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	var fastest: float = 0.0
	for i: int in 40:
		await t.step(1)
		fastest = maxf(fastest, ally.velocity.length())
	t.check("an explosion throws allies", fastest > 4.0, fastest)
	t.check("without hurting them", ally.stats.health == ally.stats.total_max_health(), ally.stats.health)
	t.check("enemies beside them are hurt", _dummy_stats().health < 100.0, _dummy_stats().health)
	await _as(&"assassin", 1)
	ally.queue_respawn()
	await t.step(30)
	ally.global_position = ARENA + Vector3(0.0, 0.0, -1.0)
	await t.step(3)
	await _click()
	t.check("melee does not hurt allies", ally.stats.health == ally.stats.total_max_health(), ally.stats.health)
	ally.stats.take_hit(Hit.make(10.0, DamageType.Kind.PHYSICAL, Vector3.ZERO, dummy))
	t.check("enemies do", ally.stats.health < ally.stats.total_max_health() or ally.stats.total_dodge_chance() > 0.0, ally.stats.health)
	var turret: Node3D = t.map.get_node("PracticeTurret") as Node3D
	_dummy_stats().reset()
	_dummy_stats().take_hit(Hit.make(10.0, DamageType.Kind.PHYSICAL, Vector3.ZERO, turret))
	t.check("enemies do not hurt each other", _dummy_stats().health == 100.0, _dummy_stats().health)
	ally.queue_free()
	dummy.position = ARENA + Vector3(0.0, 0.0, -1.2)
	await t.step(2)


# --- Damage ---

func _test_weapon_scaling() -> void:
	var expected: Dictionary[String, Array] = {
		# Weapon: class, damage from attributes at level 1, at level 20 (before paces).
		"short_sword": [&"tank", 11.5 * 0.4 + 11.0 * 0.1, 46.0 * 0.4 + 44.0 * 0.1],
		"dagger": [&"assassin", 11.5 * 0.25 + 9.5 * 0.1, 46.0 * 0.25 + 38.0 * 0.1],
		"crossbow": [&"assassin", 11.5 * 0.5, 46.0 * 0.5],
		"staff": [&"caster", 12.5 * 0.35, 50.0 * 0.35],
		"maul": [&"tank", 11.5 * 0.6 + 4.5 * 0.15, 46.0 * 0.6 + 18.0 * 0.15],
	}
	# Paces (round 16) multiplied each weapon's damage and scaling by one factor; round 18 then halved
	# the base damage alone.
	var old_hits: Dictionary[String, float] = {"short_sword": 14.0, "dagger": 8.0, "crossbow": 22.0, "staff": 14.0, "maul": 24.0}
	# Only the first hit counts: the Fire Staff's burning hurts later (round 25).
	var hits: Array[float] = []
	var record: Callable = func(amount: float, _type: DamageType.Kind, _critical: bool) -> void: hits.append(amount)
	_dummy_stats().damaged.connect(record)
	for id: String in expected:
		for level: int in [1, 20]:
			await _as(expected[id][0], level)
			items.clear()
			items.wear(id)
			_dummy_stats().reset()
			Statuses.find_in(dummy).clear()
			hits.clear()
			_aim_at_dummy()
			await _click()
			var wanted: float = CombatTests.hit_of(id) + expected[id][1 if level == 1 else 2] * 2.0 * CombatTests.hit_of(id) / old_hits[id]
			var first: float = hits[0] if not hits.is_empty() else 0.0
			# Explosions lose a little off their middle; slow weapons hit harder, so the loss grows.
			t.check("%s, level %d" % [id, level], absf(first - wanted) < maxf(0.05, wanted * 0.002), [first, wanted])
	_dummy_stats().damaged.disconnect(record)
	Statuses.find_in(dummy).clear()
	await _as(&"tank", 20)
	items.clear()
	items.wear("short_sword")
	_dummy_stats().reset()
	await _click_alt()
	t.check("special attacks scale by their share", absf(_dealt() - (10.0 + 22.8 * 1.4) * 2.0 * CombatTests.hit_of("short_sword") / 14.0) < 0.05, _dealt())


func _test_spell_and_fist_scaling() -> void:
	await _as(&"caster", 20)
	_dummy_stats().reset()
	var hit: float = await _fireball_hit()
	t.check("the fireball scales with its own mix, not the staff's", absf(hit - minf(35.0 + 50.0 * 0.9, 100.0)) < 1.5, hit)
	await _as(&"caster", 1)
	var staff: ItemInstance = ItemInstance.create(ItemTests.load_item("staff"), ItemQuality.all()[3])
	t.player.inventory.pick_up(staff)
	t.player.inventory.apply(InventoryCommand.to_slot(staff))
	_fresh_dummy()
	hit = await _fireball_hit()
	t.check("and the tier of the staff does not matter", absf(hit - (35.0 + 12.5 * 0.9)) < 1.5, hit)
	await _as(&"tank", 20)
	items.clear()
	_fresh_dummy()
	await _click()
	t.check("fists scale with might", absf(_dealt() - (5.0 + 46.0 * 0.3)) < 0.05, _dealt())


func _test_quality_damage() -> void:
	await _as(&"tank", 20)
	items.clear()
	items.wear("short_sword", InventoryCommand.ANY_SLOT, 6)
	_dummy_stats().reset()
	await _click()
	# The sword of tier S gives some Might already.
	var might: float = 46.0 + 6.0 * ItemQuality.all()[6].secondary
	t.check("the tier raises base damage and scaling alike", absf(_dealt() - (7.0 + 0.4 * might + 0.1 * 44.0) * 2.0 * CombatTests.hit_of("short_sword") / 14.0 * ItemQuality.all()[6].multiplier) < 0.05, _dealt())
	items.clear()
	var before: float = stats.total_max_health()
	var cap: ItemInstance = items.wear("mushroom_cap", InventoryCommand.ANY_SLOT, 5)
	t.check("it raises bonuses", is_equal_approx(stats.total_max_health(), before + 10.0 * ItemQuality.all()[5].multiplier), stats.total_max_health())
	t.check("the definition stays the same", cap.data.bonuses.max_health == 10.0, cap.data.bonuses.max_health)
	items.clear()


func _test_tooltips() -> void:
	await _as(&"tank", 1)
	items.clear()
	var better: ItemInstance = ItemInstance.create(ItemTests.load_item("mushroom_cap"), ItemQuality.all()[1])
	t.check("the tier is not in the name", better.title() == "Mushroom Cap", better.title())
	t.check("but in the numbers", ItemCard.of(better, t.player).row("Health").value == "+12", ItemCard.of(better, t.player).row("Health").value)
	await t.step(1)


func _test_attack_speed() -> void:
	await _as(&"assassin", 1)
	t.check("dexterity speeds up attacks", is_equal_approx(stats.total_attack_speed(), 1.115), stats.total_attack_speed())
	var slow: int = await _attack_ticks()
	await _as(&"assassin", 20)
	var fast: int = await _attack_ticks()
	t.check("a fast attack is over sooner", is_equal_approx(stats.total_attack_speed(), 1.46) and fast < slow and absf(slow * 1.115 - fast * 1.46) < 2.2, [slow, fast])
	var rushed: AttributeConfig = config.duplicate() as AttributeConfig
	rushed.attack_speed_per_point = 2.0
	t.use_config(rushed)
	await _as(&"assassin", 20)
	_dummy_stats().reset()
	await _click()
	t.check("even the fastest attack hits", _dealt() > 0.0, _dealt())
	t.use_config(config)


func _test_reach() -> void:
	# Between the reach of a small and a big sword fighter.
	dummy.position = ARENA + Vector3(0.0, 0.0, -2.75)
	await _as(&"tank", 1)
	items.clear()
	items.wear("short_sword")
	_dummy_stats().reset()
	await _click()
	t.check("small bodies reach less far", _dealt() == 0.0, _dealt())
	await _as(&"tank", 20)
	items.clear()
	items.wear("short_sword")
	_dummy_stats().reset()
	await _click()
	t.check("big ones further", _dealt() > 0.0, _dealt())
	# Each on its own: far and narrow, then wide.
	var attack: AttackData = AttackData.new()
	attack.reach = 4.0
	attack.radius = 0.2
	await _hit_at(attack, attack.reach * stats.total_size())
	t.check("the distance of a hit grows with the body", _dealt() > 0.0, _dealt())
	attack.shape = AttackData.Shape.AROUND
	attack.radius = 3.0
	await _hit_at(attack, attack.radius * stats.total_size())
	t.check("and so does its size", _dealt() > 0.0, _dealt())
	dummy.position = ARENA + Vector3(0.0, 0.0, -1.2)


func _hit_at(attack: AttackData, distance: float) -> void:
	dummy.position = ARENA + Vector3(0.0, 0.0, -distance)
	_dummy_stats().reset()
	await t.step(2)
	t.player.combat._start(CombatController.Hand.RIGHT, attack, null)
	await t.step(30)


# --- Movement ---

func _test_movement() -> void:
	await _as(&"assassin", 20)
	await t.place(TestRunner.OPEN_GROUND)
	t.input.move = TestRunner.EAST
	await t.step(60)
	t.check("dexterity makes faster", absf(t.speed() - 7.0 * 1.276) < 0.02, t.speed())
	t.input.crouch = true
	await t.step(4)
	t.check("a fast walk does not become a slide", t.state() == MovementState.CROUCH, t.state())
	t.input.release_all()
	await _as(&"tank", 20)
	await t.place(TestRunner.OPEN_GROUND)
	t.input.move = TestRunner.EAST
	await t.step(60)
	t.check("others are slower", absf(t.speed() - 7.0 * 1.084) < 0.02, t.speed())
	t.input.release_all()
	await t.step(20)


func _test_jump_height() -> void:
	for level: int in [1, 20]:
		await _as(&"assassin", level)
		await t.place(TestRunner.OPEN_GROUND)
		var apex: float = await t._jump_apex(60)
		var wanted: float = 2.2 * (1.0 + t.player.attributes.total.elasticity * 0.008)
		t.check("elasticity jumps higher, level %d" % level, absf(apex - wanted) < 0.1, [apex, wanted])
	await _as(&"assassin", 20)
	await t.place(Vector3(28.95, 4.0, -23.0), false)
	await t.step_until(func() -> bool: return t.state() == MovementState.WALL_SLIDE, 20)
	var start: float = t.player.position.y
	t.input.jump = true
	var highest: float = start
	for i: int in 50:
		await t.step(1)
		highest = maxf(highest, t.player.position.y)
	t.check("wall jumps too", absf(highest - start - 2.2 * 1.24) < 0.15, highest - start)
	t.input.release_all()
	await t.place(ARENA)


# --- Helpers ---

func _as(id: StringName, level: int) -> void:
	t.player.queue_class(id)
	await t.place(ARENA)
	t.player.progression.queue_level(level)
	await t.step(2)
	stats.reset()


func _add_ally(where: Vector3) -> Player:
	var ally: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	ally.position = where
	t.player.get_parent().add_child(ally)
	var source: ScriptedInputSource = ScriptedInputSource.new()
	ally.add_child(source)
	ally.input_source = source
	return ally


func _dummy_stats() -> Stats:
	return Stats.find_in(dummy)


## Damage of a primed fireball's hit on the dummy, without the burning it leaves.
func _fireball_hit() -> float:
	var amounts: Array[float] = []
	var listen: Callable = func(amount: float, _type: DamageType.Kind, _critical: bool) -> void: amounts.append(amount)
	_dummy_stats().damaged.connect(listen)
	t.player.combat.prime((load("res://resources/spells/fireball.tres") as PrimeAttackSpell).attack)
	_aim_at_dummy()
	await _click()
	_dummy_stats().damaged.disconnect(listen)
	Statuses.find_in(dummy).clear()
	return amounts[0] if not amounts.is_empty() else 0.0


## Full health and no statuses: the fireball sets it burning.
func _fresh_dummy() -> void:
	_dummy_stats().reset()
	Statuses.find_in(dummy).clear()


func _dealt() -> float:
	return 100.0 - _dummy_stats().health


func _aim_at_dummy() -> void:
	t.input.look = (dummy.global_position + Vector3.UP * 0.7 - CombatController.muzzle_position(t.player.position, t.input.aim)).normalized()


func _click(wait: int = 60) -> void:
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(wait)


func _click_alt() -> void:
	t.input.attack_alt = true
	await t.step(2)
	t.input.attack_alt = false
	await t.step(60)


## Ticks an attack with the dagger takes.
func _attack_ticks() -> int:
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	var ticks: int = 0
	while t.player.combat.current != null and ticks < 100:
		ticks += 1
		await t.step(1)
	return ticks


func _lone() -> Stats:
	var lone: Stats = Stats.new()
	lone.max_health = 1000.0
	lone.health_regen = 0.0
	t.add_child(lone)
	return lone


## Health lost to one hit.
func _lost(target: Stats, amount: float, type: DamageType.Kind = DamageType.Kind.PHYSICAL) -> float:
	target.reset()
	target.take_hit(Hit.make(amount, type, Stats.NO_SOURCE))
	return 1000.0 - target.health


func _dodge_series(target: Stats, count: int) -> Array[bool]:
	var result: Array[bool] = []
	for i: int in count:
		result.append(_lost(target, 10.0) == 0.0)
	return result

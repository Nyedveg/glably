class_name DamageTests
extends RefCounted
## Damage types, critical hits and damage numbers.

const ARENA: Vector3 = Vector3(-8.0, 0.05, 38.0)

var t: TestRunner
var items: ItemTests
var stats: Stats
var dummy: Node3D


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	stats = t.player.stats


func run() -> void:
	t.player.queue_class(&"assassin")
	await t.place(ARENA)
	items.clear()
	dummy = CombatTests.DUMMY_SCENE.instantiate() as Node3D
	dummy.position = ARENA + Vector3(0.0, 0.0, -1.2)
	t.player.get_parent().add_child(dummy)
	await _test_types()
	await _test_numbers()
	await _test_collected_numbers()
	await _test_fading()
	await _test_criticals()
	await _test_critical_projectile()
	_test_seeded()
	await _test_critical_bonuses()
	stats.critical_chance = 0.0
	dummy.queue_free()
	items.clear()
	await t.step(2)


func _test_types() -> void:
	var types: Array[DamageType.Kind] = []
	var listen: Callable = func(_amount: float, type: DamageType.Kind, _critical: bool) -> void: types.append(type)
	_dummy_stats().damaged.connect(listen)
	await _click()
	t.player.combat.prime((load("res://resources/spells/fireball.tres") as PrimeAttackSpell).attack)
	_aim_at_dummy()
	await _click()
	_dummy_stats().damaged.disconnect(listen)
	# The fireball sets it burning, which deals fire too.
	Statuses.find_in(dummy).clear()
	t.check("punches are physical, fireballs are fire", types.slice(0, 2) == [DamageType.Kind.PHYSICAL, DamageType.Kind.FIRE]
		and types.slice(2).all(func(type: DamageType.Kind) -> bool: return type == DamageType.Kind.FIRE), types)
	await t.place(ARENA)
	types.clear()
	stats.damaged.connect(listen)
	await t.place(Vector3(-13.0, 0.05, 15.0))
	await t.step(5)
	stats.damaged.disconnect(listen)
	t.check("pads are environment damage", not types.is_empty() and types[0] == DamageType.Kind.ENVIRONMENT, types.size())
	t.check("every type has its own colour", DamageType.COLORS.values().size() == DamageType.Kind.size() and _all_different(DamageType.COLORS.values()), "")
	await t.place(ARENA)


func _test_numbers() -> void:
	await _wait_for_numbers_to_go()
	_dummy_stats().reset()
	await _click(8)
	var numbers: Array[DamageNumber] = _numbers()
	t.check("a hit shows one number", numbers.size() == 1 and numbers[0].text == "5", numbers.size())
	if not numbers.is_empty():
		t.check("in the colour of its type", numbers[0].modulate.is_equal_approx(Color(DamageType.COLORS[DamageType.Kind.PHYSICAL], numbers[0].modulate.a)), numbers[0].modulate)
		t.check("with the normal outline", _same_hue(numbers[0].outline_modulate, DamageType.OUTLINE), numbers[0].outline_modulate)
	await _wait_for_numbers_to_go()
	_dummy_stats().take_damage(10.0, Stats.NO_SOURCE, DamageType.Kind.FIRE, true)
	numbers = _numbers()
	t.check("a critical hit stands out", numbers.size() == 1 and _same_hue(numbers[0].outline_modulate, DamageType.CRITICAL_OUTLINE) and numbers[0].font_size > DamageNumber.NORMAL_SIZE, "")
	t.check("but keeps the colour of magic damage", numbers.size() == 1 and _same_hue(numbers[0].modulate, DamageNumber.MAGIC_COLOR), "")


func _test_collected_numbers() -> void:
	await _wait_for_numbers_to_go()
	for i: int in 12:
		_dummy_stats().take_damage(0.25, Stats.NO_SOURCE, DamageType.Kind.ENVIRONMENT)
	t.check("tiny damage is collected", _numbers().is_empty(), _numbers().size())
	await t.step(40)
	var numbers: Array[DamageNumber] = _numbers()
	t.check("and shown as one number", numbers.size() == 1 and numbers[0].text == "3", numbers.size())


func _test_fading() -> void:
	await _wait_for_numbers_to_go()
	_dummy_stats().take_damage(10.0)
	var number: DamageNumber = _numbers()[0]
	var start: Vector3 = number.global_position
	await t.step(20)
	var early: float = number.modulate.a
	t.check("numbers float up", number.global_position.y > start.y + 0.2, number.global_position.y - start.y)
	await t.step(25)
	t.check("and fade gradually", early < 1.0 and early > 0.3 and number.modulate.a < early - 0.2, [early, number.modulate.a])
	t.check("outline included", is_equal_approx(number.outline_modulate.a, number.modulate.a), number.outline_modulate.a)
	await t.step(40)
	t.check("until they are gone", not is_instance_valid(number), "")


func _test_criticals() -> void:
	stats.critical_chance = 1.0
	_dummy_stats().reset()
	var criticals: Array[bool] = []
	var listen: Callable = func(_amount: float, _type: DamageType.Kind, critical: bool) -> void: criticals.append(critical)
	_dummy_stats().damaged.connect(listen)
	await _click()
	t.check("a critical hit deals more", is_equal_approx(_dealt(), 5.0 * stats.critical_damage) and criticals == [true], _dealt())
	stats.critical_chance = 0.0
	_dummy_stats().reset()
	await _click()
	_dummy_stats().damaged.disconnect(listen)
	t.check("without the chance it does not", is_equal_approx(_dealt(), 5.0) and criticals == [true, false], _dealt())


func _test_critical_projectile() -> void:
	items.wear("crossbow")
	stats.critical_chance = 1.0
	_dummy_stats().reset()
	_aim_at_dummy()
	await _click()
	t.check("shots can be critical", is_equal_approx(_dealt(), CombatTests.hit_of("crossbow") * 1.5), _dealt())
	stats.critical_chance = 0.0
	items.clear()


func _test_seeded() -> void:
	var combat: CombatController = t.player.combat
	stats.critical_chance = 0.5
	var rolls: Array[Array] = []
	for run_index: int in 2:
		combat._random.seed = 77
		var sequence: Array[bool] = []
		for i: int in 60:
			sequence.append(combat.roll_critical() > 1.0)
		rolls.append(sequence)
	stats.critical_chance = 0.0
	t.check("same seed, same rolls", rolls[0] == rolls[1], "")
	t.check("and they are mixed", rolls[0].count(true) > 15 and rolls[0].count(true) < 45, rolls[0].count(true))


func _test_critical_bonuses() -> void:
	var bonus: StatBonuses = StatBonuses.new()
	bonus.critical_chance = 0.2
	bonus.critical_damage = 0.5
	stats.critical_chance = 0.05
	stats.set_bonuses(bonus)
	t.check("bonuses raise chance and damage", is_equal_approx(stats.total_critical_chance(), 0.25) and is_equal_approx(stats.total_critical_damage(), 2.0), "")
	bonus.critical_chance = 5.0
	stats.set_bonuses(bonus)
	t.check("the chance ends at 100%", stats.total_critical_chance() == 1.0, "")
	stats.set_bonuses(StatBonuses.new())
	await t.step(1)


# --- Helpers ---

func _dummy_stats() -> Stats:
	return Stats.find_in(dummy)


func _dealt() -> float:
	return 100.0 - _dummy_stats().health


func _aim_at_dummy() -> void:
	t.input.look = (dummy.global_position + Vector3.UP * 0.7 - t.player.combat.muzzle_at(t.player.position, t.input.aim)).normalized()


func _click(wait: int = 50) -> void:
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(wait)


func _numbers() -> Array[DamageNumber]:
	var result: Array[DamageNumber] = []
	for node: Node in dummy.get_parent().get_children():
		if node is DamageNumber and not node.is_queued_for_deletion():
			result.append(node as DamageNumber)
	return result


func _wait_for_numbers_to_go() -> void:
	await t.step_until(func() -> bool: return _numbers().is_empty(), 120)


func _same_hue(a: Color, b: Color) -> bool:
	return Color(a, 1.0).is_equal_approx(Color(b, 1.0))


func _all_different(colors: Array) -> bool:
	for i: int in colors.size():
		if colors.find(colors[i]) != i:
			return false
	return true

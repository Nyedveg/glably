class_name Round22WeaponsTests
extends RefCounted
## Round 22, weapons: primitives with today's numbers, damage and reach factors, claws that count as
## unarmed, the chance of a status, chains, flurries, cooldowns, a thrown special of a melee weapon,
## damage over time, stuns, the float of attacks in the air, new hand movements and card lines.

const DUMMY: PackedScene = preload("res://scenes/maps/training_dummy.tscn")
const STRAWMAN: PackedScene = preload("res://scenes/enemies/strawman.tscn")
const TURRET: PackedScene = preload("res://scenes/maps/practice_turret.tscn")
const ARENA: Vector3 = Vector3(5.0, 0.05, 38.0)
const ATTACKS: String = "res://resources/attacks/"

var t: TestRunner
var items: ItemTests
var player: Player
var combat: CombatController
var motor: MovementMotor
## Dummies made by the tests, freed at the end.
var _made: Array[Node3D] = []


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player
	combat = player.combat
	motor = player.movement.motor


func run() -> void:
	t.use_config(TestRunner.neutral_config())
	player.queue_class(&"rogue")
	await t.place(ARENA)
	items.clear()
	_test_primitives_keep_numbers()
	_test_primitive_order()
	_test_factors()
	_test_claws()
	_test_status_chance()
	await _test_chain()
	await _test_flurry()
	await _test_reach()
	await _test_thrown_special()
	await _test_over_time()
	await _test_stun_player()
	await _test_stun_enemies()
	await _test_air_float()
	_test_float_gravity()
	await _test_hand_motions()
	_test_card()
	for made: Node3D in _made:
		made.queue_free()
	items.clear()
	await t.place(ARENA)


# --- Primitives ---

func _test_primitives_keep_numbers() -> void:
	# id: primitive, primary, special, fallback, off hand, pace factor, damage, reach, radius, scaling sum.
	var expected: Dictionary[String, Array] = {
		"short_sword": ["shortsword", "sword_swing", "sword_spin", "", Vector3.ZERO, 0.88, 7.9546, 1.1, 1.0, 0.5681],
		"dagger": ["dagger", "dagger_stab", "dagger_lunge", "", Vector3.ZERO, 1.04, 3.8462, 1.0, 0.7, 0.3366],
		"maul": ["greathammer", "maul_swing", "maul_slam", "", Vector3(0, 0, -0.24), 0.9, 13.3333, 1.3, 1.2, 0.8334],
		"staff": ["staff", "staff_shot", "", "staff_bonk", Vector3(0, 0, -0.45), 0.67, 10.4477, 1.1, 0.8, 0.5224],
		"twig_bow": ["bow", "bow_shot", "", "", Vector3(0, 0, 0.26), 1.16, 6.4655, 1.1, 0.8, 0.3448],
		"crossbow": ["crossbow", "crossbow_shot", "", "", Vector3(0, -0.06, -0.38), 0.7, 15.7143, 1.1, 0.8, 0.7143],
		"flintlock": ["flintlock", "flintlock_shot", "", "", Vector3.ZERO, 1.01, 14.8515, 1.1, 0.8, 0.693],
		"blunderbuss": ["blunderbuss", "blunderbuss_shot", "", "", Vector3(0, 0.02, -0.34), 0.69, 5.0724, 1.1, 0.8, 0.1739],
		"kicking_crossbow": ["crossbow", "kicking_shot", "", "", Vector3(0, -0.07, -0.36), 0.7, 11.4285, 1.1, 0.8, 0.5],
	}
	for id: String in expected:
		var row: Array = expected[id]
		var weapon: WeaponData = ItemTests.load_item(id) as WeaponData
		var sum: float = 0.0
		for kind: AttributeValues.Kind in AttributeValues.NAMES:
			sum += weapon.scaling.get_value(kind)
		var same: bool = (weapon.primitive != null and weapon.primitive.resource_path.get_file().get_basename() == row[0]
			and _attack_name(weapon.primary) == row[1] and _attack_name(weapon.special) == row[2] and _attack_name(weapon.fallback) == row[3]
			and weapon.off_hand_point.is_equal_approx(row[4]) and absf(weapon.pace_factor() - (row[5] as float)) < 0.001
			and absf(weapon.primary.total_damage() - (row[6] as float)) < 0.001 and is_equal_approx(weapon.primary.reach, row[7])
			and is_equal_approx(weapon.primary.radius, row[8]) and absf(sum - (row[9] as float)) < 0.001
			and weapon.damage_factor == 1.0 and weapon.reach_factor == 1.0)
		t.check("%s is made from the %s primitive with the same attacks and numbers" % [id, row[0]], same,
			[_attack_name(weapon.primary), _attack_name(weapon.special), _attack_name(weapon.fallback), weapon.off_hand_point, weapon.pace_factor(), weapon.primary.total_damage(), sum])
	t.check("the Maul is called Greathammer and keeps its id", ItemTests.load_item("maul").display_name == "Greathammer" and ItemTests.load_item("maul").id == &"maul", "")
	t.check("the shield has no primitive and no attacks", (ItemTests.load_item("shield") as WeaponData).primitive == null and (ItemTests.load_item("shield") as WeaponData).primary == null, "")


func _attack_name(attack: AttackData) -> String:
	return attack.resource_path.get_file().get_basename() if attack != null else ""


func _test_primitive_order() -> void:
	var hammer: WeaponPrimitive = load("res://resources/weapons/greathammer.tres") as WeaponPrimitive
	var own: AttackData = load(ATTACKS + "sword_swing.tres") as AttackData
	var first: WeaponData = WeaponData.new()
	first.primary = own
	first.off_hand_point = Vector3.UP
	first.primitive = hammer
	var later: WeaponData = WeaponData.new()
	later.primitive = hammer
	later.primary = own
	t.check("the weapon's own attack wins over the primitive's, set before or after it",
		first.primary == own and later.primary == own and first.special == hammer.special and later.special == hammer.special, [first.primary, later.primary])
	t.check("and so does its own grip point", first.off_hand_point == Vector3.UP and later.off_hand_point == hammer.off_hand_point, first.off_hand_point)
	var copy: WeaponData = ItemTests.load_item("maul").duplicate() as WeaponData
	var maul: WeaponData = ItemTests.load_item("maul") as WeaponData
	t.check("a duplicated weapon keeps what its primitive gave", copy.primary == maul.primary and copy.special == maul.special and copy.off_hand_point == maul.off_hand_point and copy.primitive == maul.primitive, "")
	var creative: CreativeMenu = t.map.get_node("Shell/CreativeLayer/CreativeMenu") as CreativeMenu
	var armed: bool = creative._all.filter(func(data: ItemData) -> bool: return data is WeaponData).all(
		func(data: ItemData) -> bool: return (data as WeaponData).style == WeaponData.Style.SHIELD or (data as WeaponData).primary != null)
	t.check("the creative menu's weapons have their attacks", armed, "")


func _test_factors() -> void:
	items.clear()
	var sword: ItemInstance = items.wear("short_sword")
	var bigger: WeaponData = (sword.data as WeaponData).duplicate() as WeaponData
	bigger.damage_factor = 1.5
	var big: ItemInstance = ItemInstance.create(bigger, sword.quality)
	var attack: AttackData = bigger.primary
	player.attributes.total.might = 10.0
	var scaled: float = combat.scaling_damage(attack, sword)
	var scaled_big: float = combat.scaling_damage(attack, big)
	player.refresh_stats()
	t.check("the damage factor multiplies the base damage", is_equal_approx(combat.base_damage(attack, big), combat.base_damage(attack, sword) * 1.5), combat.base_damage(attack, big))
	t.check("and what attributes add", scaled > 0.0 and is_equal_approx(scaled_big, scaled * 1.5), [scaled, scaled_big])
	t.check("the factors are 1 for punches and specials", CombatController.damage_factor_of(null) == 1.0 and CombatController.reach_factor_of(ItemInstance.create(ItemTests.load_item("chalice"))) == 1.0, "")


func _test_claws() -> void:
	items.clear()
	items.wear("stone_fists")
	var claws: WeaponPrimitive = WeaponPrimitive.new()
	claws.primary = load(ATTACKS + "dagger_stab.tres") as AttackData
	claws.unarmed = true
	var data: WeaponData = WeaponData.new()
	data.primitive = claws
	var item: ItemInstance = ItemInstance.create(data)
	var bonus: float = player.stats.total_unarmed_damage()
	t.check("claws count as unarmed: unarmed damage adds to their attacks", data.is_unarmed() and bonus > 0.0 and is_equal_approx(combat.base_damage(claws.primary, item), claws.primary.damage + bonus), [bonus, combat.base_damage(claws.primary, item)])
	var dagger: ItemInstance = ItemInstance.create(ItemTests.load_item("dagger"))
	t.check("other weapons do not", not (dagger.data as WeaponData).is_unarmed() and is_equal_approx(combat.base_damage(claws.primary, dagger), claws.primary.damage), "")
	items.clear()


# --- Traits ---

func _test_status_chance() -> void:
	var attack: AttackData = (load(ATTACKS + "sword_swing.tres") as AttackData).duplicate() as AttackData
	attack.status = StatusTests.status("bleeding")
	attack.status_chance = 0.3
	attack.chain_count = 2
	var given: Array[bool] = []
	var start: int = combat._random.state
	for i: int in 200:
		var hit: Hit = Hit.make(1.0, DamageType.Kind.PHYSICAL, Vector3.ZERO)
		combat._add_status(hit, attack)
		given.append(hit.status != null and hit.chain_count == 2)
	var count: int = given.count(true)
	t.check("a status with a 30% chance comes about that often, the chain with it", count > 40 and count < 80, count)
	combat._random.state = start
	var again: Array[bool] = []
	for i: int in 200:
		var hit: Hit = Hit.make(1.0, DamageType.Kind.PHYSICAL, Vector3.ZERO)
		combat._add_status(hit, attack)
		again.append(hit.status != null)
	t.check("with the seeded generator: the same rolls again", again == given, "")
	attack.status_chance = 1.0
	var before: int = combat._random.state
	var sure: Hit = Hit.make(1.0, DamageType.Kind.PHYSICAL, Vector3.ZERO)
	combat._add_status(sure, attack)
	t.check("a sure status rolls nothing, so critical hits stay as they were", sure.status == attack.status and combat._random.state == before, "")
	attack.status_chance = 0.0
	var never: Hit = Hit.make(1.0, DamageType.Kind.PHYSICAL, Vector3.ZERO)
	combat._add_status(never, attack)
	t.check("and a chance of 0 never gives it", never.status == null and never.chain_count == 0, "")
	var copy: Hit = sure.with(2.0, Vector3.ONE)
	t.check("a copied hit (explosions, shots) keeps its chain", copy.chain_count == 2 and copy.chain_radius == attack.chain_radius and copy.chain_share == attack.chain_share, copy.chain_count)


func _test_chain() -> void:
	var first: Node3D = _dummy(ARENA + Vector3(0.0, 0.0, -1.3))
	var near: Node3D = _dummy(ARENA + Vector3(2.0, 0.0, -1.3))
	var further: Node3D = _dummy(ARENA + Vector3(-3.0, 0.0, -1.3))
	var far: Node3D = _dummy(ARENA + Vector3(0.0, 0.0, -7.0))
	await t.place(ARENA)
	var hit: Hit = Hit.make(10.0, DamageType.Kind.FIRE, ARENA, player)
	hit.chain_count = 1
	hit.chain_radius = 4.0
	hit.chain_share = 0.5
	_stats(first).take_hit(hit)
	t.check("a chain jumps to the nearest other enemy for its share, of the same type", _near(_lost(first), 10.0) and _near(_lost(near), 5.0) and _lost(further) == 0.0 and _lost(far) == 0.0 and player.stats.health == player.stats.total_max_health(), [_lost(first), _lost(near), _lost(further), _lost(far)])
	_reset([first, near, further, far])
	var wall: BlockoutBox = BlockoutBox.new()
	wall.size = Vector3(0.2, 3.0, 2.0)
	wall.position = ARENA + Vector3(-1.5, 0.0, -1.3)
	player.get_parent().add_child(wall)
	await t.step(2)
	hit.chain_count = 3
	_stats(first).take_hit(hit)
	t.check("up to its count, not through walls nor beyond its reach", _near(_lost(near), 5.0) and _lost(further) == 0.0 and _lost(far) == 0.0, [_lost(near), _lost(further), _lost(far)])
	wall.queue_free()
	await t.step(2)
	_reset([first, near, further, far])
	items.clear()
	var attack: AttackData = (load(ATTACKS + "sword_swing.tres") as AttackData).duplicate() as AttackData
	attack.chain_count = 2
	attack.chain_share = 0.25
	var sword: ItemInstance = _wear_weapon(attack)
	await _click()
	var dealt: float = combat.total_damage(attack, sword)
	t.check("a melee hit chains", _near(_lost(first), dealt) and _near(_lost(near), dealt * 0.25) and _near(_lost(further), dealt * 0.25), [_lost(first), _lost(near), _lost(further)])
	t.check("chained hits jump no further", _lost(far) == 0.0, _lost(far))
	near.queue_free()
	further.queue_free()
	far.queue_free()
	_made = [first]
	_reset([first])


func _test_flurry() -> void:
	var dummy: Node3D = _made[0]
	items.clear()
	var attack: AttackData = (load(ATTACKS + "sword_swing.tres") as AttackData).duplicate() as AttackData
	attack.hits = 3
	attack.active = 0.3
	var sword: ItemInstance = _wear_weapon(attack)
	await _click()
	t.check("a flurry hits a target as often as it says", _near(_lost(dummy), combat.total_damage(attack, sword) * 3.0), _lost(dummy) / combat.total_damage(attack, sword))
	_reset([dummy])
	attack.hits = 4
	attack.active = 0.04
	await _click()
	t.check("all of them, even with strikes shorter than a tick", _near(_lost(dummy), combat.total_damage(attack, sword) * 4.0), _lost(dummy) / combat.total_damage(attack, sword))
	_reset([dummy])


func _test_reach() -> void:
	var dummy: Node3D = _made[0]
	dummy.global_position = ARENA + Vector3(0.0, 0.0, -3.4)
	items.clear()
	items.wear("short_sword")
	await t.place(ARENA)
	_reset([dummy])
	await _click()
	var missed: bool = _lost(dummy) == 0.0
	items.clear()
	var longer: WeaponData = (ItemTests.load_item("short_sword") as WeaponData).duplicate() as WeaponData
	longer.reach_factor = 2.0
	var item: ItemInstance = ItemInstance.create(longer)
	player.inventory.pick_up(item)
	player.inventory.apply(InventoryCommand.to_slot(item, Equipment.Slot.WEAPON_RIGHT))
	await _click()
	t.check("the reach factor makes melee reach further and wider", missed and _lost(dummy) > 0.0, [missed, _lost(dummy)])
	items.clear()
	dummy.global_position = ARENA + Vector3(0.0, 0.0, -1.3)
	_reset([dummy])


func _test_thrown_special() -> void:
	var dummy: Node3D = _made[0]
	dummy.global_position = ARENA + Vector3(0.0, 0.0, -4.0)
	await t.place(ARENA)
	_reset([dummy])
	items.clear()
	var throw: AttackData = (load(ATTACKS + "crossbow_shot.tres") as AttackData).duplicate() as AttackData
	throw.motion = &"throw"
	throw.cooldown = 2.0
	throw.status = StatusTests.status("bleeding")
	var swing: AttackData = load(ATTACKS + "sword_swing.tres") as AttackData
	_wear_weapon(swing, throw)
	var shots: Array[Projectile] = []
	var on_shot: Callable = func(projectile: Projectile) -> void: shots.append(projectile)
	combat.projectile_launched.connect(on_shot)
	t.input.look = (HitQuery.center_of(dummy) - CombatController.muzzle_position(player.position, t.input.aim)).normalized()
	await _click_alt(30)
	t.check("a melee weapon's special can be a throw", shots.size() == 1 and _lost(dummy) > 0.0, [shots.size(), _lost(dummy)])
	t.check("its status comes with the projectile", Statuses.find_in(dummy).has(&"bleeding"), "")
	t.check("its cooldown counts down", combat.cooldown_left(throw) > 1.2 and combat.cooldown_left(throw) < 1.6, combat.cooldown_left(throw))
	await t.step(25)
	await _click_alt(4)
	t.check("and until then it cannot be thrown again, though the throw is over", shots.size() == 1 and combat.current == null, [shots.size(), combat.current])
	await t.step(60)
	await _click_alt(6)
	t.check("afterwards it can", shots.size() == 2, shots.size())
	combat.projectile_launched.disconnect(on_shot)
	await t.step(40)
	t.input.look = InputFrame.DEFAULT_LOOK
	Statuses.find_in(dummy).clear()
	dummy.global_position = ARENA + Vector3(0.0, 0.0, -1.3)
	_reset([dummy])


func _test_over_time() -> void:
	var dummy: Node3D = _made[0]
	var stats: Stats = _stats(dummy)
	var hard: StatBonuses = StatBonuses.new()
	hard.dodge_chance = 1.0
	hard.flat_reduction = 2.0
	var half: float = stats.dodge_half
	stats.dodge_half = 0.0
	stats.set_bonuses(hard)
	stats.take_hit(Hit.make(5.0, DamageType.Kind.PHYSICAL, ARENA, player))
	t.check("a sure dodge dodges a normal hit", _lost(dummy) == 0.0, _lost(dummy))
	var portion: Hit = Hit.make(5.0, DamageType.Kind.PHYSICAL, Stats.NO_SOURCE, player)
	portion.over_time = true
	stats.take_hit(portion)
	t.check("damage over time is never dodged and flat reduction leaves it whole", _near(_lost(dummy), 5.0), _lost(dummy))
	_reset([dummy])
	var statuses: Statuses = Statuses.find_in(dummy)
	statuses.apply(StatusTests.status("bleeding"), player)
	stats.set_bonuses(hard)
	await t.step(64)
	var bleeding: StatusData = StatusTests.status("bleeding")
	t.check("bleeding is physical damage over time that gets through", bleeding.damage_type == DamageType.Kind.PHYSICAL and _near(_lost(dummy), bleeding.damage * Statuses.DAMAGE_INTERVAL * 2.0), _lost(dummy))
	statuses.clear()
	_reset([dummy])
	stats.set_bonuses(StatBonuses.new())
	var resistant: StatBonuses = StatBonuses.new()
	resistant.magic_resistance = 1.0
	statuses.apply(StatusTests.status("burning"), player)
	stats.set_bonuses(resistant)
	await t.step(31)
	var burning: StatusData = StatusTests.status("burning")
	t.check("burning is fire damage over time, and magic resistance still halves it", burning.damage_type == DamageType.Kind.FIRE and _near(_lost(dummy), burning.damage * Statuses.DAMAGE_INTERVAL * 0.5), _lost(dummy))
	statuses.clear()
	stats.dodge_half = half
	stats.set_bonuses(StatBonuses.new())
	_reset([dummy])


# --- Stuns ---

func _test_stun_player() -> void:
	items.clear()
	await t.place(ARENA + Vector3(-6.0, 0.0, 0.0))
	var stunned: StatusData = StatusTests.status("stunned")
	t.check("stunned is a stun", stunned.is_stun and not StatusTests.status("slowed").is_stun, "")
	player.statuses.apply(stunned, null, 1.0, null, 2.0)
	t.input.move = TestRunner.NORTH
	await t.step(15)
	t.input.move = Vector2.ZERO
	t.check("a stunned player does not walk", t.speed() < 0.1 and player.statuses.is_stunned(), t.speed())
	t.input.attack = true
	t.input.jump = true
	await t.step(3)
	t.input.attack = false
	t.input.jump = false
	await t.step(2)
	t.check("nor attack or jump", combat.current == null and motor.on_floor and player.velocity.y <= 0.0, [combat.current, player.velocity.y])
	await t.double_tap(InputActions.MOVE_LEFT)
	await t.step(1)
	t.check("nor dash", t.state() != MovementState.DASH, t.state())
	var kept: bool = player.input_buffer.get_history(1.0).any(func(record: InputRecord) -> bool: return record.action == InputActions.JUMP and record.pressed and record.consumed)
	t.check("its presses stay in the history, used up", kept, "")
	Knockback.push(player, Vector3(0.0, 9.0, 0.0))
	await t.step(1)
	t.check("but a push still throws it, as hard as ever", player.velocity.y > 8.0, player.velocity.y)
	await t.step_until(func() -> bool: return not player.statuses.is_stunned(), 150)
	await t.step_until(func() -> bool: return motor.on_floor, 90)
	t.input.jump = true
	await t.step(3)
	t.input.jump = false
	await t.step(2)
	t.check("afterwards it moves again", not player.statuses.is_stunned() and not motor.on_floor, motor.on_floor)
	await t.step(60)


func _test_stun_enemies() -> void:
	await t.place(ARENA + Vector3(-6.0, 0.0, 0.0))
	var straw: Strawman = STRAWMAN.instantiate() as Strawman
	straw.position = player.position + Vector3(0.0, 0.05, -6.0)
	player.get_parent().add_child(straw)
	straw.reset_physics_interpolation()
	await t.step(2)
	var statuses: Statuses = Statuses.find_in(straw)
	statuses.apply(StatusTests.status("stunned"), player, 1.0, null, 3.0)
	var start: Vector3 = straw.global_position
	await t.step(40)
	var still: float = Vector2(straw.global_position.x - start.x, straw.global_position.z - start.z).length()
	t.check("a stunned strawman stands still", still < 0.05, still)
	Knockback.push(straw, Vector3(0.0, 0.0, 6.0))
	await t.step(5)
	t.check("but is thrown", straw.global_position.z > start.z + 0.3, straw.global_position.z - start.z)
	statuses.remove(&"stunned")
	await t.step(30)
	var closer: float = straw.global_position.distance_to(player.global_position)
	await t.step(20)
	t.check("and walks again afterwards", straw.global_position.distance_to(player.global_position) < closer - 0.2, closer)
	straw.queue_free()
	# Stunned before its first tick.
	var turret: PracticeTurret = TURRET.instantiate() as PracticeTurret
	turret.position = player.position + Vector3(0.0, 0.0, -8.0)
	player.get_parent().add_child(turret)
	Statuses.find_in(turret).apply(StatusTests.status("stunned"), player, 1.0, null, 3.0)
	await t.step(30)
	t.check("a stunned turret does not shoot", turret._wait == 0.0 and turret._find_target() == player, turret._wait)
	Statuses.find_in(turret).remove(&"stunned")
	await t.step(2)
	t.check("and shoots again afterwards", turret._wait > 0.0, turret._wait)
	turret.queue_free()
	await t.step(60)
	player.stats.reset()


# --- Floating on attacks ---

func _test_air_float() -> void:
	items.clear()
	items.wear("short_sword")
	await t.launch(Vector3.ZERO)
	await t.step(2)
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(12)
	t.check("the first melee attack in the air holds the body up", motor.is_floating() and player.velocity.y >= -t.config.float_max_fall_speed - 0.01, player.velocity.y)
	await t.step_until(func() -> bool: return not motor.is_floating(), 40)
	await t.step(8)
	t.check("for a while: without hits it falls again", not motor.is_floating() and player.velocity.y < -2.0, player.velocity.y)
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(3)
	t.check("only the first attack of an airtime floats", not motor.is_floating(), motor.air_float_left)
	await t.step_until(func() -> bool: return motor.on_floor, 120)
	await t.step(30)
	t.check("landing gives it back", not motor._air_attack_used, "")
	# A target in the air keeps the float going while the hits land.
	var dummy: Node3D = _made[0]
	dummy.global_position = TestRunner.OPEN_GROUND + Vector3(0.0, 3.6, -1.3)
	await t.launch(Vector3.ZERO)
	_reset([dummy])
	var height: float = player.position.y
	t.input.attack = true
	await t.step(90)
	t.check("hits that land keep it up", not motor.on_floor and height - player.position.y < 2.0 and _lost(dummy) > 0.0, [height - player.position.y, _lost(dummy)])
	var before: float = player.velocity.y
	t.check("still floating", motor.is_floating(), motor.air_float_left)
	Knockback.push(player, Vector3(0.0, 8.0, 0.0))
	t.input.attack = false
	await t.step(1)
	t.check("a push ends it, with all its strength in the same tick", not motor.is_floating() and absf(player.velocity.y - (before + 8.0 - t.config.gravity / 60.0)) < 0.05, [before, player.velocity.y])
	await t.step_until(func() -> bool: return motor.on_floor, 150)
	dummy.global_position = ARENA + Vector3(0.0, 0.0, -1.3)
	_reset([dummy])
	items.clear()
	items.wear("crossbow")
	await t.launch(Vector3.ZERO)
	t.input.attack = true
	await t.step(4)
	t.input.attack = false
	t.check("shots do not float", not motor.is_floating(), motor.air_float_left)
	await t.step_until(func() -> bool: return motor.on_floor, 120)
	await t.step(40)
	items.clear()


func _test_float_gravity() -> void:
	var lift: float = t.config.float_gravity_scale
	var fall: float = t.config.gravity * t.config.fall_gravity_multiplier
	motor.air_float_left = 1.0
	motor.fall_multiplier = 1.0
	player.velocity.y = -0.5
	motor.apply_gravity(0.1)
	var floated: float = player.velocity.y
	motor.fall_multiplier = 0.05
	player.velocity.y = -0.5
	motor.apply_gravity(0.1)
	var lower: float = player.velocity.y
	player.velocity.y = -0.95
	motor.apply_gravity(0.1)
	var capped: float = player.velocity.y
	player.velocity.y = 3.0
	motor.apply_gravity(0.1)
	var rising: float = player.velocity.y
	motor.air_float_left = 0.0
	player.refresh_stats()
	player.velocity = Vector3.ZERO
	t.check("floating scales the fall's gravity", is_equal_approx(floated, -0.5 - fall * lift * 0.1), floated)
	t.check("a lower fall scale (Aloft) wins", is_equal_approx(lower, -0.5 - fall * 0.05 * 0.1), lower)
	t.check("the fall is capped", is_equal_approx(capped, -t.config.float_max_fall_speed), capped)
	t.check("rising is not slowed", is_equal_approx(rising, 3.0 - t.config.gravity * 0.1), rising)


# --- Looks and cards ---

func _test_hand_motions() -> void:
	var rest: HandPose = HandPose.make(HandMotion.REST, Vector3.ZERO)
	for motion: StringName in [&"thrust", &"flurry", &"claw", &"channel", &"flick"]:
		var attack: AttackData = AttackData.new()
		attack.motion = motion
		attack.hits = 3
		attack.active = 0.3
		var finite: bool = true
		var moved: bool = false
		for i: int in 40:
			var pose: HandPose = HandMotion.attack(attack, attack.duration() * i / 39.0, 1.0, 10.0, rest)
			finite = finite and pose.offset.is_finite() and pose.angles.is_finite()
			moved = moved or pose.offset.distance_to(rest.offset) > 0.2
		t.check("the %s movement exists" % motion, finite and moved, motion)
	var flurry: AttackData = AttackData.new()
	flurry.motion = &"flurry"
	flurry.hits = 3
	flurry.windup = 0.0
	flurry.active = 0.3
	var peaks: int = 0
	var reaches: Array[float] = []
	for i: int in 61:
		reaches.append(HandMotion.attack(flurry, 0.3 * i / 60.0, 1.0, 0.0, rest).offset.z)
	for i: int in range(1, 60):
		peaks += 1 if reaches[i] > reaches[i - 1] and reaches[i] >= reaches[i + 1] else 0
	t.check("a flurry stabs once per strike", peaks == 3, peaks)
	t.check("claw and channel use both hands", HandMotion.uses_both_hands(&"claw") and HandMotion.uses_both_hands(&"channel") and not HandMotion.uses_both_hands(&"stab"), "")
	items.clear()
	await t.place(ARENA + Vector3(-6.0, 0.0, 0.0))
	var claw: AttackData = (load(ATTACKS + "sword_swing.tres") as AttackData).duplicate() as AttackData
	claw.motion = &"claw"
	_wear_weapon(claw)
	t.input.attack = true
	await t.step(3)
	t.input.attack = false
	var left: FloatingHand = player.get_node("HandLeft") as FloatingHand
	var right: FloatingHand = player.get_node("HandRight") as FloatingHand
	t.check("so the other hand swipes too", combat.current == claw and left._is_attacking() and right._is_attacking(), "")
	await t.step(40)
	items.clear()


func _test_card() -> void:
	var attack: AttackData = (load(ATTACKS + "sword_swing.tres") as AttackData).duplicate() as AttackData
	attack.status = StatusTests.status("bleeding")
	attack.status_chance = 0.3
	attack.chain_count = 2
	attack.hits = 3
	attack.cooldown = 4.0
	var data: WeaponData = (ItemTests.load_item("short_sword") as WeaponData).duplicate() as WeaponData
	data.primary = attack
	var card: ItemCard = ItemCard.of(ItemInstance.create(data), player)
	var titles: PackedStringArray = []
	for move: ItemCard.Move in card.moves:
		titles.append(move.title.strip_edges())
	var lines: bool = "Hits 3 times" in titles and "30% chance: Bleeding" in titles and "30% chance: chains to 2" in titles and "Cooldown 4 s" in titles
	t.check("the card says what else an attack does, under it", lines and titles.find("Hits 3 times") == titles.find(attack.display_name) + 1, titles)
	t.check("and what its status does", card.row("Bleeding for") != null and card.row("Damage per second") != null, "")
	var plain: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("short_sword")), player)
	t.check("plain attacks add no lines", plain.moves.size() == 2, plain.moves.size())


# --- Helpers ---

func _dummy(where: Vector3) -> Node3D:
	var dummy: Node3D = DUMMY.instantiate() as Node3D
	dummy.position = where
	player.get_parent().add_child(dummy)
	dummy.reset_physics_interpolation()
	_made.append(dummy)
	return dummy


func _stats(dummy: Node3D) -> Stats:
	return Stats.find_in(dummy)


func _lost(dummy: Node3D) -> float:
	var stats: Stats = Stats.find_in(dummy)
	return stats.total_max_health() - stats.health


func _near(a: float, b: float) -> bool:
	return absf(a - b) < 0.001


func _reset(dummies: Array[Node3D]) -> void:
	for dummy: Node3D in dummies:
		Stats.find_in(dummy).reset()


## Wears a Short Sword with other attacks.
func _wear_weapon(primary: AttackData, special: AttackData = null) -> ItemInstance:
	var data: WeaponData = (ItemTests.load_item("short_sword") as WeaponData).duplicate() as WeaponData
	data.primary = primary
	data.special = special if special != null else data.special
	var item: ItemInstance = ItemInstance.create(data, ItemQuality.all()[0])
	player.inventory.pick_up(item)
	player.inventory.apply(InventoryCommand.to_slot(item, Equipment.Slot.WEAPON_RIGHT))
	return item


func _click() -> void:
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(50)


func _click_alt(after: int) -> void:
	t.input.attack_alt = true
	await t.step(2)
	t.input.attack_alt = false
	await t.step(after)

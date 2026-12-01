class_name ThirdSpecialTests
extends RefCounted
## The third special of every class: chalice, marked deck, horn (taunt), banner, chain, grapnel.

const SPOT: Vector3 = Vector3(-22.0, 0.05, 40.0)
const DUMMY: PackedScene = preload("res://scenes/maps/training_dummy.tscn")
const SKELETON: PackedScene = preload("res://scenes/enemies/skeleton.tscn")
const CRATE: PackedScene = preload("res://scenes/props/crate.tscn")
const UP: StringName = InputActions.MOVE_UP
const DOWN: StringName = InputActions.MOVE_DOWN
const LEFT: StringName = InputActions.MOVE_LEFT
const RIGHT: StringName = InputActions.MOVE_RIGHT

var t: TestRunner
var items: ItemTests
var player: Player


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player


func run() -> void:
	t.use_config(TestRunner.neutral_config())
	await _test_chalice()
	await _test_card()
	await _test_fan()
	await _test_call()
	await _test_taunt()
	await _test_turret_taunt()
	await _test_banner()
	await _test_chain()
	await _test_grapnel()
	await _test_slow_fall()
	player.statuses.clear()
	items.clear()
	player.queue_class(&"assassin")
	await t.place(SPOT)


# --- Paladin ---

func _test_chalice() -> void:
	await _as(&"tank", "chalice")
	var ally: Player = _add_ally(SPOT + Vector3(5.0, 0.0, 0.0))
	var far: Player = _add_ally(SPOT + Vector3(0.0, 0.0, 9.5))
	var dummy: Node3D = _add(DUMMY, Vector3(-3.0, 0.0, 0.0))
	await t.step(20)
	for hurt: Player in [player, ally, far]:
		hurt.stats.take_damage(50.0)
	await _cast([DOWN, UP, UP])
	t.check("the chalice mends its owner for some gloop", player.statuses.has(&"mended") and _paid(25.0), player.stats.gloop)
	t.check("and allies within 8 m", ally.statuses.has(&"mended") and not far.statuses.has(&"mended"), "")
	t.check("never enemies", not Statuses.find_in(dummy).has(&"mended"), "")
	var before: float = ally.stats.health
	await t.step(60)
	var wanted: float = 6.0 + ally.stats.health_regen_rate()
	t.check("6 health per second", absf(ally.stats.health - before - wanted) < 0.5, ally.stats.health - before)
	await t.step(250)
	t.check("for 5 s", not ally.statuses.has(&"mended"), "")
	items.clear()
	items.wear("chalice", InventoryCommand.ANY_SLOT, 13)
	player.stats.reset()
	player.stats.take_damage(80.0)
	await _cast([DOWN, UP, UP])
	before = player.stats.health
	await t.step(60)
	t.check("more at a higher tier", absf(player.stats.health - before - 24.0 - player.stats.health_regen_rate()) < 0.6, player.stats.health - before)
	for node: Node3D in [ally, far, dummy]:
		node.queue_free()
	_done()
	await t.step(2)


# --- Rogue ---

func _test_card() -> void:
	await _as(&"assassin", "marked_deck")
	var dummy: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -5.0))
	await t.step(5)
	await _cast([RIGHT, UP])
	t.check("a card waits for the next attack", player.combat.primed != null and _paid(6.0), player.stats.gloop)
	_aim_at(dummy)
	await _attack(40)
	t.check("the card hits", is_equal_approx(_lost(dummy), 10.0), _lost(dummy))
	t.check("and marks", Statuses.find_in(dummy).has(&"marked"), "")
	var health: float = Stats.find_in(dummy).health
	Stats.find_in(dummy).take_hit(Hit.make(20.0, DamageType.Kind.PHYSICAL, Vector3.ZERO))
	t.check("marked ones take 15% more", is_equal_approx(health - Stats.find_in(dummy).health, 23.0), health - Stats.find_in(dummy).health)
	await t.step(370)
	t.check("for 6 s", not Statuses.find_in(dummy).has(&"marked"), "")
	dummy.queue_free()
	_done()
	await t.step(2)


func _test_fan() -> void:
	await _as(&"assassin", "marked_deck")
	var dummy: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -5.0))
	await t.step(5)
	var shots: Array[Vector3] = []
	var listen: Callable = func(projectile: Projectile) -> void: shots.append(projectile.velocity.normalized())
	player.combat.projectile_launched.connect(listen)
	await _cast([LEFT, UP, RIGHT])
	t.check("a fan costs more", _paid(12.0), player.stats.gloop)
	_aim_at(dummy)
	await _attack(40)
	player.combat.projectile_launched.disconnect(listen)
	t.check("three cards", shots.size() == 3, shots.size())
	if shots.size() == 3:
		var flat: Array[float] = []
		for shot: Vector3 in shots:
			flat.append(rad_to_deg(Vector2(shot.x, shot.z).angle_to(Vector2(shots[1].x, shots[1].z))))
		t.check("spread evenly", absf(absf(flat[0]) - 8.0) < 0.01 and absf(absf(flat[2]) - 8.0) < 0.01 and signf(flat[0]) != signf(flat[2]), flat)
	t.check("the middle one hits and marks", is_equal_approx(_lost(dummy), 8.0) and Statuses.find_in(dummy).has(&"marked"), _lost(dummy))
	player.stats.critical_chance = 0.5
	var mixed: Array[bool] = [false]
	var roll: Callable = func(projectile: Projectile) -> void: shots.append(Vector3(1.0 if projectile._hit.is_critical else 0.0, 0.0, 0.0))
	player.combat.projectile_launched.connect(roll)
	for i: int in 6:
		shots.clear()
		player.stats.gloop = 100.0
		await _cast([LEFT, UP, RIGHT])
		await _attack(30)
		mixed[0] = mixed[0] or (shots.size() == 3 and shots[0] != shots[1] or shots[1] != shots[2])
	player.combat.projectile_launched.disconnect(roll)
	player.stats.critical_chance = 0.0
	t.check("every card rolls its own critical hit", mixed[0], "")
	dummy.queue_free()
	_done()
	await t.step(2)


func _test_call() -> void:
	await _as(&"assassin", "marked_deck")
	var marked: Node3D = _add(DUMMY, Vector3(4.0, 0.0, -4.0))
	# At the highest tier the call finishes it, which the map's dummies never allow.
	Stats.find_in(marked).undying = false
	var other: Node3D = _add(DUMMY, Vector3(-4.0, 0.0, -4.0))
	var plain: Node3D = _add(DUMMY, Vector3(0.0, 0.0, 6.0))
	var far: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -16.0))
	var ally: Player = _add_ally(SPOT + Vector3(0.0, 0.0, -2.0))
	await t.step(5)
	var mark: StatusData = load("res://resources/statuses/marked.tres") as StatusData
	for body: Node3D in [marked, other, far, ally]:
		Statuses.find_in(body).apply(mark, null)
	await _cast([RIGHT, LEFT, RIGHT])
	t.check("call costs 20", _paid(20.0), player.stats.gloop)
	t.check("marked enemies take the damage, with the mark", is_equal_approx(_lost(marked), 22.0 * 1.15) and is_equal_approx(_lost(other), 22.0 * 1.15), [_lost(marked), _lost(other)])
	t.check("and lose the mark", not Statuses.find_in(marked).has(&"marked"), "")
	t.check("others are left alone", _lost(plain) == 0.0, _lost(plain))
	t.check("and so are those too far", _lost(far) == 0.0 and Statuses.find_in(far).has(&"marked"), _lost(far))
	t.check("and allies", ally.stats.health == ally.stats.total_max_health() and ally.statuses.has(&"marked"), ally.stats.health)
	items.clear()
	items.wear("marked_deck", InventoryCommand.ANY_SLOT, 13)
	Stats.find_in(marked).reset()
	Statuses.find_in(marked).apply(mark, null)
	player.stats.gloop = 100.0
	await _cast([RIGHT, LEFT, RIGHT])
	t.check("more at a higher tier", is_equal_approx(_lost(marked), 22.0 * 4.0 * 1.15) or Stats.find_in(marked).is_dead(), _lost(marked))
	for node: Node3D in [marked, other, plain, far, ally]:
		node.queue_free()
	_done()
	await t.step(2)


# --- Paladin and Warrior ---

func _test_taunt() -> void:
	await _as(&"tank", "horn")
	var straw: Enemy = _add(SKELETON, Vector3(0.0, 0.1, -9.0)) as Enemy
	var ally: Player = _add_ally(SPOT + Vector3(0.0, 0.0, -7.0))
	await t.step(10)
	t.check("the skeleton goes for whoever is nearest", straw._find_target() == ally, straw._find_target())
	await _cast([UP, UP])
	t.check("the horn taunts for some gloop", Statuses.find_in(straw).has(&"taunted") and _paid(20.0), player.stats.gloop)
	t.check("then it goes for the knight", straw._find_target() == player, straw._find_target())
	t.check("allies are not taunted", ally.statuses.all().is_empty() and player.statuses.all().is_empty(), "")
	var other: Enemy = _add(SKELETON, Vector3(3.0, 0.1, -9.0)) as Enemy
	Statuses.find_in(other).apply(load("res://resources/statuses/slowed.tres") as StatusData, player)
	t.check("other statuses do not taunt", Statuses.find_in(other).taunter() == null, Statuses.find_in(other).taunter())
	other.queue_free()
	straw.global_position = SPOT + Vector3(0.0, 0.1, 30.0)
	await t.step(2)
	t.check("wherever it is", straw._find_target() == player, straw._find_target())
	player.stats.health_regen = 0.0
	player.stats.take_hit(Hit.make(10000.0, DamageType.Kind.ENVIRONMENT, Vector3.ZERO))
	t.check("but not once the knight is dead", Statuses.find_in(straw).taunter() == null, Statuses.find_in(straw).taunter())
	await t.place(SPOT)
	Statuses.find_in(straw).apply(load("res://resources/statuses/taunted.tres") as StatusData, player)
	await t.step(370)
	straw.global_position = SPOT + Vector3(0.0, 0.1, -9.0)
	await t.step(2)
	t.check("for 6 s", not Statuses.find_in(straw).has(&"taunted") and straw._find_target() == ally, straw._find_target())
	straw.global_position = SPOT + Vector3(0.0, 0.1, -12.0)
	await t.step(2)
	await _cast([UP, UP])
	t.check("not those further than 10 m", not Statuses.find_in(straw).has(&"taunted"), "")
	straw.queue_free()
	ally.queue_free()
	_done()
	await t.step(2)


func _test_turret_taunt() -> void:
	await _as(&"tank", "horn")
	var turret: PracticeTurret = t.map.get_node("PracticeTurret") as PracticeTurret
	var home: Vector3 = turret.global_position
	turret.global_position = SPOT + Vector3(0.0, 0.0, -9.5)
	var ally: Player = _add_ally(SPOT + Vector3(0.0, 0.0, -5.0))
	await t.step(5)
	t.check("the turret aims at the nearest", turret._find_target() == ally, turret._find_target())
	await _cast([UP, UP])
	t.check("taunted, at the knight", turret._find_target() == player, turret._find_target())
	player.global_position = SPOT + Vector3(0.0, 0.0, 6.0)
	await t.step(2)
	t.check("unless it cannot reach the knight", turret._find_target() == ally, turret._find_target())
	turret.global_position = home
	Statuses.find_in(turret).clear()
	ally.queue_free()
	_done()
	await t.step(2)


func _test_banner() -> void:
	await _as(&"tank", "banner")
	var ally: Player = _add_ally(SPOT + Vector3(3.0, 0.0, -2.0))
	var dummy: Node3D = _add(DUMMY, Vector3(-3.0, 0.0, -2.0))
	await t.step(10)
	await _cast([UP, DOWN, DOWN])
	var own: Array[Build] = Build.all_of(player)
	var life: float = own[0].lifetime if not own.is_empty() else 0.0
	t.check("the banner is planted in front", own.size() == 1 and own[0].get_parent().global_position.z < player.global_position.z - 1.0 and _paid(30.0), own.size())
	await t.step(70)
	t.check("its owner attacks faster", player.statuses.has(&"rallied") and is_equal_approx(player.stats.total_attack_speed(), 1.25), player.stats.total_attack_speed())
	t.check("so do allies near it", ally.statuses.has(&"rallied"), "")
	t.check("not enemies", Statuses.find_in(dummy).all().is_empty(), "")
	ally.stats.take_damage(40.0)
	var hurt: float = ally.stats.health
	await t.step(60)
	t.check("the banner does not heal", absf(ally.stats.health - hurt - ally.stats.health_regen_rate()) < 0.2, ally.stats.health - hurt)
	player.global_position = SPOT + Vector3(0.0, 0.0, 9.0)
	await t.step(160)
	t.check("only near the banner", not player.statuses.has(&"rallied") and ally.statuses.has(&"rallied"), "")
	t.check("it lasts 45 s", absf(life - 45.0) < 0.1, life)
	own[0].tear_down()
	await t.step(140)
	t.check("and ends with it", not ally.statuses.has(&"rallied"), "")
	ally.queue_free()
	dummy.queue_free()
	_done()
	await t.step(2)


# --- Berserker ---

func _test_chain() -> void:
	await _as(&"tank", "chain")
	var crate: RigidBody3D = _add(CRATE, Vector3(0.0, 0.46, -6.0)) as RigidBody3D
	await t.step(20)
	await _cast([RIGHT, RIGHT, DOWN])
	t.check("a chain waits for the next attack", player.combat.primed != null and _paid(18.0), player.stats.gloop)
	_aim_at(crate)
	await _attack(60)
	var away: float = _flat(crate.global_position - player.global_position)
	t.check("objects are pulled to the brute", away < 2.6, away)
	crate.queue_free()
	var straw: Enemy = _add(SKELETON, Vector3(0.0, 0.1, -6.5)) as Enemy
	await t.step(10)
	player.stats.gloop = 100.0
	await _cast([RIGHT, RIGHT, DOWN])
	_aim_at(straw)
	var nearest: float = INF
	t.input.attack = true
	await t.step(3)
	t.input.attack = false
	for i: int in 50:
		await t.step(1)
		nearest = minf(nearest, _flat(straw.global_position - player.global_position))
	t.check("so are enemies, and hurt", nearest < 2.6 and is_equal_approx(80.0 - Stats.find_in(straw).health, 12.0), [nearest, Stats.find_in(straw).health])
	straw.queue_free()
	var ally: Player = _add_ally(SPOT + Vector3(0.0, 0.0, -6.0))
	await t.step(20)
	player.stats.gloop = 100.0
	await _cast([RIGHT, RIGHT, DOWN])
	_aim_at(ally)
	await _attack(50)
	t.check("allies are pulled but not hurt", _flat(ally.global_position - player.global_position) < 3.0 and ally.stats.health == ally.stats.total_max_health(), [_flat(ally.global_position - player.global_position), ally.stats.health])
	ally.queue_free()
	var distant: RigidBody3D = _add(CRATE, Vector3(0.0, 0.46, -9.0)) as RigidBody3D
	await t.step(20)
	player.stats.gloop = 100.0
	await _cast([RIGHT, RIGHT, DOWN])
	_aim_at(distant)
	await _attack(40)
	t.check("it reaches 7 m", distant.global_position.distance_to(SPOT + Vector3(0.0, 0.41, -9.0)) < 0.3, distant.global_position)
	distant.queue_free()
	_done()
	await t.step(2)


# --- Marksman ---

func _test_grapnel() -> void:
	await _as(&"ranger", "grapnel")
	var wall: BlockoutBox = BlockoutBox.new()
	wall.size = Vector3(8.0, 10.0, 1.0)
	wall.position = SPOT + Vector3(0.0, -0.05, -11.0)
	player.get_parent().add_child(wall)
	await t.step(5)
	await _cast([UP, UP])
	t.check("the next shot is a hook", player.combat.primed != null and _paid(15.0), player.stats.gloop)
	var target: Vector3 = SPOT + Vector3(0.0, 6.0, -10.5)
	t.input.look = (target - CombatController.muzzle_position(player.global_position, t.input.aim)).normalized()
	t.input.attack = true
	await t.step(3)
	t.input.attack = false
	var nearest: float = INF
	for i: int in 50:
		await t.step(1)
		nearest = minf(nearest, (player.global_position + Vector3.UP * 0.5).distance_to(target))
	t.check("the marksman is pulled to where it lands", nearest < 1.5, nearest)
	t.check("and floats", player.statuses.has(&"aloft"), "")
	wall.queue_free()
	await t.place(SPOT)
	player.statuses.clear()
	player.stats.gloop = 100.0
	await _cast([UP, UP])
	t.input.look = Vector3(0.0, 0.6, -0.8)
	await _attack(40)
	t.check("a hook that lands nowhere does nothing", player.movement.motor.on_floor and not player.statuses.has(&"aloft") and _flat(player.global_position - SPOT) < 0.1, player.global_position)
	_done()
	await t.step(2)


func _test_slow_fall() -> void:
	await _as(&"ranger", "grapnel")
	var aloft: StatusData = load("res://resources/statuses/aloft.tres") as StatusData
	await t.place(SPOT + Vector3.UP * 30.0, false)
	await t.step(30)
	var normal: float = -player.velocity.y
	await t.place(SPOT + Vector3.UP * 30.0, false)
	player.statuses.apply(aloft, player)
	var slowest: float = 0.0
	for i: int in 30:
		await t.step(1)
		slowest = maxf(slowest, -player.velocity.y)
	t.check("aloft falls slowly", slowest <= 35.0 * 0.35 + 0.01 and slowest < normal * 0.6, [slowest, normal])
	await t.place(SPOT + Vector3.UP * 30.0, false)
	player.statuses.apply(aloft, player)
	await t.step(1)
	player.velocity = Vector3.ZERO
	await t.step(15)
	t.check("gravity is weaker", absf(-player.velocity.y - 32.0 * 1.25 * 0.35 * 0.25) < 0.4, -player.velocity.y)
	player.velocity = Vector3(0.0, -30.0, 0.0)
	await t.step(2)
	t.check("and a fast fall is caught", -player.velocity.y <= 35.0 * 0.35 + 0.01, -player.velocity.y)
	await t.place(SPOT + Vector3.UP * 10.0, false)
	player.statuses.clear()
	await t.step(1)
	player.velocity = Vector3(12.0, 5.0, 0.0)
	Knockback.throw_to(player, player.global_position + Vector3(0.0, 2.0, -6.0), 0.5)
	await t.step(1)
	t.check("a throw goes where it should, whatever the speed before", absf(player.velocity.x) < 0.5 and absf(player.velocity.z + 12.0) < 0.5, player.velocity)
	await t.step(160)
	t.check("for 3 s", not player.statuses.has(&"aloft") and is_equal_approx(player.movement.motor.fall_multiplier, 1.0), "")
	_done()
	await t.step(2)


# --- Helpers ---

func _as(id: StringName, special: String) -> void:
	player.queue_class(id)
	await t.place(SPOT)
	items.clear()
	items.wear(special)
	player.statuses.clear()
	player.stats.reset()
	player.stats.gloop_regen = 0.0


func _done() -> void:
	player.statuses.clear()
	player.refresh_stats()
	player.stats.reset()
	items.clear()


func _add(scene: PackedScene, offset: Vector3) -> Node3D:
	var made: Node3D = scene.instantiate() as Node3D
	made.position = SPOT + offset
	player.get_parent().add_child(made)
	made.reset_physics_interpolation()
	return made


func _add_ally(where: Vector3) -> Player:
	var ally: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	ally.position = where
	player.get_parent().add_child(ally)
	var source: ScriptedInputSource = ScriptedInputSource.new()
	ally.add_child(source)
	ally.input_source = source
	ally.attributes.config = player.attributes.config
	ally.refresh_stats()
	ally.stats.reset()
	return ally


func _lost(body: Node3D) -> float:
	var stats: Stats = Stats.find_in(body)
	return stats.total_max_health() - stats.health


func _flat(offset: Vector3) -> float:
	return Vector2(offset.x, offset.z).length()


func _paid(cost: float) -> bool:
	return absf(player.stats.gloop - (100.0 - cost)) < 0.5


func _aim_at(body: Node3D) -> void:
	t.input.look = (HitQuery.center_of(body) - player.combat.muzzle_at(player.global_position, t.input.aim)).normalized()


## Enters a command in casting mode and lets go.
func _cast(command: Array[StringName]) -> void:
	t.input.cast = true
	await t.step(2)
	for key: StringName in command:
		await t.tap(key)
	t.input.cast = false
	await t.step(2)


func _attack(ticks: int) -> void:
	t.input.attack = true
	await t.step(3)
	t.input.attack = false
	await t.step(ticks)

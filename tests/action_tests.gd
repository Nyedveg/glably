class_name ActionTests
extends RefCounted
## Class actions: dash, double jump, shield bash and charged jump.

const ARENA: Vector3 = Vector3(-18.0, 0.05, 38.0)
const CRATE: PackedScene = preload("res://scenes/props/crate.tscn")

var t: TestRunner
var items: ItemTests
var stats: Stats
var motor: MovementMotor
var neutral: AttributeConfig
var real: AttributeConfig


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	stats = t.player.stats
	motor = t.motor
	neutral = TestRunner.neutral_config()
	real = load("res://resources/attribute_config.tres") as AttributeConfig


func run() -> void:
	t.use_config(neutral)
	await _test_own_copy()
	await _test_only_rogues_dash()
	await _test_dash_after_respawn()
	await _test_dash_scaling()
	await _test_double_jump()
	await _test_double_jump_adds_up()
	await _test_double_jump_limits()
	await _test_double_jump_comes_back()
	await _test_double_jump_comes_last()
	await _test_double_jump_before_landing()
	await _test_double_jump_scaling()
	await _test_charge()
	await _test_charge_gloop()
	await _test_charge_is_lost()
	await _test_charge_only_tanks()
	await _test_charge_scaling()
	await _test_bash()
	await _test_bash_needs()
	await _test_bash_area()
	await _test_bash_pushes()
	await _test_bash_scaling()
	await _test_bash_allies()
	await _test_slam()
	t.use_config(neutral)
	t.player.queue_class(&"assassin")
	await t.place(ARENA)
	items.clear()


func _test_own_copy() -> void:
	await _as(&"tank")
	t.check("every player has an own copy of the action", t.player.action.action != t.player.character_class.action and t.player.action.action is ChargedJumpAction, "")


# --- Dash ---

func _test_only_rogues_dash() -> void:
	for id: StringName in [&"caster", &"tank"]:
		await _as(id)
		await t.double_tap(InputActions.MOVE_UP)
		t.check("a %s does not dash" % id, t.state() != MovementState.DASH and stats.gloop == 100.0, t.state())
	await _as(&"assassin")
	await t.double_tap(InputActions.MOVE_UP)
	t.check("a rogue does", t.state() == MovementState.DASH, t.state())


func _test_dash_after_respawn() -> void:
	await _as(&"assassin")
	await t.tap(InputActions.MOVE_UP)
	t.player.queue_respawn()
	await t.step(2)
	await t.tap(InputActions.MOVE_UP)
	t.check("a tap before a respawn does not count", t.state() != MovementState.DASH and stats.gloop == 100.0, [t.state(), stats.gloop])


func _test_dash_scaling() -> void:
	var distances: Array[float] = []
	# The same length at both levels, so only Elasticity differs (round 25 made level 10's dash longer).
	var dash: DashAction = load("res://resources/actions/dash.tres") as DashAction
	var long_duration: float = dash.long_duration
	dash.long_duration = dash.duration
	for level: int in [1, 20]:
		t.use_config(real)
		await _as(&"assassin", level)
		await t.place(TestRunner.OPEN_GROUND)
		await t.double_tap(InputActions.MOVE_RIGHT)
		var start: float = t.player.position.x
		await t.step_until(func() -> bool: return t.state() != MovementState.DASH, 30)
		distances.append(t.player.position.x - start)
	dash.long_duration = long_duration
	var wanted: float = (1.0 + 30.0 * 0.012) / (1.0 + 7.5 * 0.012)
	t.check("elasticity dashes further", absf(distances[1] / distances[0] - wanted) < 0.06, [distances, wanted])
	t.use_config(neutral)


# --- Double jump ---

func _test_double_jump() -> void:
	await _as(&"caster")
	await t.place(TestRunner.OPEN_GROUND)
	t.player.velocity = Vector3(5.0, 0.0, 0.0)
	var used: Array[int] = [0]
	var count: Callable = func() -> void: used[0] += 1
	t.player.action.used.connect(count)
	await _jump()
	await t.step_until(func() -> bool: return t.player.velocity.y < 0.0, 60)
	var top: float = t.player.position.y
	t.check("the first jump is free", stats.gloop == 100.0 and used[0] == 0, stats.gloop)
	var along: float = t.speed()
	await _jump()
	t.check("jump again in the air", t.player.velocity.y > 8.0 and t.state() == MovementState.AIRBORNE, t.player.velocity.y)
	t.check("for some gloop", absf(stats.gloop - 88.0) < 0.5 and used[0] == 1, stats.gloop)
	t.check("without losing speed", t.speed() > along - 0.5, [along, t.speed()])
	var highest: float = await _highest(60)
	t.check("as high as it should", absf(highest - top - 2.0) < 0.2, highest - top)
	t.player.action.used.disconnect(count)


func _test_double_jump_adds_up() -> void:
	await _as(&"caster")
	await t.place(TestRunner.OPEN_GROUND + Vector3.UP * 5.0, false)
	t.player.velocity = Vector3(0.0, 9.0, 0.0)
	await t.step(1)
	await _jump()
	t.check("pressing early keeps the upward speed", t.player.velocity.y > t.config.launch_speed(2.0) + 0.5, t.player.velocity.y)


func _test_double_jump_limits() -> void:
	await _as(&"caster")
	await t.place(TestRunner.OPEN_GROUND)
	await _jump_to_the_top()
	await _jump()
	await t.step(12)
	t.check("one is paid", absf(stats.gloop - 88.0) < 1.5, stats.gloop)
	var falling: float = t.player.velocity.y
	await _jump()
	t.check("only once", t.player.velocity.y < falling and stats.gloop > 87.0, [falling, t.player.velocity.y])
	await t.place(TestRunner.OPEN_GROUND)
	stats.spend_gloop(95.0)
	var failures: Array[int] = [0]
	var count: Callable = func() -> void: failures[0] += 1
	t.player.action.failed.connect(count)
	await _jump_to_the_top()
	await _jump()
	t.player.action.failed.disconnect(count)
	t.check("not without gloop", t.player.velocity.y < 0.0 and failures[0] == 1, [t.player.velocity.y, failures[0]])
	await t.place(TestRunner.OPEN_GROUND)
	await _jump_to_the_top()
	t.input.cast = true
	await t.step(1)
	await _jump()
	t.check("not while casting", t.player.velocity.y < 0.0 and absf(stats.gloop - 100.0) < 0.1, t.player.velocity.y)
	t.input.release_all()
	for id: StringName in [&"assassin", &"tank"]:
		await _as(id)
		await t.place(TestRunner.OPEN_GROUND)
		await _jump_to_the_top()
		await _jump()
		t.check("a %s has no double jump" % id, t.player.velocity.y < 0.0, t.player.velocity.y)


func _test_double_jump_comes_back() -> void:
	await _as(&"caster")
	await t.place(TestRunner.OPEN_GROUND)
	for i: int in 2:
		await _jump_to_the_top()
		await _jump()
		t.check("the ground gives it back, round %d" % i, t.player.velocity.y > 8.0, t.player.velocity.y)
		await t.step_until(func() -> bool: return motor.on_floor, 120)
		await t.step(3)
	# Right face of the single wall.
	await t.place(Vector3(29.6, 3.5, -23.0), false)
	await t.step(3)
	await _jump()
	t.check("used beside a wall", t.player.velocity.y > 8.0, t.player.velocity.y)
	t.input.move = TestRunner.WEST
	var slid: bool = await t.step_until(func() -> bool: return t.state() == MovementState.WALL_SLIDE, 90)
	t.input.move = TestRunner.EAST
	await t.step(16)
	t.input.release_all()
	await _jump()
	t.check("a wall slide gives it back", slid and t.player.velocity.y > 8.0, [slid, t.player.velocity.y])


func _test_double_jump_comes_last() -> void:
	await _as(&"caster")
	await t.place(Vector3(28.95, 4.0, -23.0), false)
	await t.step_until(func() -> bool: return t.state() == MovementState.WALL_SLIDE, 20)
	await _jump()
	t.check("a wall comes first", t.player.velocity.x > 4.0 and absf(stats.gloop - 92.0) < 1.0, [t.player.velocity.x, stats.gloop])
	var vaults: VaultTests = VaultTests.new(t)
	await vaults._setup(1.7)
	await t.place(VaultTests.SPOT + Vector3.UP * 0.6, false)
	t.input.move = TestRunner.NORTH
	t.input.jump = true
	await t.step(2)
	t.check("so does a ledge", t.state() == MovementState.VAULT and stats.gloop == 100.0, [t.state(), stats.gloop])
	t.input.release_all()
	vaults._clear()


func _test_double_jump_before_landing() -> void:
	await _as(&"caster")
	await t.place(TestRunner.OPEN_GROUND + Vector3.UP * 2.0, false)
	await t.step_until(func() -> bool: return t.player.position.y < 0.5, 60)
	t.input.jump = true
	var rose: bool = await t.step_until(func() -> bool: return t.player.velocity.y > 5.0, 10)
	t.check("a press just before landing is a normal jump", rose and stats.gloop == 100.0, [rose, stats.gloop])
	t.input.release_all()


func _test_double_jump_scaling() -> void:
	t.use_config(real)
	await _as(&"caster", 20)
	await t.place(TestRunner.OPEN_GROUND + Vector3.UP * 5.0, false)
	await t.step(6)
	var start: float = t.player.position.y
	await _jump()
	var highest: float = await _highest(60)
	t.check("elasticity jumps higher in the air", absf(highest - start - 2.0 * (1.0 + 28.0 * 0.012)) < 0.3, highest - start)
	t.use_config(neutral)


# --- Charged jump ---

func _test_charge() -> void:
	await _as(&"tank")
	var normal: float = await _charged_apex(0)
	t.check("a jump without crouching is normal", absf(normal - 2.2) < 0.1, normal)
	t.check("and free", stats.gloop == 100.0, stats.gloop)
	var full: float = await _charged_apex(70)
	t.check("a full charge triples it", absf(full - 6.6) < 0.15, full)
	var half: float = await _charged_apex(30)
	t.check("half a charge is in between", half > 3.9 and half < 4.9, half)
	await t.place(TestRunner.OPEN_GROUND)
	t.input.crouch = true
	await t.step(30)
	var visual: BlobVisual = t.player.get_node("BlobVisual") as BlobVisual
	var early: float = t.player.action.charge()
	await t.step(60)
	t.check("the charge builds up and stops at 1", early > 0.3 and early < 0.6 and t.player.action.charge() == 1.0, [early, t.player.action.charge()])
	t.check("it can be seen", visual.current_height() < visual.crouch_scale * 0.85, visual.current_height())
	await t.step(60)
	t.input.jump = true
	await t.step(2)
	t.input.jump = false
	t.check("a full jump costs its gloop", absf(stats.gloop - 75.0) < 0.5, stats.gloop)
	t.check("the charge is used up", t.player.action.charge() == 0.0, t.player.action.charge())
	var highest: float = 0.0
	for i: int in 90:
		await t.step(1)
		highest = maxf(highest, t.player.position.y)
	t.check("letting go does not cut it short", absf(highest - 6.6) < 0.2, highest)
	t.input.release_all()


func _test_charge_gloop() -> void:
	await _as(&"tank")
	await t.place(TestRunner.OPEN_GROUND)
	t.input.crouch = true
	await t.step(70)
	stats.spend_gloop(stats.gloop - 10.0)
	t.input.jump = true
	await t.step(2)
	t.check("without enough it uses what there is", stats.gloop < 0.5, stats.gloop)
	var highest: float = await _highest(90)
	t.check("for a lower jump", absf(highest - 2.2 * (1.0 + 2.0 * 0.4)) < 0.3, highest)
	t.input.release_all()
	await t.place(TestRunner.OPEN_GROUND)
	var failures: Array[int] = [0]
	var count: Callable = func() -> void: failures[0] += 1
	t.player.action.failed.connect(count)
	t.input.crouch = true
	stats.gloop_regen_paused = true
	await t.step(70)
	stats.spend_gloop(stats.gloop)
	stats.gloop = 0.0
	# Regeneration of a single tick is far too little to matter.
	t.input.jump = true
	highest = await _highest(60)
	t.player.action.failed.disconnect(count)
	t.check("with nothing it is a normal jump", highest < 2.4, highest)
	t.input.release_all()


func _test_charge_is_lost() -> void:
	await _as(&"tank")
	await t.place(TestRunner.OPEN_GROUND)
	t.input.crouch = true
	await t.step(60)
	t.input.crouch = false
	await t.step(5)
	t.check("standing up is free", t.player.action.charge() == 0.0 and stats.gloop == 100.0, t.player.action.charge())
	var apex: float = await t._jump_apex(60)
	t.check("then a jump is normal", absf(apex - 2.2) < 0.1, apex)
	t.input.release_all()
	# On the 25 degree ramp.
	await t.place(Vector3(-29.0, 3.1, -12.0 - 3.0 / tan(deg_to_rad(25.0))))
	t.input.crouch = true
	await t.step(30)
	t.check("sliding does not charge", t.state() == MovementState.SLIDE and t.player.action.charge() == 0.0, [t.state(), t.player.action.charge()])
	t.input.release_all()
	await t.place(TestRunner.OPEN_GROUND)
	t.input.crouch = true
	await t.step(30)
	t.input.cast = true
	await t.step(5)
	t.check("casting does not charge", t.player.action.charge() == 0.0, t.player.action.charge())
	t.input.release_all()
	await t.place(TestRunner.OPEN_GROUND + Vector3.UP * 12.0, false)
	t.input.crouch = true
	await t.step(30)
	t.check("falling does not charge", not motor.on_floor and t.player.action.charge() == 0.0, t.player.action.charge())
	t.input.release_all()


func _test_charge_only_tanks() -> void:
	for id: StringName in [&"assassin", &"caster", &"ranger"]:
		await _as(id)
		var apex: float = await _charged_apex(70)
		t.check("a %s does not charge" % id, absf(apex - 2.2) < 0.1 and stats.gloop == 100.0, apex)


func _test_charge_scaling() -> void:
	t.use_config(real)
	await _as(&"tank", 20)
	var apex: float = await _charged_apex(70)
	var wanted: float = 2.2 * (1.0 + 20.0 * 0.008) * (1.0 + 2.0 * (1.0 + 20.0 * 0.012))
	t.check("elasticity charges higher", absf(apex - wanted) < 0.3, [apex, wanted])
	t.use_config(neutral)


# --- Shield bash ---

func _test_bash() -> void:
	var dummy: Node3D = await _guard_against_dummy()
	stats.spend_gloop(40.0)
	var bash: ShieldBashAction = t.player.action.bash
	await _attack()
	t.check("a bash hurts by its own damage, not by the gloop there is", absf(_dealt(dummy) - bash.damage_for(t.player.block.find_shield_item())) < 0.01 and _dealt(dummy) > 0.0, _dealt(dummy))
	t.check("and costs a flat amount", is_equal_approx(stats.gloop, 60.0 - bash.gloop_cost), stats.gloop)
	t.check("it is not an attack", t.player.combat.current == null, "")
	t.check("the knight is not thrown", t.player.velocity.length() < 1.0, t.player.velocity)
	t.check("the block stays up", t.player.block.is_blocking, "")
	var hand: FloatingHand = t.player.get_node("HandLeft") as FloatingHand
	t.check("the shield is thrust forward", hand.velocity.length() > 1.0, hand.velocity)
	t.input.release_all()
	await t.step(20)
	t.check("the click does not become an attack afterwards", t.player.combat.current == null, "")
	dummy.queue_free()


func _test_bash_needs() -> void:
	var dummy: Node3D = await _guard_against_dummy()
	stats.spend_gloop(100.0 - t.player.action.bash.gloop_cost + 1.0)
	var failures: Array[int] = [0]
	var count: Callable = func() -> void: failures[0] += 1
	t.player.action.failed.connect(count)
	await _attack()
	t.player.action.failed.disconnect(count)
	t.check("needs its gloop", _dealt(dummy) == 0.0 and stats.gloop > 1.0 and failures[0] == 1, [_dealt(dummy), stats.gloop, failures[0]])
	t.input.release_all()
	await t.step(20)
	stats.reset()
	await _attack()
	await t.step(40)
	t.check("without blocking it is a normal attack", is_equal_approx(_dealt(dummy), CombatTests.hit_of("short_sword")) and stats.gloop == 100.0, _dealt(dummy))
	t.input.attack_alt = true
	await t.step(3)
	t.input.cast = true
	await t.step(2)
	await _attack()
	t.check("not while casting", is_equal_approx(_dealt(dummy), CombatTests.hit_of("short_sword")) and stats.gloop == 100.0, _dealt(dummy))
	t.input.release_all()
	await t.step(3)
	await _as(&"assassin")
	items.wear("shield")
	Stats.find_in(dummy).reset()
	t.input.attack_alt = true
	await t.step(3)
	await _attack()
	var same: ShieldBashAction = t.player.action.bash
	t.check("every class bashes with a shield the same way", same != null and t.player.block.is_blocking and is_equal_approx(_dealt(dummy), same.damage_for(t.player.block.find_shield_item())) and is_equal_approx(stats.gloop, 100.0 - same.gloop_cost), [_dealt(dummy), stats.gloop])
	await _as(&"tank")
	t.check("the Tank's own action is the high jump, the bash runs beside it", t.player.action.action is ChargedJumpAction and t.player.action.bash != null, "")
	t.input.release_all()
	dummy.queue_free()
	await t.step(2)


func _test_bash_area() -> void:
	var dummy: Node3D = await _guard_against_dummy()
	dummy.global_position = ARENA + Vector3(0.0, 0.0, 1.3)
	await t.step(2)
	await _attack()
	t.check("nothing behind is hit", _dealt(dummy) == 0.0 and stats.gloop < 100.0, _dealt(dummy))
	stats.reset()
	dummy.global_position = ARENA + Vector3(0.0, 0.0, -1.5)
	var wall: BlockoutBox = BlockoutBox.new()
	wall.size = Vector3(4.0, 3.0, 0.1)
	wall.position = ARENA + Vector3(0.0, -0.05, -0.8)
	t.player.get_parent().add_child(wall)
	await t.step(2)
	await _attack()
	t.check("nothing behind a wall is hit", _dealt(dummy) == 0.0 and stats.gloop < 100.0, _dealt(dummy))
	wall.queue_free()
	dummy.queue_free()
	t.input.release_all()
	await t.step(2)


func _test_bash_pushes() -> void:
	var speeds: Array[float] = []
	for rank: int in [0, 13]:
		await _guard()
		items.wear("shield", Equipment.Slot.WEAPON_LEFT, rank)
		await t.step(2)
		var crate: RigidBody3D = CRATE.instantiate() as RigidBody3D
		crate.position = ARENA + Vector3(0.0, 0.46, -1.4)
		t.player.get_parent().add_child(crate)
		await t.step(15)
		var start: Vector3 = crate.global_position
		await _attack()
		var fastest: float = 0.0
		for i: int in 10:
			await t.step(1)
			fastest = maxf(fastest, crate.linear_velocity.length())
		speeds.append(fastest)
		await t.step(20)
		t.check("objects fly away from the shield, tier %d" % rank, crate.global_position.z < start.z - 1.0, crate.global_position - start)
		crate.queue_free()
		t.input.release_all()
		await t.step(2)
	t.check("a harder bash, from a better shield, pushes harder", speeds[1] > speeds[0] * 1.3, speeds)


func _test_bash_scaling() -> void:
	t.use_config(real)
	await _as(&"tank", 20)
	var bash: ShieldBashAction = t.player.action.bash
	var shield: ItemInstance = t.player.block.find_shield_item()
	var might: float = t.player.attributes.total.might
	t.check("might adds damage", might > 30.0 and is_equal_approx(bash.damage_for(shield), 15.0 + might * 0.4), bash.damage_for(shield))
	var better: ItemInstance = ItemInstance.create(shield.data, ItemQuality.all()[3])
	t.check("a better shield multiplies its damage", is_equal_approx(bash.damage_for(better), 15.0 * 1.17 + might * 0.4), bash.damage_for(better))
	var strong: WeaponData = shield.data.duplicate() as WeaponData
	strong.bash_ratio = 2.0
	t.check("so does its ratio", is_equal_approx(bash.damage_for(ItemInstance.create(strong)), 30.0 + might * 0.4), "")
	t.check("the push grows with the damage, never faster than any knockback", bash.push_for(40.0) > bash.push_for(15.0) and bash.push_for(5000.0) <= Knockback.MAX_SPEED, bash.push_for(5000.0))
	t.use_config(neutral)


func _test_bash_allies() -> void:
	await _guard()
	var ally: Player = AttributeTests.new(t)._add_ally(ARENA + Vector3(0.0, 0.0, -1.3))
	await t.step(10)
	await _attack()
	var fastest: float = 0.0
	for i: int in 5:
		await t.step(1)
		fastest = maxf(fastest, ally.velocity.length())
	t.check("allies are thrown", fastest > 8.0 and ally.velocity.z < -4.0, [fastest, ally.velocity])
	t.check("but not hurt", ally.stats.health == ally.stats.total_max_health(), ally.stats.health)
	ally.queue_free()
	t.input.release_all()
	await t.step(2)


# --- Ground slam ---

func _test_slam() -> void:
	await _as(&"tank")
	items.clear()
	items.wear("maul")
	var dummy: Node3D = _add_dummy(ARENA + Vector3(0.0, 0.0, 2.0))
	var crate: RigidBody3D = CRATE.instantiate() as RigidBody3D
	crate.position = ARENA + Vector3(1.8, 0.46, 0.0)
	t.player.get_parent().add_child(crate)
	await t.step(10)
	t.input.attack_alt = true
	await t.step(2)
	t.input.attack_alt = false
	t.check("right click is the slam", t.player.combat.current != null and t.player.combat.current.display_name == "Ground slam" and not t.player.combat.is_zooming, "")
	var fastest: float = 0.0
	var own: float = 0.0
	for i: int in 60:
		await t.step(1)
		fastest = maxf(fastest, crate.linear_velocity.length())
		own = maxf(own, t.player.velocity.length())
	t.check("it hits behind as well", is_equal_approx(_dealt(dummy), CombatTests.special_of("maul")), _dealt(dummy))
	t.check("and throws what is around", fastest > 4.0, fastest)
	t.check("but not the one who slams", own < 1.0, own)
	dummy.queue_free()
	crate.queue_free()
	t.check("a maul takes both hands", t.player.inventory.equipment.is_two_handed(), "")
	items.clear()
	await t.step(2)


# --- Helpers ---

func _as(id: StringName, level: int = 1) -> void:
	t.player.queue_class(id)
	await t.place(ARENA)
	t.player.progression.queue_level(level)
	await t.step(2)
	stats.reset()


## A knight with a raised shield, looking north.
func _guard() -> void:
	await _as(&"tank")
	t.input.attack_alt = true
	await t.step(3)


func _guard_against_dummy() -> Node3D:
	await _guard()
	var dummy: Node3D = _add_dummy(ARENA + Vector3(0.0, 0.0, -1.4))
	await t.step(2)
	return dummy


func _add_dummy(where: Vector3) -> Node3D:
	var dummy: Node3D = CombatTests.DUMMY_SCENE.instantiate() as Node3D
	dummy.position = where
	t.player.get_parent().add_child(dummy)
	return dummy


func _dealt(dummy: Node3D) -> float:
	return 100.0 - Stats.find_in(dummy).health


func _attack() -> void:
	t.input.attack = true
	await t.step(2)
	t.input.attack = false


func _jump() -> void:
	t.input.jump = true
	await t.step(2)
	t.input.jump = false


## A full jump from the ground, up to about its highest point.
func _jump_to_the_top() -> void:
	t.input.jump = true
	await t.step(20)
	t.input.jump = false
	await t.step(2)


## Highest point reached within some ticks.
func _highest(ticks: int) -> float:
	t.input.jump = true
	var highest: float = t.player.position.y
	for i: int in ticks:
		await t.step(1)
		highest = maxf(highest, t.player.position.y)
	t.input.jump = false
	return highest


## Height of a jump after crouching for some ticks.
func _charged_apex(crouch_ticks: int) -> float:
	await t.place(TestRunner.OPEN_GROUND)
	if crouch_ticks > 0:
		t.input.crouch = true
		await t.step(crouch_ticks)
	var start: float = t.player.position.y
	var highest: float = await _highest(90)
	t.input.release_all()
	return highest - start

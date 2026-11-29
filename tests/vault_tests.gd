class_name VaultTests
extends RefCounted
## Vaulting ledges.

## Open ground; the blocks are built here.
const SPOT: Vector3 = Vector3(20.0, 0.05, 36.0)

var t: TestRunner
var motor: MovementMotor
var _blocks: Array[Node] = []


func _init(runner: TestRunner) -> void:
	t = runner
	motor = t.player.movement.motor


func run() -> void:
	await _test_vault()
	await _test_heights()
	await _test_from_the_air()
	await _test_not_held()
	await _test_direction()
	await _test_distance()
	await _test_headroom()
	await _test_needs_floor_on_top()
	await _test_steep_top()
	await _test_slanted_face()
	await _test_exit_speed()
	await _test_no_jump_afterwards()
	await _test_wall_jump_unaffected()
	await _test_no_attack()
	await _test_knockback_interrupts()
	await _test_hands_latch()


func _test_vault() -> void:
	await _setup(1.2)
	t.input.move = TestRunner.NORTH
	t.input.jump = true
	await t.step(2)
	t.check("jumping at a ledge vaults", t.state() == MovementState.VAULT, t.state())
	var highest: float = 0.0
	for i: int in 30:
		await t.step(1)
		highest = maxf(highest, t.player.position.y)
	t.check("ends on top", motor.on_floor and absf(t.player.position.y - 1.2) < 0.05, t.player.position.y)
	t.check("pulled up, not flung", highest < 1.35, highest)
	t.check("ends behind the edge", t.player.position.z < SPOT.z - 1.4, t.player.position.z)


func _test_heights() -> void:
	# From the ground, and only in reach: no height gained by the jump.
	for height: float in [0.5, 1.0, 1.45]:
		await _setup(height)
		t.check("a %.2f m ledge is found" % height, _find() != null, "")
	for height: float in [0.2, 1.6, 3.0]:
		await _setup(height)
		t.check("a %.2f m ledge is not" % height, _find() == null, "")


func _test_from_the_air() -> void:
	await _setup(3.4)
	t.input.move = TestRunner.NORTH
	t.input.jump = true
	var vaulted: bool = await t.step_until(func() -> bool: return t.state() == MovementState.VAULT, 60)
	t.check("a jump extends the reach", vaulted, t.player.position.y)
	await t.step_until(func() -> bool: return motor.on_floor, 60)
	t.check("3.4 m is reached by jump and vault", absf(t.player.position.y - 3.4) < 0.05, t.player.position.y)
	await _setup(3.9)
	t.input.move = TestRunner.NORTH
	t.input.jump = true
	vaulted = await t.step_until(func() -> bool: return t.state() == MovementState.VAULT, 60)
	t.check("3.9 m is not", not vaulted, t.player.position.y)


func _test_not_held() -> void:
	await _setup(1.2)
	t.input.move = TestRunner.NORTH
	t.input.jump = true
	await t.step(1)
	t.input.jump = false
	var vaulted: bool = await t.step_until(func() -> bool: return t.state() == MovementState.VAULT, 40)
	t.check("a tap does not hold on", not vaulted or t.player.position.y < 1.0, t.state())
	await _setup(1.2)
	await t.place(SPOT + Vector3(0.0, 0.9, 0.0), false)
	t.input.move = TestRunner.NORTH
	vaulted = await t.step_until(func() -> bool: return t.state() == MovementState.VAULT, 30)
	t.check("falling past a ledge without jump does not vault", not vaulted, t.state())


func _test_direction() -> void:
	await _setup(1.2)
	t.input.move = TestRunner.SOUTH
	t.input.jump = true
	var vaulted: bool = await t.step_until(func() -> bool: return t.state() == MovementState.VAULT, 30)
	t.check("moving away does not vault", not vaulted, t.state())
	await _setup(1.2)
	t.input.aim = TestRunner.SOUTH
	t.input.jump = true
	vaulted = await t.step_until(func() -> bool: return t.state() == MovementState.VAULT, 30)
	t.check("looking away without input does not vault", not vaulted, t.state())
	await _setup(1.2)
	t.input.aim = TestRunner.NORTH
	t.input.jump = true
	vaulted = await t.step_until(func() -> bool: return t.state() == MovementState.VAULT, 30)
	t.check("looking at the ledge is enough", vaulted, t.state())


func _test_distance() -> void:
	var reach: float = t.config.collider_radius + t.config.vault_reach
	await _setup(1.2, reach - 0.1)
	t.check("in arm's reach", _find() != null, "")
	await _setup(1.2, reach + 0.1)
	t.check("out of arm's reach", _find() == null, "")


func _test_headroom() -> void:
	await _setup(1.2)
	_add(Vector3(6.0, 0.5, 4.0), SPOT + Vector3(0.0, 1.2 + 0.5, -2.6))
	await t.step(2)
	t.check("no room on top", _find() == null, "")
	await _setup(1.2)
	_add(Vector3(6.0, 0.5, 4.0), SPOT + Vector3(0.0, 1.2 + 0.95, -2.6))
	await t.step(2)
	var ledge: Ledge = _find()
	t.check("room to crouch is enough", ledge != null and ledge.needs_crouch, "")
	t.input.move = TestRunner.NORTH
	t.input.jump = true
	await t.step(40)
	t.check("and you end up crouched", motor.crouch.crouched and t.player.position.y > 1.1, [motor.crouch.crouched, t.player.position.y])
	await _setup(1.2)
	_add(Vector3(6.0, 0.5, 1.4), SPOT + Vector3(0.0, 1.5, 0.1))
	await t.step(2)
	t.check("a ceiling above the body is in the way", _find() == null, "")


func _test_needs_floor_on_top() -> void:
	await _setup(0.0)
	_add(Vector3(6.0, 1.2, 0.2), SPOT + Vector3(0.0, 0.0, -0.75))
	await t.step(2)
	t.check("a thin wall has nothing to stand on", _find() == null, "")


func _test_steep_top() -> void:
	await _setup(0.0)
	var ramp: BlockoutRamp = BlockoutRamp.new()
	ramp.angle = 60.0
	ramp.height = 3.0
	ramp.width = 6.0
	ramp.position = SPOT + Vector3(0.0, 0.8, -0.65)
	t.player.get_parent().add_child(ramp)
	_blocks.append(ramp)
	_add(Vector3(6.0, 0.8, 3.0), SPOT + Vector3(0.0, 0.0, -2.15))
	await t.step(2)
	t.check("a top that is too steep is no ledge", _find() == null, "")


func _test_slanted_face() -> void:
	await _setup(0.0)
	var ramp: BlockoutRamp = BlockoutRamp.new()
	# Short enough for the flat top to be felt behind the slanted face.
	ramp.angle = 72.0
	ramp.height = 0.5
	ramp.width = 6.0
	ramp.position = Vector3(SPOT.x, 0.0, SPOT.z - 0.5)
	t.player.get_parent().add_child(ramp)
	_blocks.append(ramp)
	_add(Vector3(6.0, 0.5, 4.0), SPOT + Vector3(0.0, 0.0, -0.5 - ramp.run_length() - 2.0))
	await t.step(2)
	t.check("a slanted face is no ledge", _find() == null, "")


func _test_exit_speed() -> void:
	await _setup(1.0)
	t.input.move = TestRunner.NORTH
	t.input.jump = true
	await t.step(2)
	t.input.move = Vector2.ZERO
	await t.step_until(func() -> bool: return t.state() != MovementState.VAULT, 60)
	t.check("leaves with some speed over the edge", t.player.velocity.z < -2.0, t.player.velocity.z)
	await _setup(1.0, 3.5)
	t.player.velocity = Vector3(0.0, 4.0, -13.0)
	motor.on_floor = false
	motor.time_since_floor = INF
	t.input.move = TestRunner.NORTH
	t.input.jump = true
	var vaulted: bool = await t.step_until(func() -> bool: return t.state() == MovementState.VAULT, 30)
	if vaulted:
		await t.step_until(func() -> bool: return t.state() != MovementState.VAULT, 60)
	t.check("a fast approach keeps its speed", vaulted and t.speed() > 11.0, t.speed())


func _test_no_jump_afterwards() -> void:
	await _setup(1.2)
	t.input.move = TestRunner.NORTH
	t.input.jump = true
	await t.step(10)
	t.input.move = Vector2.ZERO
	await t.step(50)
	t.check("holding on does not jump again at the top", motor.on_floor and absf(t.player.position.y - 1.2) < 0.05, t.player.position.y)


func _test_wall_jump_unaffected() -> void:
	await _setup(8.0)
	await t.place(SPOT + Vector3(0.0, 3.0, 0.0), false)
	t.input.move = TestRunner.NORTH
	await t.step_until(func() -> bool: return t.state() == MovementState.WALL_SLIDE, 30)
	t.input.jump = true
	await t.step(2)
	t.check("away from ledges, walls are jumped off", t.state() == MovementState.AIRBORNE and t.player.velocity.z > 4.0, [t.state(), t.player.velocity])


func _test_no_attack() -> void:
	await _setup(1.2)
	t.input.move = TestRunner.NORTH
	t.input.jump = true
	await t.step(3)
	t.input.attack = true
	await t.step(3)
	t.check("no attacks while vaulting", t.state() == MovementState.VAULT and t.player.combat.current == null, t.state())


func _test_knockback_interrupts() -> void:
	await _setup(1.2)
	t.input.move = TestRunner.NORTH
	t.input.jump = true
	await t.step(5)
	motor.queue_impulse(Vector3(0.0, 4.0, 12.0))
	await t.step(4)
	t.check("a push ends the vault, even while holding on", t.state() == MovementState.AIRBORNE and motor.vault == null, t.state())


func _test_hands_latch() -> void:
	await _setup(1.4)
	t.input.move = TestRunner.NORTH
	t.input.jump = true
	await t.step(12)
	var ledge: Ledge = motor.vault
	t.check("still vaulting", ledge != null, t.state())
	if ledge != null:
		for name: String in ["HandRight", "HandLeft"]:
			var hand: FloatingHand = t.player.get_node(name) as FloatingHand
			var distance: float = hand.global_position.distance_to(ledge.edge)
			t.check("%s grips the edge" % name, distance < 0.55, distance)
	_clear()
	t.input.release_all()
	await t.step(2)


# --- Helpers ---

## Puts the player in front of a block of the given height, with its face [param distance] away.
func _setup(height: float, distance: float = 0.65) -> void:
	_clear()
	if height > 0.0:
		_add(Vector3(6.0, height, 4.0), SPOT + Vector3(0.0, 0.0, -distance - 2.0))
	await t.place(SPOT)


func _add(size: Vector3, where: Vector3) -> void:
	var block: BlockoutBox = BlockoutBox.new()
	block.size = size
	# Blocks stand on the ground, which is at 0.
	block.position = where - Vector3(0.0, SPOT.y, 0.0)
	t.player.get_parent().add_child(block)
	_blocks.append(block)


func _clear() -> void:
	for block: Node in _blocks:
		block.get_parent().remove_child(block)
		block.queue_free()
	_blocks.clear()


func _find() -> Ledge:
	return LedgeSensor.find(t.player, t.config, TestRunner.NORTH)

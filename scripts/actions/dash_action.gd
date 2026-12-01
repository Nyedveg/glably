class_name DashAction
extends ClassAction
## Press the same movement key twice to dash that way. Presses made in casting mode never count. Only
## one dash in the air: touching the ground, a wall slide or a vault gives it back. Longer and cheaper
## from level 10; from level 20 a dash goes through the enemies it meets and hurts each once.

## Longest time between the two presses.
@export var double_tap_time: float = 0.25
@export var speed: float = 20.0
@export var duration: float = 0.18
## Speed after the dash. A faster entry speed is kept instead.
@export var exit_speed: float = 11.0

@export_group("Upgrades")
## Gloop for a dash from the first upgrade on.
@export var cheap_cost: float = 10.0
## Seconds a dash lasts from the first upgrade on: further at the same speed.
@export var long_duration: float = 0.26
## From the second upgrade on: damage to each enemy a dash passes, plus per point of each attribute.
@export var pass_damage: float = 12.0
@export var pass_scaling: AttributeValues
## How far around the body, and ahead of it, enemies are passed.
@export var pass_radius: float = 1.0

var _last_action: StringName = &""
var _last_time: float = -INF
## A dash was made since the body last stood on something.
var _air_used: bool = false
## What the dash going on has passed, each hurt once and gone through.
var _passed: Array[Node3D] = []
var _was_dashing: bool = false


func step(frame: InputFrame, _delta: float) -> void:
	_pass_through()
	if _is_grounded():
		_air_used = false
	if frame.is_casting:
		reset()
		return
	for record: InputRecord in player.input_buffer.get_history(0.0):
		if record.pressed and not record.casting and not record.consumed and record.action in InputActions.DIRECTION_OF:
			_on_press(record, frame)


## Forgets the first half of a double tap.
func reset() -> void:
	_last_action = &""
	_last_time = -INF


func _on_press(record: InputRecord, frame: InputFrame) -> void:
	var is_double: bool = (record.action == _last_action
		and record.time - _last_time <= double_tap_time + 0.0001)
	if not is_double:
		_last_action = record.action
		_last_time = record.time
		return
	reset()
	var in_air: bool = not _is_grounded()
	if in_air and _air_used:
		return
	if pay(cheap_cost if upgrades() >= 1 else gloop_cost):
		_air_used = in_air
		var direction: Vector2 = frame.view_to_world(InputActions.DIRECTION_OF[record.action])
		var lasts: float = long_duration if upgrades() >= 1 else duration
		player.movement.motor.request_dash(direction, speed * strength(), lasts, exit_speed * strength())
		# Before the body moves this tick, or an enemy it touches already would stop the dash.
		_was_dashing = true
		_pass(Vector3(direction.x, 0.0, direction.y))


func leave() -> void:
	_end_pass()


## While a dash lasts, from the second upgrade on: hurts each enemy it meets once, and lets the body
## through those that would stop it (dummies and pots stand on the world's layer).
func _pass_through() -> void:
	var is_dashing: bool = player.movement.current == MovementState.DASH
	if not is_dashing:
		if _was_dashing:
			_end_pass()
		_was_dashing = false
		return
	_was_dashing = true
	var velocity: Vector3 = player.movement.motor.body.velocity
	_pass(Vector3(velocity.x, 0.0, velocity.z).normalized())


## From the second upgrade on: hurts each enemy around and ahead of the body in [param direction] once,
## and lets the body through it.
func _pass(direction: Vector3) -> void:
	if upgrades() < 2:
		return
	var ahead: Vector3 = direction * pass_radius
	var origin: Vector3 = player.global_position + Vector3.UP * CombatController.CENTER_HEIGHT
	var amount: float = pass_damage + (pass_scaling.dot(player.attributes.total) if pass_scaling != null else 0.0)
	for victim: Node3D in HitQuery.find(player.get_world_3d(), origin + ahead, pass_radius, origin, [player.get_rid()]):
		if victim in _passed:
			continue
		_passed.append(victim)
		if victim is PhysicsBody3D:
			player.add_collision_exception_with(victim)
		var critical: float = player.combat.roll_critical()
		Stats.find_in(victim).take_hit(Hit.make(amount * critical, DamageType.Kind.PHYSICAL, origin, player, critical > 1.0))


func _end_pass() -> void:
	for victim: Node3D in _passed:
		if is_instance_valid(victim) and victim is PhysicsBody3D:
			player.remove_collision_exception_with(victim)
	_passed.clear()


func _is_grounded() -> bool:
	return player.movement.motor.on_floor or player.movement.current in [MovementState.WALL_SLIDE, MovementState.VAULT]

class_name MovementMotor
extends RefCounted
## Physics helpers and sensors shared by all movement states.
##
## On the floor, [member CharacterBody3D.velocity] is kept horizontal: its direction is the
## heading and its length is the speed [i]along the surface[/i]. Godot drops vertical velocity
## on the floor every tick, so storing it this way is what preserves slide momentum.
## [method surface_velocity] converts it to a real 3D velocity.

signal jumped
signal wall_jumped(normal: Vector3)
## There was not enough gloop for a wall jump.
signal wall_jump_failed
signal landed(impact_speed: float)
signal dashed(direction: Vector2)
signal vault_started(ledge: Ledge)

## Room kept above a step and below the body.
const STEP_CLEARANCE: float = 0.02

var body: CharacterBody3D
var config: MovementConfig
var buffer: InputBuffer
var stats: Stats
var crouch: CrouchCollider
var wall: WallSensor = WallSensor.new()

var frame: InputFrame = InputFrame.new()
var delta: float = 0.0

## Direction the blob looks at on the world XZ plane: the frame's aim.
var facing: Vector2 = InputFrame.DEFAULT_AIM
## Bonus to walking and crouching speed.
var speed_multiplier: float = 1.0
## Bonus to the height of jumps and wall jumps.
var jump_multiplier: float = 1.0
## Gravity while falling and the highest fall speed, relative to normal. Below 1 floats.
var fall_multiplier: float = 1.0
## Factor for the friction of slides. Set by class actions.
var slide_friction: float = 1.0
## Jumps out of slides lose no speed. Set by class actions.
var keeps_slide_jumps: bool = false
var time_since_slide: float = INF
## Share of the cost of wall jumps that is paid.
var wall_jump_price: float = 1.0
## Wall jumps since the floor was last touched. Each costs one more time the price than the one before:
## the first once, the second twice, the third three times.
var wall_jumps: int = 0
## Set by class actions. Takes the height of a jump from the floor and returns the one to use.
var jump_boost: Callable = Callable()
## Set by class actions. Returns the height of a jump in the air, or 0 for none.
var air_jump: Callable = Callable()
var on_floor: bool = false
var floor_normal: Vector3 = Vector3.UP
var time_since_floor: float = INF
var wall_slide_time_left: float = 0.0
## Velocity just before the last move, i.e. before any landing removed the fall speed.
var pre_move_velocity: Vector3 = Vector3.ZERO
var dash_time_left: float = 0.0
## The ledge being vaulted, or null.
var vault: Ledge
## 0 at the start of a vault, 1 at the end.
var vault_progress: float = 0.0
## Seconds the body is still held up in the air by melee attacks, see [method note_air_attack].
var air_float_left: float = 0.0

var _vault_start: Vector3 = Vector3.ZERO
## The first melee attack of this airtime, or an impulse, used up the float of a first attack.
var _air_attack_used: bool = false
var _vault_exit_speed: float = 0.0
var _impulse: Vector3 = Vector3.ZERO
var _dash_requested: bool = false
var _dash_blocked: bool = false
var _dash_direction: Vector2 = Vector2.ZERO
var _dash_speed: float = 0.0
var _dash_exit_speed: float = 0.0
var _control_lock_left: float = 0.0
var _jump_cut_available: bool = false
## Horizontal direction out of a slope that is too steep to stand on, or zero.
var _steep_push: Vector2 = Vector2.ZERO


func _init(p_body: CharacterBody3D, collider: CollisionShape3D, p_config: MovementConfig, p_buffer: InputBuffer, p_stats: Stats) -> void:
	body = p_body
	config = p_config
	buffer = p_buffer
	stats = p_stats
	crouch = CrouchCollider.new(body, collider, config)
	reset()


## Forgets all momentum and contacts, e.g. after a teleport.
func reset() -> void:
	body.velocity = Vector3.ZERO
	pre_move_velocity = Vector3.ZERO
	on_floor = false
	floor_normal = Vector3.UP
	time_since_floor = INF
	time_since_slide = INF
	wall_slide_time_left = config.wall_slide_max_time
	wall_jumps = 0
	wall.reset()
	dash_time_left = 0.0
	vault = null
	_impulse = Vector3.ZERO
	_dash_requested = false
	_control_lock_left = 0.0
	_jump_cut_available = false
	_steep_push = Vector2.ZERO
	air_float_left = 0.0
	_air_attack_used = false


## Prepares a tick. Must run before any state logic.
func begin_tick(p_frame: InputFrame, p_delta: float) -> void:
	frame = p_frame
	delta = p_delta
	facing = frame.aim
	_control_lock_left = maxf(_control_lock_left - delta, 0.0)
	air_float_left = maxf(air_float_left - delta, 0.0)
	time_since_slide += delta
	body.floor_max_angle = deg_to_rad(config.floor_max_angle)
	body.floor_snap_length = config.floor_snap_length
	body.floor_constant_speed = true
	crouch.set_wanted(frame.is_held(InputActions.CROUCH) or (vault != null and vault.needs_crouch))


# --- Queries ---

## Walking speed including bonuses.
func walk_speed() -> float:
	return config.walk_speed * speed_multiplier


## Horizontal velocity on the world XZ plane.
func horizontal_velocity() -> Vector2:
	return Vector2(body.velocity.x, body.velocity.z)


## Angle of the current floor in degrees.
func floor_angle() -> float:
	return rad_to_deg(floor_normal.angle_to(Vector3.UP)) if on_floor else 0.0


## Returns true if the floor is steep enough to slide on.
func is_on_slide_slope() -> bool:
	return on_floor and floor_angle() >= config.slide_min_angle


## Returns true if crouching here starts a slide: on a slope, or fast enough anywhere.
func can_start_slide() -> bool:
	return is_on_slide_slope() or (on_floor and horizontal_velocity().length() >= slide_entry_speed())


## Speed that starts a slide on any floor. Stays the same distance above the walking speed.
func slide_entry_speed() -> float:
	return config.slide_entry_speed - config.walk_speed + walk_speed()


## Returns true if a buffered jump press is waiting.
func has_jump_press() -> bool:
	return buffer.has_press(InputActions.JUMP, config.jump_buffer_time)


## Floor velocity as a real 3D velocity along the surface.
func surface_velocity() -> Vector3:
	var flat: Vector3 = Vector3(body.velocity.x, 0.0, body.velocity.z)
	if flat.is_zero_approx():
		return Vector3.ZERO
	var direction: Vector3 = flat.normalized()
	direction.y = -(direction.x * floor_normal.x + direction.z * floor_normal.z) / floor_normal.y
	return direction.normalized() * flat.length()


## Returns true if a wall slide may start or continue.
func can_wall_slide() -> bool:
	if on_floor or body.velocity.y > 0.0 or wall_slide_time_left <= 0.0 or not wall.is_touching():
		return false
	# Touching is enough. Only pushing or moving away lets go.
	var away: Vector2 = Vector2(wall.normal.x, wall.normal.z)
	return frame.move.dot(away) < config.wall_release_threshold and horizontal_velocity().dot(away) < 1.0


# --- Jumping ---

## Jumps from the floor (or within coyote time) if a press is buffered.
func try_floor_jump() -> bool:
	if not on_floor and time_since_floor > config.coyote_time:
		return false
	if not buffer.consume_press(InputActions.JUMP, config.jump_buffer_time):
		return false
	var normal_height: float = config.jump_height * jump_multiplier
	var height: float = normal_height
	if jump_boost.is_valid():
		height = jump_boost.call(normal_height)
	_lose_slide_speed()
	_leave_floor(config.launch_speed(height))
	if height > normal_height:
		# Charged jumps are not cut short.
		_jump_cut_available = false
	jumped.emit()
	return true


## Jumps in the air if a class action allows it. Only a press of this very tick counts.
func try_air_jump() -> bool:
	if on_floor or not air_jump.is_valid() or not buffer.has_press(InputActions.JUMP, 0.0):
		return false
	var height: float = air_jump.call()
	if height <= 0.0:
		return false
	buffer.consume_press(InputActions.JUMP, 0.0)
	# Adds its full height, however fast the body is rising already.
	_leave_floor(Vector2(maxf(body.velocity.y, 0.0), config.launch_speed(height)).length())
	jumped.emit()
	return true


## Jumps up and away from a wall (or within wall coyote time) if a press is buffered.
func try_wall_jump() -> bool:
	if on_floor or wall.time_since_contact > config.wall_coyote_time:
		return false
	if not buffer.has_press(InputActions.JUMP, config.jump_buffer_time):
		return false
	if not stats.spend_gloop(wall_jump_cost()):
		if frame.is_pressed(InputActions.JUMP):
			wall_jump_failed.emit()
		return false
	buffer.consume_press(InputActions.JUMP, config.jump_buffer_time)
	var normal: Vector3 = wall.normal
	var along_wall: Vector3 = Vector3(body.velocity.x, 0.0, body.velocity.z).slide(normal)
	body.velocity = along_wall + normal * config.wall_jump_push
	_leave_floor(config.launch_speed(config.wall_jump_height * jump_multiplier))
	wall_slide_time_left = config.wall_slide_max_time
	wall_jumps += 1
	_control_lock_left = config.wall_jump_lock_time
	wall.release(config.wall_jump_lock_time)
	wall_jumped.emit(normal)
	return true


## Gloop the next wall jump costs.
func wall_jump_cost() -> float:
	return config.wall_jump_cost * wall_jump_price * (wall_jumps + 1)


## Cuts the jump short once if the button is no longer held.
func apply_jump_cut() -> void:
	if body.velocity.y <= 0.0:
		_jump_cut_available = false
	elif _jump_cut_available and not frame.is_held(InputActions.JUMP):
		body.velocity.y *= config.jump_cut_multiplier
		_jump_cut_available = false


# --- Dashing ---

## Asks for a dash along [param direction] (world XZ). It starts with the next state update.
func request_dash(direction: Vector2, speed: float, duration: float, exit_speed: float) -> void:
	# Chained dashes must not turn the dash speed itself into momentum.
	var entry_speed: float = _dash_exit_speed if dash_time_left > 0.0 else horizontal_velocity().length()
	_dash_requested = true
	_dash_blocked = false
	_dash_direction = direction.normalized()
	_dash_speed = maxf(speed, entry_speed)
	_dash_exit_speed = maxf(exit_speed, entry_speed)
	dash_time_left = duration


## Returns true once per requested dash. Used by the state machine.
func consume_dash_request() -> bool:
	if not _dash_requested:
		return false
	_dash_requested = false
	_jump_cut_available = false
	dashed.emit(_dash_direction)
	return true


## Sets the dash velocity. Vertical speed is zero, so a dash in the air stays level.
func apply_dash_velocity() -> void:
	_set_horizontal(_dash_direction * _dash_speed)
	body.velocity.y = 0.0


## Ends the dash early if something in the way took most of the speed.
func check_dash_blocked() -> void:
	if horizontal_velocity().dot(_dash_direction) < _dash_speed * 0.5:
		_dash_blocked = true
		dash_time_left = 0.0


## Leaves the dash with its exit speed, or with what a wall left of it.
func end_dash() -> void:
	dash_time_left = 0.0
	if not _dash_blocked:
		_set_horizontal(_dash_direction * _dash_exit_speed)


# --- Floating on attacks ---

## A melee attack starts. The first of each airtime holds the body up for
## [member MovementConfig.air_attack_float]. Landing gives it back.
func note_air_attack() -> void:
	if on_floor or _air_attack_used:
		return
	_air_attack_used = true
	air_float_left = maxf(air_float_left, config.air_attack_float)


## A melee hit landed: in the air, it holds the body up for [member MovementConfig.air_hit_float].
func note_air_hit() -> void:
	if not on_floor:
		air_float_left = maxf(air_float_left, config.air_hit_float)


## Returns true while attacks hold the body up.
func is_floating() -> bool:
	return air_float_left > 0.0


# --- Vaulting ---

## Starts a vault if jump is held and there is a ledge in reach, in the direction of movement
## or else of the view.
func try_vault() -> bool:
	# Not right after a wall jump, or it would end on the wall it started from.
	if on_floor or _control_lock_left > 0.0 or not frame.is_held(InputActions.JUMP):
		return false
	var direction: Vector2 = frame.move if frame.move.length() > 0.1 else frame.aim
	var ledge: Ledge = LedgeSensor.find(body, config, direction)
	if ledge == null:
		return false
	# The press must not turn into a jump afterwards.
	buffer.consume_press(InputActions.JUMP, config.jump_buffer_time)
	var over: Vector2 = -Vector2(ledge.normal.x, ledge.normal.z)
	_vault_exit_speed = maxf(config.vault_exit_speed, horizontal_velocity().dot(over))
	_vault_start = body.global_position
	vault = ledge
	vault_progress = 0.0
	dash_time_left = 0.0
	_jump_cut_available = false
	wall.reset()
	if ledge.needs_crouch:
		crouch.force()
	vault_started.emit(ledge)
	return true


## Moves the body along the vault: first up, then over the edge.
func advance_vault() -> void:
	vault_progress = minf(vault_progress + delta / maxf(config.vault_time, 0.01), 1.0)
	body.velocity = Vector3.ZERO
	var rise: float = smoothstep(0.0, 0.65, vault_progress)
	var cross: float = smoothstep(0.45, 1.0, vault_progress)
	var position: Vector3 = _vault_start.lerp(vault.target, cross)
	position.y = lerpf(_vault_start.y, vault.target.y, rise)
	body.global_position = position


## Lets go at the top with some speed over the edge.
func finish_vault() -> void:
	body.global_position = vault.target
	body.velocity = -vault.normal * _vault_exit_speed
	wall_slide_time_left = config.wall_slide_max_time
	vault = null


# --- Impulses ---

## Adds velocity from outside, e.g. an explosion. Applied at the start of the next tick.
func queue_impulse(velocity: Vector3) -> void:
	_impulse += velocity


## Applies queued impulses. Returns true if the body was thrown into the air by them.
func apply_impulse() -> bool:
	if _impulse.is_zero_approx():
		return false
	body.velocity = (surface_velocity() if on_floor else body.velocity) + _impulse
	_impulse = Vector3.ZERO
	on_floor = false
	time_since_floor = INF
	dash_time_left = 0.0
	vault = null
	_dash_requested = false
	_jump_cut_available = false
	# Thrown: no floating on attacks until the next hit lands, so the throw keeps all its strength.
	air_float_left = 0.0
	_air_attack_used = true
	# Thrown: little control for a moment, and no grabbing the same ledge again at once.
	_control_lock_left = maxf(_control_lock_left, config.push_lock_time)
	return true


# --- Forces ---

## Accelerates toward the input on the floor.
func accelerate_ground(max_speed: float) -> void:
	var velocity: Vector2 = horizontal_velocity()
	var rate: float = config.ground_acceleration
	if frame.move.is_zero_approx():
		rate = config.casting_deceleration if frame.is_casting else config.ground_deceleration
	elif velocity.length() > max_speed + 0.1:
		rate = config.overspeed_deceleration
	_set_horizontal(velocity.move_toward(frame.move * max_speed, rate * delta))


## Steers in the air. Up to walk speed this accelerates toward the input. Above it, the
## velocity is turned but keeps its length, unless the input points against it.
func accelerate_air() -> void:
	var velocity: Vector2 = horizontal_velocity()
	var wish: Vector2 = _without_steep_component(frame.move)
	var control: float = config.wall_jump_air_control if _control_lock_left > 0.0 else 1.0
	var step: float = config.air_acceleration * control * delta
	if wish.is_zero_approx():
		velocity = velocity.move_toward(Vector2.ZERO, config.air_drag * delta)
	elif velocity.length() <= walk_speed() + 0.01 or velocity.dot(wish) < -0.3 * velocity.length() * wish.length():
		velocity = velocity.move_toward(wish * walk_speed(), step)
	else:
		var turn: float = step * wish.length() / velocity.length()
		velocity = velocity.rotated(clampf(velocity.angle_to(wish), -turn, turn))
	_set_horizontal(_without_steep_component(velocity))


## Applies gravity for [param seconds]. Call with half a tick before and after [method move]
## so that jump heights match the config exactly.
## While attacks hold the body up, falling is slowed like [member fall_multiplier] does, the lower of
## the two winning; rising is not.
func apply_gravity(seconds: float) -> void:
	var fall: float = fall_multiplier
	var fastest: float = config.max_fall_speed * fall_multiplier
	if is_floating():
		fall = minf(fall, config.float_gravity_scale)
		fastest = minf(fastest, config.float_max_fall_speed)
	var multiplier: float = config.fall_gravity_multiplier * fall if body.velocity.y < 0.0 else 1.0
	body.velocity.y = maxf(body.velocity.y - config.gravity * multiplier * seconds, -fastest)


## Moves the body and refreshes all sensors.
func move() -> void:
	pre_move_velocity = body.velocity
	var was_on_floor: bool = on_floor
	var start: Vector3 = body.global_position
	body.move_and_slide()
	_push_physics_objects()
	if was_on_floor and pre_move_velocity.y <= 0.0:
		_step_up(start)
	on_floor = body.is_on_floor()
	if on_floor:
		floor_normal = body.get_floor_normal()
		time_since_floor = 0.0
		wall_slide_time_left = config.wall_slide_max_time
		wall_jumps = 0
		wall.reset()
		_steep_push = Vector2.ZERO
		air_float_left = 0.0
		_air_attack_used = false
		if not was_on_floor:
			_jump_cut_available = false
			landed.emit(maxf(-pre_move_velocity.y, 0.0))
	else:
		time_since_floor += delta
		wall.update(body, config, frame.move, delta)
		_steep_push = _find_steep_push()


## Walks up a step too low to vault onto, without a jump. When a steep face no higher than
## [member MovementConfig.step_height] stopped the body on the floor, the rest of the way is gone
## again from as high as a step goes, far enough to come down on the top and not on its edge, and the
## body is put down there with the speed it had. Walls, gaps and physics objects are no steps.
func _step_up(start: Vector3) -> void:
	var wanted: Vector3 = Vector3(pre_move_velocity.x, 0.0, pre_move_velocity.z) * delta
	if wanted.length() < 0.001:
		return
	var direction: Vector3 = wanted.normalized()
	var gone: Vector3 = body.global_position - start
	var left: float = wanted.length() - Vector3(gone.x, 0.0, gone.z).dot(direction)
	var edge: float = _step_edge(direction)
	if left < 0.001 or edge < 0.0:
		return
	var at: Transform3D = body.global_transform
	var lift: Vector3 = Vector3.UP * (config.step_height + STEP_CLEARANCE)
	var forward: Vector3 = direction * maxf(left, edge - config.collider_radius * 0.6)
	if body.test_move(at, lift) or body.test_move(at.translated(lift), forward):
		return
	var ahead: Transform3D = at.translated(lift + forward)
	var landing: KinematicCollision3D = KinematicCollision3D.new()
	if not body.test_move(ahead, -lift, landing) or landing.get_collider() is RigidBody3D:
		return
	if landing.get_normal().angle_to(Vector3.UP) > deg_to_rad(config.floor_max_angle):
		return
	var top: Vector3 = ahead.origin + landing.get_travel()
	if top.y > at.origin.y + STEP_CLEARANCE:
		body.global_position = top
		body.velocity = Vector3(pre_move_velocity.x, 0.0, pre_move_velocity.z)


## How far ahead the face of a step is that the last move ran into, or -1 if it ran into none.
func _step_edge(direction: Vector3) -> float:
	var steepest_floor: float = deg_to_rad(config.floor_max_angle)
	for i: int in body.get_slide_collision_count():
		var collision: KinematicCollision3D = body.get_slide_collision(i)
		if collision.get_collider() is RigidBody3D:
			continue
		for j: int in collision.get_collision_count():
			var normal: Vector3 = collision.get_normal(j)
			var height: float = collision.get_position(j).y - body.global_position.y
			if normal.angle_to(Vector3.UP) > steepest_floor and normal.dot(direction) < -0.3 and height > STEP_CLEARANCE and height <= config.step_height:
				return maxf((collision.get_position(j) - body.global_position).dot(direction), 0.0)
	return -1.0


## Replaces the floor velocity, keeping it in the heading-and-speed form.
func set_surface_velocity(velocity: Vector3) -> void:
	var heading: Vector2 = Vector2(velocity.x, velocity.z)
	_set_horizontal(heading.normalized() * velocity.length())
	body.velocity.y = 0.0


## Jumping out of a slide costs some of the speed that walking does not reach.
func _lose_slide_speed() -> void:
	var velocity: Vector2 = horizontal_velocity()
	var excess: float = velocity.length() - walk_speed()
	if keeps_slide_jumps or time_since_slide > config.slide_jump_window or excess <= 0.0:
		return
	_set_horizontal(velocity.normalized() * (walk_speed() + excess * config.slide_jump_keep))


func _leave_floor(upward_speed: float) -> void:
	body.velocity.y = upward_speed
	on_floor = false
	time_since_floor = INF
	_jump_cut_available = true


## Walking into physics objects nudges them.
func _push_physics_objects() -> void:
	for i: int in body.get_slide_collision_count():
		var collision: KinematicCollision3D = body.get_slide_collision(i)
		var rigid: RigidBody3D = collision.get_collider() as RigidBody3D
		if rigid == null:
			continue
		var direction: Vector3 = -collision.get_normal()
		direction.y = 0.0
		var missing_speed: float = (pre_move_velocity - rigid.linear_velocity).dot(direction)
		if missing_speed > 0.0:
			rigid.apply_central_impulse(direction * missing_speed * rigid.mass * config.push_strength)


func _set_horizontal(velocity: Vector2) -> void:
	body.velocity.x = velocity.x
	body.velocity.z = velocity.y


func _without_steep_component(vector: Vector2) -> Vector2:
	if _steep_push.is_zero_approx():
		return vector
	return vector - _steep_push * minf(vector.dot(_steep_push), 0.0)


func _find_steep_push() -> Vector2:
	var steepest_wall: float = sin(deg_to_rad(config.wall_max_tilt))
	for i: int in body.get_slide_collision_count():
		var collision: KinematicCollision3D = body.get_slide_collision(i)
		for j: int in collision.get_collision_count():
			var normal: Vector3 = collision.get_normal(j)
			var is_too_steep: bool = normal.angle_to(Vector3.UP) > deg_to_rad(config.floor_max_angle)
			if normal.y > steepest_wall and is_too_steep:
				return Vector2(normal.x, normal.z).normalized()
	return Vector2.ZERO

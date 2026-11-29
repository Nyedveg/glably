class_name SlideState
extends MovementState
## Crouch slide: gravity along the slope, low friction, limited steering.


func enter(motor: MovementMotor, previous: StringName) -> void:
	if previous != AIRBORNE and previous != WALL_SLIDE:
		return
	# Turn part of the fall into speed along the slope.
	var landing: Vector3 = motor.pre_move_velocity.slide(motor.floor_normal)
	motor.set_surface_velocity(motor.surface_velocity().lerp(landing, motor.config.slide_landing_transfer))


func next_state(motor: MovementMotor) -> StringName:
	if motor.try_floor_jump():
		return AIRBORNE
	if not motor.on_floor:
		motor.body.velocity = motor.surface_velocity()
		return AIRBORNE
	if not motor.frame.is_held(InputActions.CROUCH):
		return grounded_state(motor)
	var is_spent: bool = motor.horizontal_velocity().length() < motor.config.slide_min_speed
	return CROUCH if is_spent and not motor.is_on_slide_slope() else SLIDE


func update(motor: MovementMotor) -> void:
	var config: MovementConfig = motor.config
	motor.time_since_slide = 0.0
	var velocity: Vector3 = motor.surface_velocity()
	var friction: float = config.slide_flat_friction
	if motor.is_on_slide_slope():
		friction = config.slide_slope_friction
	var slope_gravity: Vector3 = (Vector3.DOWN * config.gravity).slide(motor.floor_normal)
	velocity += slope_gravity * config.slide_gravity_scale * motor.delta
	velocity = velocity.move_toward(Vector3.ZERO, friction * motor.slide_friction * motor.delta)
	motor.set_surface_velocity(velocity.limit_length(config.slide_max_speed))
	_steer(motor)
	motor.move()


## Rotates the heading by the sideways part of the input. Never changes the speed.
func _steer(motor: MovementMotor) -> void:
	var velocity: Vector2 = motor.horizontal_velocity()
	if velocity.is_zero_approx():
		return
	var heading: Vector2 = velocity.normalized()
	var sideways: float = heading.cross(motor.frame.move)
	velocity = velocity.rotated(sideways * deg_to_rad(motor.config.slide_steer_rate) * motor.delta)
	motor.body.velocity = Vector3(velocity.x, 0.0, velocity.y)

class_name WallSlideState
extends MovementState
## Slow fall along a wall.


func next_state(motor: MovementMotor) -> StringName:
	if motor.on_floor:
		return grounded_state(motor)
	if motor.try_vault():
		return VAULT
	if motor.try_wall_jump():
		return AIRBORNE
	return WALL_SLIDE if motor.can_wall_slide() else AIRBORNE


func update(motor: MovementMotor) -> void:
	var config: MovementConfig = motor.config
	motor.wall_slide_time_left -= motor.delta
	motor.accelerate_air()
	motor.apply_gravity(motor.delta)
	if motor.body.velocity.y < -config.wall_slide_speed:
		var braked: float = motor.body.velocity.y + (config.wall_slide_braking + config.gravity * config.fall_gravity_multiplier) * motor.delta
		motor.body.velocity.y = minf(braked, -config.wall_slide_speed)
	motor.move()

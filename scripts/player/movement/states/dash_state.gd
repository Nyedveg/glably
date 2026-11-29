class_name DashState
extends MovementState
## Short burst in a straight line, without gravity. Started by [method MovementMotor.request_dash].


func next_state(motor: MovementMotor) -> StringName:
	var is_over: bool = motor.dash_time_left <= 0.0
	var jumps: bool = motor.on_floor and motor.has_jump_press()
	if not is_over and not jumps:
		return DASH
	motor.end_dash()
	if motor.try_floor_jump() or not motor.on_floor:
		return AIRBORNE
	return grounded_state(motor)


func update(motor: MovementMotor) -> void:
	motor.dash_time_left -= motor.delta
	motor.apply_dash_velocity()
	motor.move()
	motor.check_dash_blocked()

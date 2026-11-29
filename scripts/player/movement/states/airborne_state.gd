class_name AirborneState
extends MovementState
## Jumping and falling.


func next_state(motor: MovementMotor) -> StringName:
	if motor.on_floor:
		return grounded_state(motor)
	if motor.try_vault():
		return VAULT
	if motor.try_floor_jump() or motor.try_wall_jump() or motor.try_air_jump():
		return AIRBORNE
	return WALL_SLIDE if motor.can_wall_slide() else AIRBORNE


func update(motor: MovementMotor) -> void:
	motor.apply_jump_cut()
	motor.accelerate_air()
	motor.apply_gravity(motor.delta * 0.5)
	motor.move()
	if not motor.on_floor:
		motor.apply_gravity(motor.delta * 0.5)

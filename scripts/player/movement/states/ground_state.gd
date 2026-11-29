class_name GroundState
extends MovementState
## Idle, walk and crouch: the same movement with a different top speed.

var _is_crouch: bool


func _init(is_crouch: bool) -> void:
	_is_crouch = is_crouch


func next_state(motor: MovementMotor) -> StringName:
	if motor.try_floor_jump() or not motor.on_floor:
		return AIRBORNE
	return grounded_state(motor)


func update(motor: MovementMotor) -> void:
	motor.accelerate_ground(motor.config.crouch_speed * motor.speed_multiplier if _is_crouch else motor.walk_speed())
	motor.body.velocity.y = 0.0
	motor.move()

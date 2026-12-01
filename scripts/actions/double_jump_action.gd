class_name DoubleJumpAction
extends ClassAction
## Jump once more in the air, and once more for each upgrade (see [method ClassAction.upgrades]): a
## triple jump at level 10, a quadruple one at 20, each paid. Touching the ground, a wall slide or a
## vault gives them back. Ledges and walls are tried first.

## How much higher the second jump reaches.
@export var height: float = 2.0

## Jumps made in the air since the body last stood on something.
var _used: int = 0


func enter(new_runner: ClassActionRunner) -> void:
	super(new_runner)
	player.movement.motor.air_jump = _take_jump


func leave() -> void:
	player.movement.motor.air_jump = Callable()


func step(_frame: InputFrame, _delta: float) -> void:
	if player.movement.motor.on_floor or player.movement.current in [MovementState.WALL_SLIDE, MovementState.VAULT]:
		_used = 0


func reset() -> void:
	_used = 0


## Asked by the motor for the height of a jump in the air. 0 for none.
func _take_jump() -> float:
	if _used > upgrades() or _lands_soon() or not pay(gloop_cost):
		return 0.0
	_used += 1
	return height * strength()


## A press just before landing is kept for a normal jump.
func _lands_soon() -> bool:
	var motor: MovementMotor = player.movement.motor
	if motor.body.velocity.y >= 0.0:
		return false
	var fall: Vector3 = Vector3(0.0, motor.body.velocity.y * motor.config.jump_buffer_time, 0.0)
	return motor.body.test_move(motor.body.global_transform, fall)

class_name ChargedJumpAction
extends ClassAction
## Crouching on the ground charges, and the next jump goes higher. Standing up or sliding loses
## the charge for free. Without enough gloop the jump uses what there is.

@export var charge_time: float = 1.0
## Height of a fully charged jump, relative to a normal one.
@export var height_factor: float = 3.0

var _charge: float = 0.0


func enter(new_runner: ClassActionRunner) -> void:
	super(new_runner)
	player.movement.motor.jump_boost = _boost


func leave() -> void:
	player.movement.motor.jump_boost = Callable()


func step(frame: InputFrame, delta: float) -> void:
	var can_charge: bool = (player.movement.current == MovementState.CROUCH and player.movement.motor.on_floor
		and frame.is_held(InputActions.CROUCH) and not frame.is_casting)
	_charge = minf(_charge + delta / maxf(charge_time, 0.01), 1.0) if can_charge else 0.0


func reset() -> void:
	_charge = 0.0


func charge() -> float:
	return _charge


## Asked by the motor for the height of a jump from the ground.
func _boost(height: float) -> float:
	var share: float = minf(_charge, player.stats.gloop / maxf(gloop_cost, 0.01))
	var was_charged: bool = _charge > 0.0
	_charge = 0.0
	if share <= 0.0:
		if was_charged:
			runner.failed.emit()
		return height
	pay(gloop_cost * share)
	return height * (1.0 + (height_factor - 1.0) * share * strength())

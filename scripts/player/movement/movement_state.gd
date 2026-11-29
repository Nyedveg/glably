class_name MovementState
extends RefCounted
## Base class for movement states. States are stateless; shared data lives in [MovementMotor].
##
## Each tick the machine first asks [method next_state] until it settles, then runs
## [method update] on the resulting state, so no tick is lost on a transition.

const IDLE: StringName = &"idle"
const WALK: StringName = &"walk"
const AIRBORNE: StringName = &"airborne"
const CROUCH: StringName = &"crouch"
const SLIDE: StringName = &"slide"
const WALL_SLIDE: StringName = &"wall_slide"
const DASH: StringName = &"dash"
const VAULT: StringName = &"vault"


## Called when the state becomes active.
func enter(_motor: MovementMotor, _previous: StringName) -> void:
	pass


## Returns the state that should run this tick. May perform jumps.
func next_state(_motor: MovementMotor) -> StringName:
	return IDLE


## Applies forces and moves the body.
func update(_motor: MovementMotor) -> void:
	pass


## Picks the right state for a body standing on the floor.
static func grounded_state(motor: MovementMotor) -> StringName:
	if motor.crouch.crouched:
		var holds_crouch: bool = motor.frame.is_held(InputActions.CROUCH)
		return SLIDE if holds_crouch and motor.can_start_slide() else CROUCH
	var is_moving: bool = not motor.frame.move.is_zero_approx() or motor.horizontal_velocity().length() > 0.1
	return WALK if is_moving else IDLE

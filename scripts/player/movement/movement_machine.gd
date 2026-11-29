class_name MovementMachine
extends Node
## Runs the movement state machine for the parent [CharacterBody3D].

signal state_changed(previous: StringName, current: StringName)

## Enough for any legal chain, e.g. airborne -> walk -> airborne on a buffered jump.
const MAX_TRANSITIONS_PER_TICK: int = 4

@export var config: MovementConfig
@export var input_buffer: InputBuffer
@export var collider: CollisionShape3D
@export var stats: Stats

var motor: MovementMotor
var current: StringName = MovementState.AIRBORNE

var _states: Dictionary[StringName, MovementState] = {
	MovementState.IDLE: GroundState.new(false),
	MovementState.WALK: GroundState.new(false),
	MovementState.AIRBORNE: AirborneState.new(),
	MovementState.CROUCH: GroundState.new(true),
	MovementState.SLIDE: SlideState.new(),
	MovementState.WALL_SLIDE: WallSlideState.new(),
	MovementState.DASH: DashState.new(),
	MovementState.VAULT: VaultState.new(),
}


func _ready() -> void:
	motor = MovementMotor.new(get_parent() as CharacterBody3D, collider, config, input_buffer, stats)


## Advances the simulation by one tick.
func step(frame: InputFrame, delta: float) -> void:
	motor.begin_tick(frame, delta)
	if motor.apply_impulse():
		_change_state(MovementState.AIRBORNE)
	if motor.consume_dash_request():
		_change_state(MovementState.DASH)
	for i: int in MAX_TRANSITIONS_PER_TICK:
		var next: StringName = _states[current].next_state(motor)
		if next == current:
			break
		_change_state(next)
	_states[current].update(motor)


## Stops all motion and starts over in the air.
func reset() -> void:
	motor.reset()
	if current != MovementState.AIRBORNE:
		_change_state(MovementState.AIRBORNE)


func _change_state(next: StringName) -> void:
	var previous: StringName = current
	current = next
	_states[current].enter(motor, previous)
	state_changed.emit(previous, current)

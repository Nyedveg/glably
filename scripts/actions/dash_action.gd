class_name DashAction
extends ClassAction
## Press the same movement key twice to dash that way. Presses made in casting mode never count. Only
## one dash in the air: touching the ground, a wall slide or a vault gives it back.

## Longest time between the two presses.
@export var double_tap_time: float = 0.25
@export var speed: float = 20.0
@export var duration: float = 0.18
## Speed after the dash. A faster entry speed is kept instead.
@export var exit_speed: float = 11.0

var _last_action: StringName = &""
var _last_time: float = -INF
## A dash was made since the body last stood on something.
var _air_used: bool = false


func step(frame: InputFrame, _delta: float) -> void:
	if _is_grounded():
		_air_used = false
	if frame.is_casting:
		reset()
		return
	for record: InputRecord in player.input_buffer.get_history(0.0):
		if record.pressed and not record.casting and not record.consumed and record.action in InputActions.DIRECTION_OF:
			_on_press(record, frame)


## Forgets the first half of a double tap.
func reset() -> void:
	_last_action = &""
	_last_time = -INF


func _on_press(record: InputRecord, frame: InputFrame) -> void:
	var is_double: bool = (record.action == _last_action
		and record.time - _last_time <= double_tap_time + 0.0001)
	if not is_double:
		_last_action = record.action
		_last_time = record.time
		return
	reset()
	var in_air: bool = not _is_grounded()
	if in_air and _air_used:
		return
	if pay(gloop_cost):
		_air_used = in_air
		var direction: Vector2 = frame.view_to_world(InputActions.DIRECTION_OF[record.action])
		player.movement.motor.request_dash(direction, speed * strength(), duration, exit_speed * strength())


func _is_grounded() -> bool:
	return player.movement.motor.on_floor or player.movement.current in [MovementState.WALL_SLIDE, MovementState.VAULT]

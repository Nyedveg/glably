class_name InputBuffer
extends Node
## Short history of inputs, stamped with simulation time.
##
## Fed with [InputFrame]s by the simulation, not by [Input], so a server rebuilds the same
## history from the same frames. Two readers share it:
## [br]- Movement asks for recent presses ([method consume_press]), e.g. jump buffering.
## It never sees presses made in casting mode.
## [br]- [CastController] (and later combos) read the sequence with [method get_history],
## including direction changes and presses that movement has already consumed.

## Entries older than this many seconds are dropped.
@export_range(0.1, 5.0, 0.1) var history_seconds: float = 1.5

var _records: Array[InputRecord] = []
var _now: float = 0.0
var _previous_held: int = 0
var _previous_direction: InputRecord.Direction = InputRecord.Direction.NEUTRAL


## Logs one tick of input. Directions are stored relative to the frame's aim.
func record_frame(frame: InputFrame, delta: float) -> void:
	_now = frame.tick * delta
	var direction: InputRecord.Direction = InputRecord.relative_direction(frame.move, frame.aim)
	if direction != _previous_direction:
		_add(frame, InputActions.DIRECTION, true, direction)
	for action: StringName in InputActions.BUTTONS:
		var mask: int = InputActions.mask_of(action)
		var is_down: bool = frame.held & mask != 0
		if frame.pressed & mask != 0:
			_add(frame, action, true, direction)
		if not is_down and (_previous_held | frame.pressed) & mask != 0:
			_add(frame, action, false, direction)
	_previous_held = frame.held
	_previous_direction = direction
	_trim()


## Returns true if movement may still use a press of [param action] that is at most
## [param max_age] seconds old.
func has_press(action: StringName, max_age: float) -> bool:
	return _find_press(action, max_age) != null


## Like [method has_press], but also uses up the press for movement.
func consume_press(action: StringName, max_age: float) -> bool:
	var record: InputRecord = _find_press(action, max_age)
	if record == null:
		return false
	record.consumed = true
	return true


## Returns every record at most [param max_age] seconds old, oldest first, consumed or not.
## With 0, returns only what happened this tick.
func get_history(max_age: float) -> Array[InputRecord]:
	var result: Array[InputRecord] = []
	for record: InputRecord in _records:
		if _age_of(record) <= max_age:
			result.append(record)
	return result


## Uses up every press for movement, e.g. while stunned, so none of them becomes a jump, an attack or
## a dash later. They stay in the history.
func consume_all() -> void:
	for record: InputRecord in _records:
		record.consumed = true


## Forgets everything, e.g. on respawn.
func clear() -> void:
	_records.clear()
	_previous_held = 0
	_previous_direction = InputRecord.Direction.NEUTRAL


func _find_press(action: StringName, max_age: float) -> InputRecord:
	for i: int in range(_records.size() - 1, -1, -1):
		var record: InputRecord = _records[i]
		if _age_of(record) > max_age + 0.0001:
			return null
		if record.action == action and record.pressed and not record.consumed and not record.casting:
			return record
	return null


func _add(frame: InputFrame, action: StringName, pressed: bool, direction: InputRecord.Direction) -> void:
	var record: InputRecord = InputRecord.new()
	record.tick = frame.tick
	record.time = _now
	record.action = action
	record.pressed = pressed
	record.direction = direction
	record.world_direction = frame.move
	record.casting = frame.is_held(InputActions.CAST)
	_records.append(record)


func _age_of(record: InputRecord) -> float:
	return _now - record.time


func _trim() -> void:
	while not _records.is_empty() and _age_of(_records[0]) > history_seconds:
		_records.pop_front()

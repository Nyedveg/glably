class_name Hover
extends Node3D
## Turns slowly about its upright axis and bobs, like the estate's crystal. Only looks.

## Radians a second.
@export var turn_speed: float = 0.6
@export var bob_height: float = 0.15
@export var bob_speed: float = 1.4

var _rest: float = 0.0
var _time: float = 0.0
## Time since the last pose frame ([PoseClock]).
var _pose_time: float = 0.0


func _ready() -> void:
	_rest = position.y


func _process(delta: float) -> void:
	_pose_time += delta
	if PoseClock.advance(delta):
		_animate(_pose_time)
		_pose_time = 0.0


## Turns and bobs for the time gone since the last pose frame.
func _animate(delta: float) -> void:
	_time += delta
	rotation.y += turn_speed * delta
	position.y = _rest + sin(_time * bob_speed) * bob_height

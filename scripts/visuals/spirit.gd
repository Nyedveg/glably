class_name Spirit
extends Node3D
## A ghost drifting in a figure of eight around where it was placed, bobbing and turned the way it
## floats (its model faces +Z). Only looks: it touches nothing.

## Half the width and depth of its loop, in metres.
@export var loop: Vector2 = Vector2(4.0, 2.5)
## Radians of the loop per second.
@export var speed: float = 0.4
@export var height: float = 1.5
@export var bob: float = 0.25
## Where in its loop it starts, in radians.
@export var phase: float = 0.0

var _home: Vector3
var _time: float = 0.0
## Time since the last pose frame ([PoseClock]).
var _pose_time: float = 0.0


func _ready() -> void:
	_home = position
	_time = phase / maxf(speed, 0.01)
	position = _place()


func _process(delta: float) -> void:
	_pose_time += delta
	if PoseClock.advance(delta):
		_animate(_pose_time)
		_pose_time = 0.0


## Drifts for the time gone since the last pose frame.
func _animate(delta: float) -> void:
	_time += delta
	var at: Vector3 = _place()
	var way: Vector3 = at - position
	position = at
	if Vector2(way.x, way.z).length_squared() > 1e-8:
		rotation.y = atan2(way.x, way.z)


func _place() -> Vector3:
	var turn: float = _time * speed
	return _home + Vector3(sin(turn) * loop.x, height + sin(_time * 1.9) * bob, sin(turn * 2.0) * loop.y)

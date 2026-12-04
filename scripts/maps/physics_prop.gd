class_name PhysicsProp
extends RigidBody3D
## Loose object that can be pushed around. Returns to its place when it falls off the map. On a friend's machine it
## is frozen and shown from the host (see [WorldLink]).

@export var lowest_y: float = -15.0

var _start: Transform3D


func _ready() -> void:
	_start = global_transform


func _physics_process(_delta: float) -> void:
	if global_position.y < lowest_y and not freeze:
		reset()


## Puts the object back where it started, at rest.
func reset() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = _start
	reset_physics_interpolation()

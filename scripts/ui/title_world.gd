class_name TitleWorld
extends Node3D
## The world behind the title screen: slimes surfing a ring of floating ramps (see [TitleSlider]), filmed by
## a camera on a [member pivot] that circles slowly. Looks only; written by tools/generators/title.py.

## Turns about the ring's middle and carries the camera.
@export var pivot: Node3D
## Radians a second the camera circles. Smooth: a camera is not an animation.
@export var turn_rate: float = 0.04


func _process(delta: float) -> void:
	pivot.rotate_y(turn_rate * delta)

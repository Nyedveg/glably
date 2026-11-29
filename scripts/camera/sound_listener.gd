class_name SoundListener
extends AudioListener3D
## Hears the world from the character the camera follows, turned like the camera. So the player's own
## sounds stay as loud however close the camera comes, and left and right still match the screen.

@export var camera: FollowCamera
## Above the feet, about where the body's middle is.
@export var height: float = 1.0


func _ready() -> void:
	top_level = true
	make_current()


func _process(_delta: float) -> void:
	if camera == null or camera.target == null:
		return
	global_transform = Transform3D(camera.global_basis, camera.target.get_global_transform_interpolated().origin + Vector3.UP * height)

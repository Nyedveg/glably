class_name Pedestal
extends Interactable
## A stone pedestal of the estate for one character slot: its character stands on it as a slowly
## turning statue, in its full look, and its ring glows while the slot is chosen. The character chosen
## starts on top of it. Used with the interact key, it opens the character slots again (the
## [GameShell] listens). Otherwise only looks; [CharacterSlots] tells it what to show.

## Top of the stone, from its origin.
@export var height: float = 1.0
@export var turn_speed: float = 18.0
## Where the camera looks when its character starts: 180 is into the hall (south).
@export var view_yaw: float = 180.0

var _statue: Node3D
var _turn: float = 0.0

@onready var _ring: MeshInstance3D = $Ring
@onready var _light: OmniLight3D = $Light
## Time since the last pose frame ([PoseClock]).
var _pose_time: float = 0.0


func _ready() -> void:
	super()
	set_lit(false)


func _process(delta: float) -> void:
	_pose_time += delta
	if PoseClock.advance(delta):
		_animate(_pose_time)
		_pose_time = 0.0


## Turns the statue for the time gone since the last pose frame.
func _animate(delta: float) -> void:
	if _statue != null:
		_turn += deg_to_rad(turn_speed) * delta
		_statue.rotation.y = _turn


## Shows the character of a save on top, or nothing.
func show_save(save: CharacterSave) -> void:
	if _statue != null:
		_statue.queue_free()
		_statue = null
	if save == null:
		return
	_statue = ClassPreview.build_model(save.character_class, save.worn, ClassPreview.size_of(save))
	_statue.position = Vector3.UP * height
	add_child(_statue)


## Returns true while a character stands on it.
func has_statue() -> bool:
	return _statue != null


## Lights the ring and the light above it, while its slot is chosen.
func set_lit(lit: bool) -> void:
	_light.visible = lit
	_ring.transparency = 0.0 if lit else 0.6


## Where its character starts: on top, facing into the hall.
func spawn_transform() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(view_yaw)), global_position + Vector3.UP * (height + 0.05))

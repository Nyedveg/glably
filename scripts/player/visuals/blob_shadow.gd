class_name BlobShadow
extends ShadowDecal
## Shadow on the ground straight below the player, for reading height from above. Lighter and
## smaller the further away the ground is. Hidden only when there is no ground below.

@export var player: Player
## The disc widens with the blob, so a flattened blob does not cover it.
@export var visual: BlobVisual
@export_flags_3d_physics var ground_mask: int = 1
@export var max_distance: float = 60.0
## Disc diameter when standing on the ground.
@export var diameter: float = 1.3
## Disc size at [member shrink_height] and above, relative to [member diameter].
@export_range(0.1, 1.0, 0.05) var min_size: float = 0.6
@export var shrink_height: float = 8.0

@export_group("Opacity")
@export_range(0.0, 1.0, 0.05) var ground_opacity: float = 1.0
## Opacity at [member fade_height] and above. Never 0, or height could not be read any more.
@export_range(0.05, 1.0, 0.05) var min_opacity: float = 0.25
@export var fade_height: float = 4.0
## How fast the opacity follows, per second.
@export var fade_speed: float = 14.0
## If the ground below jumps by more than this, e.g. at a ledge, the disc fades in anew.
@export var step_height: float = 0.3

## The ray starts this far above the feet.
const RAY_START: float = 0.5

var _opacity: float = 0.0
var _last_ground: float = 0.0


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(delta: float) -> void:
	var feet: Vector3 = player.get_global_transform_interpolated().origin
	var from: Vector3 = feet + Vector3.UP * RAY_START
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, from + Vector3.DOWN * max_distance, ground_mask)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	visible = not hit.is_empty() and not player.is_gone
	if not visible:
		_opacity = 0.0
		return
	var point: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	var height: float = maxf(feet.y - point.y, 0.0)
	if absf(point.y - _last_ground) > step_height:
		_opacity = 0.0
	_last_ground = point.y
	_opacity = lerpf(_opacity, opacity_at(height), 1.0 - exp(-fade_speed * delta))
	var shrink: float = lerpf(1.0, min_size, clampf(height / shrink_height, 0.0, 1.0))
	paint(point, normal, diameter * visual.current_size() * visual.current_width() * shrink, _opacity * (1.0 - 0.7 * visual.current_fade()))


## Opacity when the feet are this far above the ground.
func opacity_at(height: float) -> float:
	return lerpf(ground_opacity, min_opacity, clampf(height / fade_height, 0.0, 1.0))

class_name FollowCamera
extends Camera3D
## Third-person camera that orbits the target with the mouse or right stick, and moves over the
## shoulder while the target zooms.
##
## View only. It reaches the simulation solely through [member InputFrame.aim] and
## [member InputFrame.look]. All values can be changed while the game runs.

## Crosshair reach when nothing is hit.
const AIM_DISTANCE: float = 80.0

@export var target: Node3D
## Height above the target's origin to look at. High enough for the crosshair to clear the blob.
@export var focus_height: float = 1.75

@export_group("View")
## Degrees below the horizon. Changed by looking around.
@export_range(-89.0, 89.0, 0.5) var pitch: float = 14.0
@export_range(-180.0, 180.0, 1.0) var yaw: float = 0.0
@export_range(1.0, 80.0, 0.5) var distance: float = 7.0
@export_range(10.0, 110.0, 0.5) var field_of_view: float = 62.0

@export_group("Zoom")
@export_range(0.5, 20.0, 0.1) var zoom_distance: float = 3.2
@export_range(10.0, 110.0, 0.5) var zoom_field_of_view: float = 46.0
## Sideways shift over the right shoulder.
@export_range(-3.0, 3.0, 0.05) var zoom_shoulder: float = 1.0
@export_range(0.0, 3.0, 0.05) var zoom_focus_height: float = 1.25
@export_range(0.1, 1.0, 0.05) var zoom_sensitivity: float = 0.6
@export_range(1.0, 40.0, 0.5) var zoom_smoothing: float = 14.0

@export_group("Look")
## Off while a menu is open.
@export var look_enabled: bool = true
## Highest and lowest view. Negative looks up.
@export_range(-89.0, 0.0, 1.0) var min_pitch: float = -50.0
@export_range(0.0, 89.0, 1.0) var max_pitch: float = 75.0
## Degrees per screen pixel of mouse movement.
@export_range(0.01, 1.0, 0.01) var mouse_sensitivity: float = 0.12
## Degrees per second at full stick.
@export var stick_speed: float = 180.0
@export var invert_y: bool = false
## Grab the mouse. Esc releases it, a click grabs it again.
@export var capture_mouse: bool = true

@export_group("Follow")
## Higher follows more tightly. Frame-rate independent.
@export_range(0.5, 40.0, 0.5) var follow_smoothing: float = 16.0

@export_group("Collision")
@export_flags_3d_physics var collision_mask: int = 1
## Kept clear around the camera.
@export_range(0.05, 1.0, 0.05) var collision_radius: float = 0.25
## How fast the camera moves back out after an obstacle.
@export_range(0.5, 30.0, 0.5) var recover_smoothing: float = 6.0

@export_group("Orthographic")
@export var use_orthographic: bool = false
## Visible height in metres.
@export_range(2.0, 60.0, 0.5) var orthographic_size: float = 14.0

var _focus: Vector3 = Vector3.ZERO
var _current_distance: float = 0.0
## 0 is the normal view, 1 is fully zoomed.
var _zoom: float = 0.0
var _probe: SphereShape3D = SphereShape3D.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	_current_distance = distance
	grab_mouse(capture_mouse)
	snap_to_target()


# Before the interface: a control under the captured cursor in the middle of the screen, like a
# prompt, would take the motion and the view would stop turning.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# Screen pixels, so sensitivity does not depend on the render resolution.
		look((event as InputEventMouseMotion).screen_relative * mouse_sensitivity * GameSettings.mouse_factor)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed() and capture_mouse and look_enabled:
		grab_mouse(true)


func _process(delta: float) -> void:
	var stick: Vector2 = Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	look(stick * stick_speed * delta)
	_focus = _focus.lerp(_target_position(), 1.0 - exp(-follow_smoothing * delta))
	_zoom = lerpf(_zoom, 1.0 if _wants_zoom() else 0.0, 1.0 - exp(-zoom_smoothing * delta))
	_apply(delta)


## Turns the view by degrees: x to the right, y down.
func look(degrees: Vector2) -> void:
	if not look_enabled:
		return
	var scaled: Vector2 = degrees * lerpf(1.0, zoom_sensitivity, _zoom)
	yaw = wrapf(yaw - scaled.x, -180.0, 180.0)
	pitch = clampf(pitch + scaled.y * (-1.0 if invert_y else 1.0), min_pitch, max_pitch)


## Captures or frees the mouse.
func grab_mouse(grab: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if grab and capture_mouse else Input.MOUSE_MODE_VISIBLE


## Returns the direction from a point to whatever is under the crosshair.
func direction_to_crosshair(from: Vector3, exclude: RID) -> Vector3:
	var forward: Vector3 = -global_basis.z
	# Start level with the shooter, so things between camera and shooter are ignored.
	var start: Vector3 = global_position + forward * maxf((from - global_position).dot(forward), 0.0)
	var end: Vector3 = start + forward * AIM_DISTANCE
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(start, end, Projectile.COLLISION_MASK, [exclude])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	var point: Vector3 = end if hit.is_empty() else hit["position"]
	var direction: Vector3 = point - from
	# Something right at the muzzle gives no usable direction.
	if direction.length() < 0.4 or direction.dot(forward) <= 0.0:
		return forward
	return direction.normalized()


## Jumps to the target without smoothing.
func snap_to_target() -> void:
	if target != null:
		_focus = _target_position()
	_apply(INF)


func _wants_zoom() -> bool:
	var player: Player = target as Player
	return player != null and player.combat != null and player.combat.is_zooming


func _target_position() -> Vector3:
	return target.get_global_transform_interpolated().origin if target != null else _focus


func _apply(delta: float) -> void:
	projection = Camera3D.PROJECTION_ORTHOGONAL if use_orthographic else Camera3D.PROJECTION_PERSPECTIVE
	if use_orthographic:
		size = orthographic_size
	else:
		fov = lerpf(field_of_view, zoom_field_of_view, _zoom)
	var view: Basis = Basis.from_euler(Vector3(deg_to_rad(-pitch), deg_to_rad(yaw), 0.0))
	var wanted: float = lerpf(distance, zoom_distance, _zoom)
	# Up and sideways first, then back, each stopping at walls.
	var base: Vector3 = _focus + Vector3.UP * 0.6
	var height: float = lerpf(focus_height, zoom_focus_height, _zoom)
	var shift: Vector3 = Vector3.UP * (height - 0.6) + view.x * zoom_shoulder * _zoom
	var pivot: Vector3 = base + shift * _free_share(base, shift)
	var free_distance: float = wanted * _free_share(pivot, view.z * wanted)
	if free_distance < _current_distance:
		_current_distance = free_distance
	else:
		_current_distance = lerpf(_current_distance, free_distance, 1.0 - exp(-recover_smoothing * delta))
	global_transform = Transform3D(view, pivot + view.z * _current_distance)


## Share of a movement that is possible before something solid is in the way.
func _free_share(from: Vector3, motion: Vector3) -> float:
	_probe.radius = collision_radius
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = _probe
	query.transform = Transform3D(Basis.IDENTITY, from)
	query.motion = motion
	query.collision_mask = collision_mask
	return get_world_3d().direct_space_state.cast_motion(query)[0]

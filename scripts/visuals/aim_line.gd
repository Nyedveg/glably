class_name AimLine
extends MeshInstance3D
## The warning before a shot, beside [Telegraph] the only one: a red line along the way the shot will take,
## straight for a bullet, an arc for a ball, which gets brighter and thicker the nearer the shot is. Only
## looks: whoever aims keeps its own time and tells where with [method set_points]; it is gone when its time
## is up, or with [method Node.queue_free] when the shot is called off.

## Width at the start and at the shot, in metres, and how clear it is then.
const THIN: float = 0.015
const THICK: float = 0.09
const FAINT: float = 0.25

var time: float = Telegraph.TIME

var _age: float = 0.0
var _points: PackedVector3Array = []
var _ribbon: ImmediateMesh = ImmediateMesh.new()
var _material: StandardMaterial3D = StandardMaterial3D.new()


## Warns of a shot in [param seconds].
static func warn(parent: Node, seconds: float = Telegraph.TIME) -> AimLine:
	var made: AimLine = AimLine.new()
	made.time = seconds
	parent.add_child(made)
	return made


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mesh = _ribbon
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers = VisualLayers.ITEM
	# Its box would have to be made anew for every line.
	extra_cull_margin = 1000.0
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.disable_fog = true
	_material.no_depth_test = false


## Where the shot will go now, from the muzzle on, in the world.
func set_points(points: PackedVector3Array) -> void:
	_points = points


## How near the shot is, from 0 to 1.
func share() -> float:
	return clampf(_age / maxf(time, 0.01), 0.0, 1.0)


## How thick it is now, in metres.
func width() -> float:
	return lerpf(THIN, THICK, share() * share())


func _process(delta: float) -> void:
	_age += delta
	if _age >= time + 0.05:
		queue_free()
		return
	_draw_ribbon()


## A ribbon through the points, facing the camera.
func _draw_ribbon() -> void:
	_ribbon.clear_surfaces()
	var camera: Camera3D = get_viewport().get_camera_3d()
	if _points.size() < 2 or camera == null:
		return
	_material.albedo_color = Color(Telegraph.COLOR.lightened(0.35 * share()), lerpf(FAINT, 1.0, share()))
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _material)
	for i: int in _points.size():
		var along: Vector3 = _points[mini(i + 1, _points.size() - 1)] - _points[maxi(i - 1, 0)]
		var side: Vector3 = along.cross(camera.global_position - _points[i]).normalized() * width() * 0.5
		_ribbon.surface_add_vertex(_points[i] - side)
		_ribbon.surface_add_vertex(_points[i] + side)
	_ribbon.surface_end()

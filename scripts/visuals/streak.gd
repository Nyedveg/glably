class_name Streak
extends Node3D
## A pale ribbon through pairs of points that fades from its old end, with motes flying off. Its points
## are world positions, so it stands at the world origin, whatever its parent does. Pieces added with
## [method add_facing] are a middle and a width instead, and turn to the camera every frame, so the
## ribbon is never seen edge-on (dashes, jumps). Only looks.

const SHADER: Shader = preload("res://shaders/swing_trail.gdshader")
const DUST_SHADER: Shader = preload("res://shaders/dust.gdshader")

@export var color: Color = Color(0.92, 0.95, 1.0)
## Seconds a piece of the ribbon lasts.
@export var fade_time: float = 0.18
@export var max_points: int = 14
@export var mote_size: float = 0.035
@export var mote_amount: int = 16

## Pieces of the ribbon, newest last: its two edges there.
var points: Array[PackedVector3Array] = []
## Shed while [method shed_motes] is called each frame.
var motes: CPUParticles3D = CPUParticles3D.new()

## Half the width of each piece that faces the camera; 0 for one with fixed edges.
var _widths: PackedFloat32Array = []
var _ages: PackedFloat32Array = []
var _mesh: ImmediateMesh = ImmediateMesh.new()
var _ribbon: MeshInstance3D = MeshInstance3D.new()
var _is_shedding: bool = false


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"color", color)
	_ribbon.mesh = _mesh
	_ribbon.material_override = material
	_ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ribbon)
	_add_motes()


func _process(delta: float) -> void:
	for i: int in _ages.size():
		_ages[i] += delta
	while not _ages.is_empty() and _ages[0] >= fade_time:
		_remove_oldest()
	motes.emitting = _is_shedding
	_is_shedding = false
	_rebuild()


## Adds a piece of the ribbon from one edge to the other.
func add(inner: Vector3, outer: Vector3) -> void:
	_add(inner, outer, 0.0)


## Adds a piece of the ribbon around a middle, [param half_width] to each side, whose edges turn to
## the camera.
func add_facing(middle: Vector3, half_width: float) -> void:
	_add(middle, middle, half_width)


func _add(inner: Vector3, outer: Vector3, half_width: float) -> void:
	points.append(PackedVector3Array([inner, outer]))
	_widths.append(half_width)
	_ages.append(0.0)
	if points.size() > max_points:
		_remove_oldest()


func _remove_oldest() -> void:
	points.remove_at(0)
	_widths.remove_at(0)
	_ages.remove_at(0)


## Sheds motes at a point this frame.
func shed_motes(at: Vector3, direction: Vector3 = Vector3.UP) -> void:
	motes.global_position = at
	motes.direction = direction
	_is_shedding = true


## Returns true while a ribbon is seen.
func is_shown() -> bool:
	return points.size() >= 2


## Where the newest piece is, or the origin.
func newest() -> Vector3:
	return (points.back()[0] + points.back()[1]) * 0.5 if not points.is_empty() else Vector3.ZERO


func _rebuild() -> void:
	_mesh.clear_surfaces()
	if points.size() < 2:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in points.size():
		var left: float = 1.0 - _ages[i] / fade_time
		# Thin at the old end, full at the new one.
		_mesh.surface_set_color(Color(1.0, 1.0, 1.0, left * float(i + 1) / points.size()))
		var edges: PackedVector3Array = edges_of(i)
		_mesh.surface_add_vertex(edges[0])
		_mesh.surface_add_vertex(edges[1])
	_mesh.surface_end()


## Both edges of a piece now. One that faces the camera is as wide as asked across the way the ribbon
## goes and the line of sight; along the line of sight, across the view.
func edges_of(index: int) -> PackedVector3Array:
	var width: float = _widths[index]
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if width <= 0.0 or camera == null:
		return points[index]
	var middle: Vector3 = points[index][0]
	var along: Vector3 = points[mini(index + 1, points.size() - 1)][0] - points[maxi(index - 1, 0)][0]
	var side: Vector3 = along.cross(camera.global_position - middle)
	if side.length() < 0.0001:
		side = camera.global_basis.x
	side = side.normalized() * width
	return PackedVector3Array([middle - side, middle + side])


func _add_motes() -> void:
	var cube: BoxMesh = BoxMesh.new()
	cube.size = Vector3.ONE * mote_size
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = DUST_SHADER
	material.set_shader_parameter(&"dust_color", color)
	cube.material = material
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	motes.mesh = cube
	motes.amount = mote_amount
	motes.lifetime = 0.35
	motes.emitting = false
	motes.local_coords = false
	motes.direction = Vector3.UP
	motes.spread = 180.0
	motes.initial_velocity_min = 0.3
	motes.initial_velocity_max = 1.2
	motes.gravity = Vector3(0.0, 0.6, 0.0)
	motes.damping_min = 2.0
	motes.damping_max = 3.0
	motes.scale_amount_curve = shrink
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(motes)

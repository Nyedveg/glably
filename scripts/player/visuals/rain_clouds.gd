class_name RainClouds
extends EffectVisual
## Small rain clouds of a [MinionEffect], or other helpers, with a bolt whenever one strikes.

const DUST_SHADER: Shader = preload("res://shaders/dust.gdshader")

@export var cloud_material: Material
## Optional. Shown instead of clouds, all in one material.
@export var model: PackedScene
@export var model_material: Material
@export var rain_color: Color = Color(0.55, 0.82, 1.0)
@export var bolt_color: Color = Color(1.0, 0.97, 0.62)
## How tightly the picture follows the simulation.
@export var smoothing: float = 18.0
@export var bob_height: float = 0.06
@export var bob_speed: float = 2.2
## Seconds a bolt is seen.
@export var bolt_time: float = 0.14
@export var bolt_width: float = 0.06
@export_range(2, 12) var bolt_parts: int = 5

var _clouds: Array[Node3D] = []
var _bolts: Array[MeshInstance3D] = []
var _bolt_left: Array[float] = []
var _age: float = 0.0


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Bolts are drawn in world coordinates.
	global_transform = Transform3D.IDENTITY
	var minions: MinionEffect = effect as MinionEffect
	for i: int in minions.count:
		var cloud: Node3D = _create_cloud()
		add_child(cloud)
		cloud.global_position = minions.positions[i]
		_clouds.append(cloud)
		var bolt: MeshInstance3D = MeshInstance3D.new()
		bolt.mesh = ImmediateMesh.new()
		bolt.material_override = _plain(bolt_color)
		bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bolt)
		_bolts.append(bolt)
		_bolt_left.append(0.0)
	minions.struck.connect(_on_struck)
	VisualLayers.mark_character(self, player)


func _process(delta: float) -> void:
	_age += delta
	var minions: MinionEffect = effect as MinionEffect
	for i: int in _clouds.size():
		var wanted: Vector3 = minions.positions[i] + Vector3.UP * sin(_age * bob_speed + i * 2.0) * bob_height
		_clouds[i].global_position = _clouds[i].global_position.lerp(wanted, 1.0 - exp(-smoothing * delta))
		_bolt_left[i] = maxf(_bolt_left[i] - delta, 0.0)
		_bolts[i].visible = _bolt_left[i] > 0.0
		# Puffs up when it strikes.
		_clouds[i].scale = Vector3.ONE * (1.0 + 0.35 * _bolt_left[i] / bolt_time)


## Returns true while a bolt of a cloud is seen.
func is_striking(index: int) -> bool:
	return _bolt_left[index] > 0.0


func _on_struck(index: int, target: Vector3) -> void:
	_bolt_left[index] = bolt_time
	_draw_bolt(_bolts[index].mesh as ImmediateMesh, _clouds[index].global_position, target)


## A zigzag of two crossed ribbons with two sides each, so that it is seen from everywhere.
func _draw_bolt(mesh: ImmediateMesh, from: Vector3, to: Vector3) -> void:
	mesh.clear_surfaces()
	var along: Vector3 = to - from
	if along.length() < 0.1:
		return
	var side: Vector3 = along.cross(Vector3.UP if absf(along.normalized().y) < 0.95 else Vector3.RIGHT).normalized()
	var points: Array[Vector3] = [from]
	for i: int in range(1, bolt_parts):
		var shift: Vector3 = (side * randf_range(-1.0, 1.0) + along.cross(side).normalized() * randf_range(-1.0, 1.0)) * minf(along.length() * 0.12, 0.22)
		points.append(from + along * (float(i) / bolt_parts) + shift)
	points.append(to)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var across: Vector3 = along.cross(side).normalized()
	for half: Vector3 in [side * bolt_width * 0.5, across * bolt_width * 0.5, side * bolt_width * -0.5, across * bolt_width * -0.5]:
		for i: int in points.size() - 1:
			for corner: Vector3 in [points[i] - half, points[i] + half, points[i + 1] + half, points[i] - half, points[i + 1] + half, points[i + 1] - half]:
				mesh.surface_add_vertex(corner)
	mesh.surface_end()


func _create_cloud() -> Node3D:
	if model != null:
		var spirit: Node3D = model.instantiate() as Node3D
		for node: Node in spirit.find_children("*", "MeshInstance3D", true, false):
			(node as MeshInstance3D).material_override = model_material
		return spirit
	var cloud: Node3D = Node3D.new()
	for puff: Array in [[Vector3.ZERO, 0.17], [Vector3(0.17, -0.03, 0.03), 0.12], [Vector3(-0.17, -0.02, -0.02), 0.13], [Vector3(0.04, 0.08, -0.09), 0.12]]:
		var ball: MeshInstance3D = MeshInstance3D.new()
		var sphere: SphereMesh = SphereMesh.new()
		sphere.radius = puff[1]
		sphere.height = sphere.radius * 1.5
		sphere.radial_segments = 8
		sphere.rings = 4
		sphere.material = cloud_material
		ball.mesh = sphere
		ball.position = puff[0]
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.add_child(ball)
	cloud.add_child(_create_rain())
	return cloud


func _create_rain() -> CPUParticles3D:
	var rain: CPUParticles3D = CPUParticles3D.new()
	rain.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	rain.local_coords = false
	rain.amount = 6
	rain.lifetime = 0.5
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(0.2, 0.0, 0.08)
	rain.position = Vector3.DOWN * 0.12
	rain.direction = Vector3.DOWN
	rain.spread = 0.0
	rain.initial_velocity_min = 1.0
	rain.initial_velocity_max = 1.4
	rain.gravity = Vector3.DOWN * 4.0
	var drop: BoxMesh = BoxMesh.new()
	drop.size = Vector3(0.025, 0.09, 0.025)
	drop.material = _plain(rain_color)
	rain.mesh = drop
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return rain


func _plain(color: Color) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = DUST_SHADER
	material.set_shader_parameter(&"dust_color", color)
	return material

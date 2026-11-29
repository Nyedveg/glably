class_name Pulse
extends MeshInstance3D
## Visual only: a ring that runs outward over the ground and thins out.

const SHADER: Shader = preload("res://shaders/spectral.gdshader")
const DURATION: float = 0.5

var _age: float = 0.0
var _radius: float = 1.0
var _material: ShaderMaterial = ShaderMaterial.new()


## Shows a ring.
static func spawn(parent: Node, point: Vector3, radius: float, color: Color) -> void:
	var pulse: Pulse = Pulse.new()
	pulse._radius = radius
	pulse._material.shader = SHADER
	pulse._material.set_shader_parameter(&"color", color)
	parent.add_child(pulse)
	pulse.global_position = point + Vector3.UP * 0.25


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.93
	ring.outer_radius = 1.0
	ring.rings = 28
	ring.ring_segments = 4
	mesh = ring
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers = VisualLayers.ITEM
	_update()


func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION:
		queue_free()
		return
	_update()


func _update() -> void:
	var progress: float = _age / DURATION
	var spread: float = _radius * lerpf(0.15, 1.0, 1.0 - pow(1.0 - progress, 2.0))
	scale = Vector3(spread, 1.0, spread)
	_material.set_shader_parameter(&"coverage", 1.0 - progress)

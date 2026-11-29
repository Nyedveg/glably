class_name SetTrail
extends Node3D
## Particles a complete set leaves behind its wearer while moving. Only looks.

const DUST_SHADER: Shader = preload("res://shaders/dust.gdshader")

@export var color: Color = Color(0.55, 0.82, 1.0)
@export var amount: int = 40
@export var lifetime: float = 0.7
## Slower movement leaves nothing.
@export var min_speed: float = 1.0
## Size of a drop.
@export var drop_size: float = 0.09
## Height of the drops above the feet.
@export var height: float = 0.5
@export var gravity: float = 9.0

## Set before it is added.
var player: Player

var _drops: CPUParticles3D


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_drops = _create()
	add_child(_drops)


func _process(_delta: float) -> void:
	_drops.emitting = is_leaving_drops()
	_drops.global_position = player.get_global_transform_interpolated().origin + Vector3.UP * height
	# Left behind, not thrown ahead.
	_drops.direction = (Vector3.UP * 1.5 - player.velocity.limit_length(8.0) * 0.1).normalized()


## Returns true while moving fast enough.
func is_leaving_drops() -> bool:
	return player.velocity.length() >= min_speed


func _create() -> CPUParticles3D:
	var particles: CPUParticles3D = CPUParticles3D.new()
	particles.emitting = false
	particles.local_coords = false
	particles.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	particles.amount = amount
	particles.lifetime = lifetime
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.4
	particles.spread = 40.0
	particles.initial_velocity_min = 0.8
	particles.initial_velocity_max = 2.0
	particles.gravity = Vector3.DOWN * gravity
	particles.scale_amount_min = 0.5
	particles.scale_amount_max = 1.2
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(0.7, 0.8))
	shrink.add_point(Vector2(1.0, 0.0))
	particles.scale_amount_curve = shrink
	var drop: SphereMesh = SphereMesh.new()
	drop.radius = drop_size * 0.5
	drop.height = drop_size * 1.5
	drop.radial_segments = 5
	drop.rings = 2
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = DUST_SHADER
	material.set_shader_parameter(&"dust_color", color)
	drop.material = material
	particles.mesh = drop
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return particles

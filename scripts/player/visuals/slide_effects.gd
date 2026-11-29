class_name SlideEffects
extends Node3D
## Dust while sliding down a wall (from both hands) or along the ground (from the feet).

const DUST_SHADER: Shader = preload("res://shaders/dust.gdshader")

@export var player: Player
@export var hand_right: FloatingHand
@export var hand_left: FloatingHand
@export var color: Color = Color(0.90, 0.88, 0.80)
## Slower slides on the ground raise no dust.
@export var min_ground_speed: float = 3.0
@export var particles_per_source: int = 18

var _feet: CPUParticles3D
var _hands: Array[CPUParticles3D] = []


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_feet = _create(particles_per_source * 2, 0.3)
	_hands = [_create(particles_per_source, 0.08), _create(particles_per_source, 0.08)]


func _process(_delta: float) -> void:
	var motor: MovementMotor = player.movement.motor
	var is_scraping: bool = is_scraping_wall()
	for i: int in _hands.size():
		var hand: FloatingHand = [hand_right, hand_left][i]
		_hands[i].emitting = is_scraping
		if is_scraping:
			_hands[i].global_position = hand.global_position
			_hands[i].direction = (motor.wall.normal + Vector3.UP).normalized()
	_feet.emitting = is_sliding_on_ground()
	if _feet.emitting:
		_feet.global_position = player.get_global_transform_interpolated().origin + Vector3.UP * 0.1
		# Thrown up and left behind.
		_feet.direction = (Vector3.UP - motor.surface_velocity().normalized() * 0.8).normalized()


## Returns true while the hands scrape along a wall.
func is_scraping_wall() -> bool:
	return player.movement.current == MovementState.WALL_SLIDE


## Returns true while sliding on the ground fast enough for dust.
func is_sliding_on_ground() -> bool:
	return player.movement.current == MovementState.SLIDE and player.movement.motor.horizontal_velocity().length() >= min_ground_speed


func _create(amount: int, spread_radius: float) -> CPUParticles3D:
	var particles: CPUParticles3D = CPUParticles3D.new()
	particles.emitting = false
	particles.local_coords = false
	particles.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	particles.amount = amount
	particles.lifetime = 0.5
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = spread_radius
	particles.spread = 35.0
	particles.initial_velocity_min = 1.0
	particles.initial_velocity_max = 2.4
	particles.gravity = Vector3(0.0, -5.0, 0.0)
	particles.scale_amount_min = 0.5
	particles.scale_amount_max = 1.3
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	particles.scale_amount_curve = shrink
	var cube: BoxMesh = BoxMesh.new()
	cube.size = Vector3.ONE * 0.12
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = DUST_SHADER
	material.set_shader_parameter(&"dust_color", color)
	cube.material = material
	particles.mesh = cube
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particles)
	return particles

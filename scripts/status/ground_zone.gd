class_name GroundZone
extends Node3D
## A [ZoneData] lying on the ground. It splashes when it lands, shows its reach with a rim, bubbles,
## and fades in and out; the looks never change what it does.

## Seconds between two looks for enemies. Their status is renewed each time.
const INTERVAL: float = 0.25
## Reaches this far up.
const HEIGHT: float = 1.5
const DUST_SHADER: Shader = preload("res://shaders/dust.gdshader")
## Seconds the puddle takes to appear, and to dry up at the end.
const FADE_IN: float = 0.2
const FADE_OUT: float = 1.0

var data: ZoneData
var time_left: float = 0.0

var _cause: Hit
## A copy of a friend's, see [Projectile].
var _is_shown: bool = false
var _wait: float = 0.0
var _puddle: ShadowDecal
var _age: float = 0.0


## Puts a zone onto the ground below a point. [param cause] tells who made it.
static func spawn(parent: Node3D, zone_data: ZoneData, point: Vector3, cause: Hit, is_shown: bool = false) -> GroundZone:
	var zone: GroundZone = GroundZone.new()
	zone.data = zone_data
	zone.time_left = zone_data.duration
	zone._cause = cause
	zone._is_shown = is_shown
	parent.add_child(zone)
	zone.global_position = _ground_below(parent, point)
	zone._add_looks()
	return zone


func _physics_process(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		queue_free()
		return
	_wait -= delta
	if _wait <= 0.0 and not _is_shown:
		_wait = INTERVAL
		_catch()


func _catch() -> void:
	var from: Vector3 = global_position + Vector3.UP * 0.5
	var by: Node3D = _cause.attacker if is_instance_valid(_cause.attacker) else null
	for body: Node3D in HitQuery.find(get_world_3d(), from, data.radius, from, []):
		var statuses: Statuses = Statuses.find_in(body)
		var is_low: bool = absf(body.global_position.y - global_position.y) < HEIGHT
		if statuses != null and is_low and not statuses.stats.is_ally(_cause.team):
			statuses.apply(data.status, by, _cause.status_power)


func _process(delta: float) -> void:
	_age += delta
	if _puddle != null:
		_puddle.modulate.a = minf(_age / FADE_IN, 1.0) * clampf(time_left / FADE_OUT, 0.0, 1.0)


static func _ground_below(parent: Node3D, point: Vector3) -> Vector3:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.4, point + Vector3.DOWN * 20.0, HitQuery.WORLD_MASK)
	var hit: Dictionary = parent.get_world_3d().direct_space_state.intersect_ray(ray)
	var ground: Vector3 = hit["position"] if not hit.is_empty() else point
	return ground


func _add_looks() -> void:
	_puddle = ShadowDecal.new()
	_puddle.modulate = data.color
	_puddle.texture_albedo = ShadowDecal.puddle()
	_puddle.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_puddle)
	# As wide as it reaches, so standing outside the rim is safe.
	_puddle.paint(global_position, Vector3.UP, data.radius * 2.0, 0.0)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.07
	ball.height = 0.14
	ball.radial_segments = 6
	ball.rings = 3
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = DUST_SHADER
	material.set_shader_parameter(&"dust_color", data.color)
	ball.material = material
	# Bubbles swell near the surface and pop.
	var swell: Curve = Curve.new()
	swell.add_point(Vector2(0.0, 0.3))
	swell.add_point(Vector2(0.85, 1.0))
	swell.add_point(Vector2(1.0, 0.0))
	var bubbles: CPUParticles3D = _particles(ball, 16, 1.1)
	# A flat disc on the ground.
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	bubbles.emission_ring_axis = Vector3.UP
	bubbles.emission_ring_height = 0.05
	bubbles.emission_ring_radius = data.radius * 0.85
	bubbles.emission_ring_inner_radius = 0.0
	bubbles.scale_amount_curve = swell
	bubbles.direction = Vector3.UP
	bubbles.spread = 5.0
	bubbles.initial_velocity_min = 0.1
	bubbles.initial_velocity_max = 0.35
	bubbles.gravity = Vector3.ZERO
	add_child(bubbles)
	var splash: CPUParticles3D = _particles(ball, 10, 0.6)
	splash.one_shot = true
	splash.explosiveness = 1.0
	splash.direction = Vector3.UP
	splash.spread = 65.0
	splash.initial_velocity_min = 2.0
	splash.initial_velocity_max = 3.5
	splash.gravity = Vector3.DOWN * 9.0
	add_child(splash)
	splash.finished.connect(splash.queue_free)


func _particles(mesh: Mesh, amount: int, lifetime: float) -> CPUParticles3D:
	var particles: CPUParticles3D = CPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = lifetime
	particles.mesh = mesh
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.layers = VisualLayers.ITEM
	return particles

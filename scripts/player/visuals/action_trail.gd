class_name ActionTrail
extends Node3D
## Streaks and puffs for class actions: a sheet of air behind a dash, a ring of motes under a double
## jump and a streak from the feet as it rises, a ring of dust under a charged jump that is wider the
## higher it goes. The streaks turn to the camera, so they are seen from behind as well as from the
## side.
## Only looks: it reads the action, the movement and how fast the body goes.

@export var player: Player
@export var color: Color = Color(0.92, 0.95, 1.0)
@export var dust_color: Color = Color(0.90, 0.88, 0.80)
## Seconds a double jump and a charged jump leave a streak.
@export var jump_trail_time: float = 0.25
@export var charged_trail_time: float = 0.35
## Share of the body's size the sheet reaches out from its middle.
@export var reach: float = 0.5

## The sheet behind the body.
var streak: Streak = Streak.new()
## The ring of motes or dust at the feet.
var ring: CPUParticles3D = CPUParticles3D.new()

var _trail_left: float = 0.0
## A charged jump waits a frame for its speed, which says how wide its dust goes.
var _charged_pending: bool = false
var _ring_material: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	streak.color = color
	streak.fade_time = 0.3
	streak.max_points = 20
	streak.mote_size = 0.06
	streak.mote_amount = 28
	add_child(streak)
	_add_ring()
	VisualLayers.mark_character(self, player)
	# The player's parts are known once it is ready, after its children.
	if not player.is_node_ready():
		await player.ready
	player.action.used.connect(_on_action_used)


func _process(delta: float) -> void:
	_trail_left = maxf(_trail_left - delta, 0.0)
	var size: float = player.stats.total_size()
	var feet: Vector3 = player.get_global_transform_interpolated().origin
	var middle: Vector3 = feet + Vector3.UP * 0.45 * size
	if _charged_pending:
		_charged_pending = false
		var strength: float = clampf(player.velocity.y / 10.0, 0.6, 2.2)
		_burst(feet, dust_color, roundi(14.0 * strength), 7.0 * strength)
	if player.movement.current == MovementState.DASH and not player.is_downed():
		var flat: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z)
		streak.add_facing(middle, reach * size)
		streak.shed_motes(middle, -flat.normalized() if flat.length() > 0.1 else Vector3.UP)
	elif _trail_left > 0.0:
		# From the feet, where the body does not hide it.
		streak.add_facing(feet + Vector3.UP * 0.1, reach * size)
		streak.shed_motes(feet, Vector3.DOWN)


## Returns true while a streak is seen.
func is_shown() -> bool:
	return streak.is_shown()


func _on_action_used() -> void:
	var action: ClassAction = player.action.action
	if action is DoubleJumpAction:
		_trail_left = jump_trail_time
		_burst(player.global_position, color, 12, 4.0)
	elif action is ChargedJumpAction:
		_trail_left = charged_trail_time
		_charged_pending = true


## A flat ring of motes that flies out from a point.
func _burst(at: Vector3, tint: Color, amount: int, push: float) -> void:
	_ring_material.set_shader_parameter(&"dust_color", tint)
	ring.amount = maxi(amount, 1)
	ring.radial_accel_min = push * 2.0
	ring.radial_accel_max = push * 3.0
	ring.position = at + Vector3.UP * 0.05
	ring.restart()


func _add_ring() -> void:
	var cube: BoxMesh = BoxMesh.new()
	cube.size = Vector3.ONE * 0.07
	_ring_material.shader = Streak.DUST_SHADER
	cube.material = _ring_material
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	ring.mesh = cube
	ring.emitting = false
	ring.one_shot = true
	ring.explosiveness = 1.0
	ring.lifetime = 0.45
	# Moved to each burst; its motes stay with it.
	ring.local_coords = true
	ring.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	ring.emission_ring_axis = Vector3.UP
	ring.emission_ring_radius = 0.3
	ring.emission_ring_inner_radius = 0.25
	ring.emission_ring_height = 0.0
	ring.direction = Vector3.UP
	ring.spread = 20.0
	ring.initial_velocity_min = 0.2
	ring.initial_velocity_max = 0.8
	ring.gravity = Vector3(0.0, -1.0, 0.0)
	ring.damping_min = 6.0
	ring.damping_max = 8.0
	ring.scale_amount_curve = shrink
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(ring)

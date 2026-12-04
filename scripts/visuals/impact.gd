class_name Impact
extends CPUParticles3D
## Only looks and sound: where a hit lands, motes in the colour of its damage burst back towards where
## it came from, with a short knock. More of them for a critical hit. Frees itself.

const MOTES: int = 12
const CRITICAL_MOTES: int = 20
## Metres from the middle of what is hit towards the hit, in the open.
const DEPTH: float = 0.4

static var _sound: ChipSound


## The knock, loaded when it is first needed. As a constant it was loaded in the middle of the scripts that
## know each other, and then came without its own script.
static func sound() -> ChipSound:
	if _sound == null:
		_sound = load("res://resources/sounds/impact.tres") as ChipSound
	return _sound


## Shows an impact at [param point], flying towards [param source].
static func spawn(parent: Node, point: Vector3, source: Vector3, tint: Color, is_critical: bool) -> Impact:
	var impact: Impact = Impact.new()
	impact.amount = CRITICAL_MOTES if is_critical else MOTES
	impact.mesh = _mote(tint)
	parent.add_child(impact)
	impact.global_position = point
	var back: Vector3 = source - point
	impact.direction = back.normalized() if back.length() > 0.01 else Vector3.UP
	impact.emitting = true
	sound().play_at(parent, point, 0.85 if is_critical else 1.0)
	return impact


## Where a hit from [param source] lands on [param body]: at the height it came from, within the body,
## and towards it.
static func point_on(body: Node3D, source: Vector3) -> Vector3:
	var middle: Vector3 = HitQuery.center_of(body)
	var height: float = clampf(source.y - middle.y, -0.35, 0.6)
	var flat: Vector3 = Vector3(source.x - middle.x, 0.0, source.z - middle.z)
	return middle + Vector3.UP * height + flat.limit_length(DEPTH)


func _ready() -> void:
	one_shot = true
	explosiveness = 0.95
	lifetime = 0.4
	local_coords = false
	spread = 55.0
	initial_velocity_min = 2.5
	initial_velocity_max = 6.0
	gravity = Vector3.DOWN * 9.0
	damping_min = 3.0
	damping_max = 5.0
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	scale_amount_curve = shrink
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	finished.connect(queue_free)


static func _mote(tint: Color) -> Mesh:
	var cube: BoxMesh = BoxMesh.new()
	cube.size = Vector3.ONE * 0.11
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = Streak.DUST_SHADER
	material.set_shader_parameter(&"dust_color", tint)
	cube.material = material
	return cube

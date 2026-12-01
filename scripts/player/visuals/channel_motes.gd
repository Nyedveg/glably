class_name ChannelMotes
extends CPUParticles3D
## Only looks: while its hand channels a held attack (see [method CombatController.is_channelling]),
## motes in the colour of its damage stream from the hand over the cone it hits, and a stippled cone
## shows exactly where it reaches. A child of a [FloatingHand].

## Seconds a mote flies; it reaches the end of the cone by then.
const FLIGHT: float = 0.3
const SPECTRAL: Shader = preload("res://shaders/spectral.gdshader")
## Share of the cone's pixels that are drawn.
const CONE_COVERAGE: float = 0.22

var _hand: FloatingHand
var _shown: AttackData
var _cone: MeshInstance3D = MeshInstance3D.new()


func _ready() -> void:
	_hand = get_parent() as FloatingHand
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	local_coords = false
	emitting = false
	amount = 48
	lifetime = FLIGHT
	direction = Vector3.FORWARD
	gravity = Vector3.ZERO
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.2))
	scale_amount_curve = shrink
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone.visible = false
	add_child(_cone)
	VisualLayers.mark_character(self, _hand.player)
	VisualLayers.mark_character(_cone, _hand.player)


func _process(_delta: float) -> void:
	var combat: CombatController = _hand.player.combat
	var attack: AttackData = combat.current if combat.is_channelling() and combat.current_hand == _hand.hand else null
	# Not from invisible players.
	emitting = attack != null and _hand.visual.current_fade() < 0.5
	_cone.visible = emitting
	if attack == null:
		return
	if attack != _shown:
		_shown = attack
		mesh = _mote(DamageType.COLORS[attack.damage_type])
		spread = attack.cone_angle * 0.5
		_cone.mesh = _cone_mesh(attack, DamageType.COLORS[attack.damage_type])
	# Like the cone it shows, along the view (see [method CombatController._in_cone]).
	var look: Vector3 = _hand.player.view
	var up: Vector3 = Vector3.UP if absf(look.y) < 0.99 else Vector3.RIGHT
	global_transform = Transform3D(Basis.looking_at(look, up), _hand.global_position)
	var reach: float = attack.radius * _hand.visual.current_size()
	# Apex at the hand, along -Z; the rim lies on the reach.
	var length: float = reach * cos(deg_to_rad(attack.cone_angle * 0.5))
	_cone.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3.ONE * reach), Vector3(0.0, 0.0, -length * 0.5))
	var speed: float = reach / FLIGHT
	initial_velocity_min = speed * 0.6
	initial_velocity_max = speed


static func _mote(tint: Color) -> Mesh:
	var cube: BoxMesh = BoxMesh.new()
	cube.size = Vector3.ONE * 0.09
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = Streak.DUST_SHADER
	material.set_shader_parameter(&"dust_color", tint)
	cube.material = material
	return cube


## A cone of reach 1 and the attack's angle, its apex up.
static func _cone_mesh(attack: AttackData, tint: Color) -> Mesh:
	var half: float = deg_to_rad(attack.cone_angle * 0.5)
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = sin(half)
	cone.height = cos(half)
	cone.radial_segments = 12
	cone.rings = 1
	cone.cap_bottom = false
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SPECTRAL
	material.set_shader_parameter(&"color", Color(tint, 1.0))
	material.set_shader_parameter(&"coverage", CONE_COVERAGE)
	cone.material = material
	return cone

class_name ChannelMotes
extends CPUParticles3D
## Only looks: while its hand channels a held attack (see [method CombatController.is_channelling]),
## motes in the colour of its damage stream from the hand over the cone it hits. A child of a
## [FloatingHand].

## Seconds a mote flies; it reaches the end of the cone by then.
const FLIGHT: float = 0.3

var _hand: FloatingHand
var _shown: AttackData


func _ready() -> void:
	_hand = get_parent() as FloatingHand
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	local_coords = false
	emitting = false
	amount = 28
	lifetime = FLIGHT
	direction = Vector3.FORWARD
	gravity = Vector3.ZERO
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.2))
	scale_amount_curve = shrink
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	VisualLayers.mark_character(self, _hand.player)


func _process(_delta: float) -> void:
	var combat: CombatController = _hand.player.combat
	var attack: AttackData = combat.current if combat.is_channelling() and combat.current_hand == _hand.hand else null
	# Not from invisible players.
	emitting = attack != null and _hand.visual.current_fade() < 0.5
	if attack == null:
		return
	if attack != _shown:
		_shown = attack
		mesh = _mote(DamageType.COLORS[attack.damage_type])
		spread = attack.cone_angle * 0.5
	var look: Vector3 = _hand.player.look
	var up: Vector3 = Vector3.UP if absf(look.y) < 0.99 else Vector3.RIGHT
	global_transform = Transform3D(Basis.looking_at(look, up), _hand.global_position)
	var speed: float = attack.radius * _hand.visual.current_size() / FLIGHT
	initial_velocity_min = speed * 0.6
	initial_velocity_max = speed


static func _mote(tint: Color) -> Mesh:
	var cube: BoxMesh = BoxMesh.new()
	cube.size = Vector3.ONE * 0.06
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = Streak.DUST_SHADER
	material.set_shader_parameter(&"dust_color", tint)
	cube.material = material
	return cube

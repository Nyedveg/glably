class_name DamageNumber
extends Label3D
## Number that floats away from something that was hit and fades out.

const LIFETIME: float = 1.3
## Seconds before it starts to fade.
const HOLD: float = 0.3
const RISE_SPEED: float = 1.7
const DRIFT_SPEED: float = 0.5
const NORMAL_SIZE: int = 16
const CRITICAL_SIZE: int = 22
## Every magic type (fire, frost, lightning, arcane) is shown in this, so physical (white) and magic
## damage are told apart at a glance.
const MAGIC_COLOR: Color = Color(0.72, 0.84, 1.0)

var _age: float = 0.0
var _drift: Vector3 = Vector3.ZERO


## Shows a number. The colour tells physical, magic, poison or environment damage, the outline a
## critical hit.
static func spawn(parent: Node, where: Vector3, amount: float, type: DamageType.Kind, is_critical: bool) -> DamageNumber:
	var number: DamageNumber = spawn_text(parent, where, str(roundi(amount)) + ("!" if is_critical else ""), color_of(type))
	if is_critical:
		number.outline_modulate = DamageType.CRITICAL_OUTLINE
		number.font_size = CRITICAL_SIZE
		number.outline_size = 9
	return number


## Colour of a number of a damage type.
static func color_of(type: DamageType.Kind) -> Color:
	return MAGIC_COLOR if DamageType.is_magic(type) else DamageType.COLORS[type]


## Shows a word in the same way.
static func spawn_text(parent: Node, where: Vector3, shown: String, color: Color) -> DamageNumber:
	var number: DamageNumber = DamageNumber.new()
	number.text = shown
	number.modulate = color
	number.outline_modulate = DamageType.OUTLINE
	number.font_size = NORMAL_SIZE
	number.outline_size = 6
	number.pixel_size = 0.02
	number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	number.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	number.no_depth_test = true
	number.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Only looks, so real randomness is fine here.
	number._drift = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * DRIFT_SPEED
	parent.add_child(number)
	number.global_position = where + number._drift * 0.4
	return number


## Opacity at an age in seconds.
static func opacity_at(age: float) -> float:
	return 1.0 - clampf((age - HOLD) / (LIFETIME - HOLD), 0.0, 1.0)


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	var slowing: float = 1.0 - _age / LIFETIME
	global_position += (Vector3.UP * RISE_SPEED * slowing + _drift) * delta
	modulate.a = opacity_at(_age)
	outline_modulate.a = modulate.a

class_name DamageNumber
extends Node3D
## Number that floats away from something that was hit and fades out. It floats through the world but
## is drawn on the screen over the picture, in the pixel font, the same size at every distance, so hits
## from far away can be read.

const LIFETIME: float = 1.3
## Seconds before it starts to fade.
const HOLD: float = 0.3
const RISE_SPEED: float = 1.7
const DRIFT_SPEED: float = 0.5
## Pixel font sizes: whole multiples of [constant PixelFont.SIZE].
const NORMAL_SIZE: int = 8
const CRITICAL_SIZE: int = 16
## Every magic type (fire, frost, lightning, arcane) is shown in this, so physical (white) and magic
## damage are told apart at a glance.
const MAGIC_COLOR: Color = Color(0.72, 0.84, 1.0)
## Above the picture and its dither, below the HUD and the prompts.
const SCREEN_LAYER: int = 0

var text: String = ""
var modulate: Color = Color.WHITE
var outline_modulate: Color = DamageType.OUTLINE
var font_size: int = NORMAL_SIZE
## False for one that stays where it is put and never fades by itself, like the sum of hits.
var floats: bool = true
## Size on the screen relative to [member font_size].
var screen_scale: float = 1.0

var _age: float = 0.0
var _drift: Vector3 = Vector3.ZERO
var _label: Node2D = Node2D.new()


## Shows a number. The colour tells physical, magic, poison or environment damage, the outline a
## critical hit.
static func spawn(parent: Node, where: Vector3, amount: float, type: DamageType.Kind, is_critical: bool) -> DamageNumber:
	var number: DamageNumber = spawn_text(parent, where, str(roundi(amount)) + ("!" if is_critical else ""), color_of(type))
	if is_critical:
		number.outline_modulate = DamageType.CRITICAL_OUTLINE
		number.font_size = CRITICAL_SIZE
	return number


## Colour of a number of a damage type.
static func color_of(type: DamageType.Kind) -> Color:
	return MAGIC_COLOR if DamageType.is_magic(type) else DamageType.COLORS[type]


## Shows a word in the same way.
static func spawn_text(parent: Node, where: Vector3, shown: String, color: Color) -> DamageNumber:
	var number: DamageNumber = DamageNumber.new()
	number.text = shown
	number.modulate = color
	# Only looks, so real randomness is fine here.
	number._drift = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * DRIFT_SPEED
	parent.add_child(number)
	number.global_position = where + number._drift * 0.4
	return number


## Opacity at an age in seconds.
static func opacity_at(age: float) -> float:
	return 1.0 - clampf((age - HOLD) / (LIFETIME - HOLD), 0.0, 1.0)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = SCREEN_LAYER
	add_child(layer)
	_label.visible = false
	_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_label.draw.connect(_draw_label)
	layer.add_child(_label)


func _process(delta: float) -> void:
	if floats:
		_age += delta
		if _age >= LIFETIME:
			queue_free()
			return
		var slowing: float = 1.0 - _age / LIFETIME
		global_position += (Vector3.UP * RISE_SPEED * slowing + _drift) * delta
		modulate.a = opacity_at(_age)
		outline_modulate.a = modulate.a
	var camera: Camera3D = get_viewport().get_camera_3d()
	_label.visible = is_visible_in_tree() and camera != null and not camera.is_position_behind(global_position)
	if _label.visible:
		_label.position = camera.unproject_position(global_position).round()
		_label.scale = Vector2.ONE * screen_scale
		_label.queue_redraw()


func _draw_label() -> void:
	var middle: Vector2 = Vector2(-PixelFont.width_of(text, font_size) * 0.5, float(PixelFont.ASCENT * font_size) / PixelFont.SIZE * 0.5)
	PixelFont.draw_outlined(_label, middle, text, modulate, outline_modulate, font_size)

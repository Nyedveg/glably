class_name Telegraph
extends Node3D
## The warning before an attack that comes down on a spot, the same for every such attack in the game: a red
## circle glowing on the ground, [constant TIME] seconds ahead, that fills up until the attack lands. Only
## looks: whoever attacks keeps its own time (and takes it from [constant TIME]) and tells where; it is gone
## when its time is up.

## Seconds of warning every telegraphed attack gives, with a circle or with a pose.
const TIME: float = 1.0
const COLOR: Color = Color(1.0, 0.12, 0.08)
const PIXELS: int = 64
## How far up and down the ground it is painted.
const HEIGHT: float = 3.0

var radius: float = 1.0
var time: float = TIME

var _age: float = 0.0
var _rim: Decal = Decal.new()
var _fill: Decal = Decal.new()

static var _pictures: Dictionary[StringName, ImageTexture] = {}


## Warns of something coming down on [param at] with [param reach] metres around it.
static func circle(parent: Node, at: Vector3, reach: float, seconds: float = TIME) -> Telegraph:
	var made: Telegraph = Telegraph.new()
	made.radius = reach
	made.time = seconds
	parent.add_child(made)
	made.global_position = at
	return made


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for decal: Decal in [_rim, _fill]:
		var is_rim: bool = decal == _rim
		decal.texture_albedo = picture(is_rim, false)
		decal.texture_emission = picture(is_rim, true)
		decal.emission_energy = 1.6 if is_rim else 0.7
		decal.modulate = Color(COLOR, 1.0 if is_rim else 0.55)
		decal.cull_mask = VisualLayers.WORLD
		decal.upper_fade = 0.0
		decal.lower_fade = 0.0
		decal.normal_fade = 0.4
		add_child(decal)
	_rim.size = Vector3(radius * 2.0, HEIGHT, radius * 2.0)
	_show()


func _process(delta: float) -> void:
	_age += delta
	if _age >= time:
		queue_free()
		return
	_show()


## The filling grows from the middle until the attack lands.
func _show() -> void:
	var across: float = radius * 2.0 * clampf(_age / maxf(time, 0.01), 0.02, 1.0)
	_fill.size = Vector3(across, HEIGHT, across)


## A round picture, its rim or all of it, in white; for the glow black where it is clear, since a decal's glow
## ignores alpha. Made in code once.
static func picture(is_rim: bool, is_glow: bool) -> ImageTexture:
	var key: StringName = StringName("%s%s" % [is_rim, is_glow])
	if not _pictures.has(key):
		var image: Image = Image.create(PIXELS, PIXELS, false, Image.FORMAT_RGBA8)
		for y: int in PIXELS:
			for x: int in PIXELS:
				var out: float = ((Vector2(x, y) + Vector2.ONE * 0.5) / PIXELS * 2.0 - Vector2.ONE).length()
				var alpha: float = 1.0 if out < 1.0 and (not is_rim or out > 0.88) else 0.0
				image.set_pixel(x, y, Color(alpha, alpha, alpha, alpha) if is_glow else Color(1.0, 1.0, 1.0, alpha))
		_pictures[key] = ImageTexture.create_from_image(image)
	return _pictures[key]

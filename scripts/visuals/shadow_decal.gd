class_name ShadowDecal
extends Decal
## Dark disc painted straight down onto the level, so it follows rocks, edges and slopes instead
## of floating. Painted before the slime is drawn, so it shows through it.
##
## Only paints [constant VisualLayers.WORLD]: never characters or items on the ground.

const PIXELS: int = 32
const COLOR: Color = Color(0.07, 0.06, 0.16)
## Coverage of the soft outer ring, relative to the middle.
const RING: float = 0.5
## Part of the radius that is fully dark.
const CORE: float = 0.5

static var _disc: ImageTexture
static var _pale_disc: ImageTexture
static var _puddle: ImageTexture
static var _ring: ImageTexture

@export_group("Reach")
## How far above its ground point level ground may still be painted, in metres. Slopes get more.
@export var rise: float = 0.15
## The most it ever reaches up, however steep the ground is.
@export var max_rise: float = 0.9
## How far below its ground point it reaches. Beyond that nothing is painted, so a floor below a
## ledge stays clear.
@export var drop: float = 0.9


func _init() -> void:
	texture_albedo = disc()
	layers = VisualLayers.WORLD
	cull_mask = VisualLayers.WORLD
	upper_fade = 0.0
	lower_fade = 0.5
	# Walls stay clear, slopes are painted.
	normal_fade = 0.5


## Paints around a point of the ground. [param normal] is the ground there.
func paint(ground: Vector3, normal: Vector3, diameter: float, opacity: float) -> void:
	var steepness: float = tan(minf(normal.angle_to(Vector3.UP), PI / 3.0))
	var up: float = minf(rise + diameter * 0.5 * steepness, max_rise)
	size = Vector3(diameter, up + drop, diameter)
	modulate.a = opacity
	global_transform = Transform3D(Basis.IDENTITY, ground + Vector3.UP * (up - drop) * 0.5)


## Returns the height of the highest and lowest painted point.
func reach() -> Vector2:
	return Vector2(global_position.y + size.y * 0.5, global_position.y - size.y * 0.5)


## Returns the picture of the disc. Made in code once; there are no texture files.
static func disc() -> ImageTexture:
	if _disc == null:
		_disc = _picture(COLOR)
	return _disc


## The same in white, to be coloured with [member Decal.modulate].
static func pale_disc() -> ImageTexture:
	if _pale_disc == null:
		_pale_disc = _picture(Color.WHITE)
	return _pale_disc


## A white puddle with an uneven edge and a darker rim, so its reach reads. Its edge never goes beyond
## the disc. Coloured with [member Decal.modulate].
static func puddle() -> ImageTexture:
	if _puddle == null:
		var image: Image = Image.create(PIXELS * 2, PIXELS * 2, false, Image.FORMAT_RGBA8)
		var middle: Vector2 = Vector2.ONE * (PIXELS * 2 - 1) * 0.5
		for y: int in PIXELS * 2:
			for x: int in PIXELS * 2:
				var from_middle: Vector2 = Vector2(x, y) - middle
				var share: float = from_middle.length() / PIXELS
				var angle: float = from_middle.angle()
				var edge: float = 0.93 + 0.035 * sin(angle * 3.0 + 0.7) + 0.035 * sin(angle * 5.0 + 2.1)
				var pixel: Color = Color(1.0, 1.0, 1.0, 0.0)
				if share <= edge - 0.12:
					pixel = Color(1.0, 1.0, 1.0, 0.55)
				elif share <= edge:
					pixel = Color(0.6, 0.6, 0.6, 1.0)
				image.set_pixel(x, y, pixel)
		_puddle = ImageTexture.create_from_image(image)
	return _puddle


## A thin white ring at the edge of the disc, for where something will land.
static func pale_ring() -> ImageTexture:
	if _ring == null:
		var image: Image = Image.create(PIXELS * 2, PIXELS * 2, false, Image.FORMAT_RGBA8)
		var middle: Vector2 = Vector2.ONE * (PIXELS * 2 - 1) * 0.5
		for y: int in PIXELS * 2:
			for x: int in PIXELS * 2:
				var share: float = Vector2(x, y).distance_to(middle) / PIXELS
				var coverage: float = 1.0 if share > 0.88 and share <= 1.0 else (0.18 if share <= 0.88 else 0.0)
				image.set_pixel(x, y, Color(1.0, 1.0, 1.0, coverage))
		_ring = ImageTexture.create_from_image(image)
	return _ring


static func _picture(color: Color) -> ImageTexture:
	var image: Image = Image.create(PIXELS, PIXELS, false, Image.FORMAT_RGBA8)
	var middle: Vector2 = Vector2.ONE * (PIXELS - 1) * 0.5
	for y: int in PIXELS:
		for x: int in PIXELS:
			var share: float = Vector2(x, y).distance_to(middle) / (PIXELS * 0.5)
			var coverage: float = 0.0 if share > 1.0 else (RING if share > CORE else 1.0)
			image.set_pixel(x, y, Color(color, coverage))
	return ImageTexture.create_from_image(image)

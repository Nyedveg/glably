class_name LootGlow
extends ShadowDecal
## Light on the ground around an item, in the colour of its tier. Painted like a shadow, but it shines.

const DIAMETER: float = 1.7
## How strongly it shines, for the lowest and the highest tier.
const ENERGY: Vector2 = Vector2(0.35, 1.5)

static var _light: ImageTexture


func _init() -> void:
	super()
	texture_albedo = null
	texture_emission = light()


## Makes the glow of a tier.
static func create(quality: ItemQuality) -> LootGlow:
	var glow: LootGlow = LootGlow.new()
	glow.modulate = quality.color
	glow.emission_energy = lerpf(ENERGY.x, ENERGY.y, quality.rank / (ItemQuality.all().size() - 1.0))
	return glow


## Returns the picture: brightest in the middle, in a few steps. Made in code once.
static func light() -> ImageTexture:
	if _light == null:
		var image: Image = Image.create(PIXELS, PIXELS, false, Image.FORMAT_RGBA8)
		var middle: Vector2 = Vector2.ONE * (PIXELS - 1) * 0.5
		for y: int in PIXELS:
			for x: int in PIXELS:
				var near: float = maxf(1.0 - Vector2(x, y).distance_to(middle) / (PIXELS * 0.5), 0.0)
				var step: float = floorf(near * 5.0) / 5.0
				image.set_pixel(x, y, Color(step, step, step, 1.0 if step > 0.0 else 0.0))
		_light = ImageTexture.create_from_image(image)
	return _light

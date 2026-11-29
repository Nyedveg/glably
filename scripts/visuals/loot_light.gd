class_name LootLight
extends MeshInstance3D
## Column of light over an item on the ground, in the colour of its tier. Taller and denser for higher
## tiers. Opaque and stippled, so it shows through the slime.

const SHADER: Shader = preload("res://shaders/loot_light.gdshader")
const BASE_HEIGHT: float = 1.1
const HEIGHT_PER_RANK: float = 0.3
const RADIUS: float = 0.17
## Share of the pixels that are lit at the bottom, for the lowest and the highest tier.
const DENSITY: Vector2 = Vector2(0.5, 1.0)


## Makes the column of a tier.
static func create(quality: ItemQuality) -> LootLight:
	var light: LootLight = LootLight.new()
	var height: float = height_of(quality)
	var column: CylinderMesh = CylinderMesh.new()
	column.top_radius = RADIUS * 0.35
	column.bottom_radius = RADIUS
	column.height = height
	column.radial_segments = 8
	column.rings = 1
	column.cap_top = false
	column.cap_bottom = false
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"light_color", quality.color)
	material.set_shader_parameter(&"density", density_of(quality))
	column.material = material
	light.mesh = column
	light.position.y = height * 0.5
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return light


## Height of the column, in metres.
static func height_of(quality: ItemQuality) -> float:
	return BASE_HEIGHT + quality.rank * HEIGHT_PER_RANK


## Share of the pixels that are lit at the bottom.
static func density_of(quality: ItemQuality) -> float:
	return lerpf(DENSITY.x, DENSITY.y, quality.rank / (ItemQuality.all().size() - 1.0))

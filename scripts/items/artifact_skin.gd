class_name ArtifactSkin
extends Resource
## Endless procedural pattern. Every copy of an item shows another piece of it, and some copies a
## rare version with other colours. No textures: see shaders/artifact_skin.gdshader.
##
## Parts of a model that use [constant PLACEHOLDER] get the skin, everything else stays.

## Number of different pieces.
const PATTERNS: int = 1000
const PLACEHOLDER: Material = preload("res://resources/materials/skin.tres")
const SHADER: Shader = preload("res://shaders/artifact_skin.gdshader")

## The first is the normal one.
@export var versions: Array[SkinVersion] = []


## Rolls which version a new item gets.
func roll_version(random: RandomNumberGenerator) -> int:
	var weights: PackedFloat32Array = []
	for version: SkinVersion in versions:
		weights.append(version.weight)
	return maxi(random.rand_weighted(weights), 0) if not versions.is_empty() else 0


## Returns the version with a number. Unknown ones count as normal.
func get_version(index: int) -> SkinVersion:
	return versions[index if index >= 0 and index < versions.size() else 0]


## Returns true for anything but the normal version.
func is_rare(index: int) -> bool:
	return index > 0 and index < versions.size()


## Returns the pattern number, and the version if it is a rare one.
func describe(pattern: int, index: int) -> String:
	var text: String = "Pattern %03d" % pattern
	return "%s, %s" % [text, get_version(index).title] if is_rare(index) else text


## Makes the material of one copy.
func create_material(pattern: int, index: int) -> ShaderMaterial:
	var version: SkinVersion = get_version(index)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"color_a", version.color_a)
	material.set_shader_parameter(&"color_b", version.color_b)
	material.set_shader_parameter(&"color_c", version.color_c)
	material.set_shader_parameter(&"style", version.style)
	material.set_shader_parameter(&"density", version.density)
	material.set_shader_parameter(&"glow", version.glow)
	material.set_shader_parameter(&"flow", version.flow)
	material.set_shader_parameter(&"cut", cut_of(pattern))
	return material


## Where on the pattern a piece is cut out: an offset, and an angle in w.
static func cut_of(pattern: int) -> Vector4:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = hash(pattern)
	return Vector4(random.randf_range(-40.0, 40.0), random.randf_range(-40.0, 40.0), random.randf_range(-40.0, 40.0), random.randf_range(0.0, TAU))


## Puts the skin on the parts of a model that take one.
func apply(model: Node3D, pattern: int, index: int) -> void:
	var material: ShaderMaterial = create_material(pattern, index)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		if part.mesh != null and part.mesh.get_surface_count() > 0 and part.mesh.surface_get_material(0) == PLACEHOLDER:
			part.material_override = material
			# So that equal parts do not look equal.
			part.set_instance_shader_parameter(&"part_offset", part.position)
